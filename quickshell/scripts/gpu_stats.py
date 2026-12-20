#!/usr/bin/env python3

import glob
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time

DRM_ROOT = "/sys/class/drm"
HWMON_ROOT = "/sys/class/hwmon"
PROC_STAT = "/proc/stat"

VENDOR_AMD = "0x1002"
VENDOR_INTEL = "0x8086"

CARD_RE = re.compile(r"^card\d+$")
CPU_HWMON_NAMES = ("coretemp", "k10temp", "zenpower", "cpu_thermal", "acpitz")
CPU_TEMP_LABELS = ("Package id 0", "Tctl", "Tdie")

NV_FIELDS = (
    "utilization.gpu",
    "temperature.gpu",
    "memory.used",
    "memory.total",
    "power.draw",
    "power.limit",
    "clocks.current.graphics",
    "clocks.max.graphics",
)


def read_text(path):
    try:
        with open(path, "r") as f:
            return f.read().strip()
    except (OSError, ValueError):
        return None


def read_num(path):
    text = read_text(path)
    if text is None:
        return None
    try:
        return float(text)
    except ValueError:
        return None


def first_num(bases, rel_paths):
    for rel in rel_paths:
        for base in bases:
            value = read_num(os.path.join(base, rel))
            if value is not None:
                return value
    return None


def scale(value, factor):
    return None if value is None else value * factor


def to_float(text):
    try:
        return float(text)
    except ValueError:
        return None


def first_hwmon(dev):
    found = sorted(glob.glob(os.path.join(dev, "hwmon", "hwmon*")))
    return found[0] if found else None


def drm_devices():
    for card in sorted(glob.glob(os.path.join(DRM_ROOT, "card*"))):
        if not CARD_RE.match(os.path.basename(card)):
            continue
        dev = os.path.join(card, "device")
        vendor = read_text(os.path.join(dev, "vendor"))
        if vendor:
            yield card, dev, vendor.lower()


class Nvidia:
    vendor = "nvidia"
    approx = False

    @staticmethod
    def query():
        try:
            result = subprocess.run(
                [
                    "nvidia-smi",
                    "--query-gpu=" + ",".join(NV_FIELDS),
                    "--format=csv,noheader,nounits",
                ],
                capture_output=True,
                text=True,
                timeout=3,
            )
        except (OSError, subprocess.SubprocessError):
            return None
        if result.returncode != 0:
            return None
        lines = [l for l in result.stdout.strip().splitlines() if l.strip()]
        if not lines:
            return None
        parts = [p.strip() for p in lines[0].split(",")]
        if len(parts) < len(NV_FIELDS):
            return None
        return [to_float(p) for p in parts]

    def sample(self):
        v = self.query()
        if v is None:
            return {}
        load, temp, mem_used, mem_total, power, cap, clock, clock_max = v
        return {
            "load": scale(load, 0.01),
            "temp": temp,
            "vramUsed": scale(mem_used, 1048576),
            "vramTotal": scale(mem_total, 1048576),
            "power": power,
            "powerCap": cap,
            "clock": clock,
            "clockMax": clock_max,
        }


class Amd:
    vendor = "amd"
    approx = False

    def __init__(self, dev):
        self.dev = dev
        self.hwmon = first_hwmon(dev)
        self.clock_max = self._clock_max()

    def _clock_max(self):
        text = read_text(os.path.join(self.dev, "pp_dpm_sclk")) or ""
        values = [int(v) for v in re.findall(r"(\d+)\s*Mhz", text, re.IGNORECASE)]
        return float(max(values)) if values else None

    def sample(self):
        hw = [self.hwmon] if self.hwmon else []
        power = first_num(hw, ["power1_average", "power1_input"])
        return {
            "load": scale(read_num(os.path.join(self.dev, "gpu_busy_percent")), 0.01),
            "temp": scale(first_num(hw, ["temp1_input"]), 0.001),
            "vramUsed": read_num(os.path.join(self.dev, "mem_info_vram_used")),
            "vramTotal": read_num(os.path.join(self.dev, "mem_info_vram_total")),
            "power": scale(power, 1e-6),
            "powerCap": scale(first_num(hw, ["power1_cap"]), 1e-6),
            "clock": scale(first_num(hw, ["freq1_input"]), 1e-6),
            "clockMax": self.clock_max,
        }


class Intel:
    vendor = "intel"
    approx = True

    ACT = ["gt_act_freq_mhz", "gt/gt0/rps_act_freq_mhz", "device/tile0/gt0/freq0/act_freq"]
    CUR = ["gt_cur_freq_mhz", "gt/gt0/rps_cur_freq_mhz", "device/tile0/gt0/freq0/cur_freq"]
    MAX = [
        "gt_RP0_freq_mhz",
        "gt/gt0/rps_RP0_freq_mhz",
        "device/tile0/gt0/freq0/rp0_freq",
        "gt_max_freq_mhz",
        "gt/gt0/rps_max_freq_mhz",
        "device/tile0/gt0/freq0/max_freq",
    ]

    def __init__(self, card, dev):
        self.bases = [card, dev]
        self.hwmon = first_hwmon(dev)

    def sample(self):
        clock = first_num(self.bases, self.ACT)
        if clock is None:
            clock = first_num(self.bases, self.CUR)
        clock_max = first_num(self.bases, self.MAX)
        load = None
        if clock is not None and clock_max:
            load = max(0.0, min(1.0, clock / clock_max))
        hw = [self.hwmon] if self.hwmon else []
        return {
            "load": load,
            "temp": scale(first_num(hw, ["temp1_input"]), 0.001),
            "power": scale(first_num(hw, ["power1_input", "power1_average"]), 1e-6),
            "powerCap": scale(first_num(hw, ["power1_cap"]), 1e-6),
            "clock": clock,
            "clockMax": clock_max,
        }


def pick_gpu():
    if shutil.which("nvidia-smi") and Nvidia.query() is not None:
        return Nvidia()

    amd = []
    intel = []
    for card, dev, vendor in drm_devices():
        if vendor == VENDOR_AMD and os.path.exists(os.path.join(dev, "gpu_busy_percent")):
            amd.append((read_num(os.path.join(dev, "mem_info_vram_total")) or 0, dev))
        elif vendor == VENDOR_INTEL:
            intel.append((card, dev))

    if amd:
        amd.sort(key=lambda item: item[0], reverse=True)
        return Amd(amd[0][1])
    if intel:
        return Intel(*intel[0])
    return None


class Cpu:
    def __init__(self):
        self.prev = None
        self.temp_input = self._find_temp_input()

    @staticmethod
    def _find_temp_input():
        for name in CPU_HWMON_NAMES:
            for hw in sorted(glob.glob(os.path.join(HWMON_ROOT, "hwmon*"))):
                if read_text(os.path.join(hw, "name")) != name:
                    continue
                for label_path in sorted(glob.glob(os.path.join(hw, "temp*_label"))):
                    if read_text(label_path) in CPU_TEMP_LABELS:
                        return label_path.replace("_label", "_input")
                fallback = os.path.join(hw, "temp1_input")
                if os.path.exists(fallback):
                    return fallback
        return None

    def usage(self):
        line = read_text(PROC_STAT)
        if not line:
            return None
        fields = line.splitlines()[0].split()[1:8]
        try:
            values = [int(x) for x in fields]
        except ValueError:
            return None
        if len(values) < 5:
            return None
        total = sum(values)
        idle = values[3] + values[4]
        result = None
        if self.prev is not None:
            d_total = total - self.prev[0]
            d_idle = idle - self.prev[1]
            if d_total > 0:
                result = max(0.0, min(1.0, 1 - d_idle / d_total))
        self.prev = (total, idle)
        return result

    def temp(self):
        if not self.temp_input:
            return None
        return scale(read_num(self.temp_input), 0.001)


def main():
    interval = 1.0
    if len(sys.argv) > 1:
        try:
            interval = max(0.2, float(sys.argv[1]))
        except ValueError:
            pass

    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))

    gpu = pick_gpu()
    cpu = Cpu()

    while True:
        try:
            data = gpu.sample() if gpu else {}
        except Exception:
            data = {}

        cpu_temp = cpu.temp()
        if gpu is not None and gpu.vendor == "intel" and data.get("temp") is None:
            data["temp"] = cpu_temp

        record = {
            "vendor": gpu.vendor if gpu else "",
            "approx": bool(gpu and gpu.approx),
            "load": data.get("load"),
            "temp": data.get("temp"),
            "vramUsed": data.get("vramUsed"),
            "vramTotal": data.get("vramTotal"),
            "power": data.get("power"),
            "powerCap": data.get("powerCap"),
            "clock": data.get("clock"),
            "clockMax": data.get("clockMax"),
            "cpu": cpu.usage(),
            "cpuTemp": cpu_temp,
        }

        try:
            print(json.dumps(record), flush=True)
        except (BrokenPipeError, OSError):
            return

        time.sleep(interval)


if __name__ == "__main__":
    main()
