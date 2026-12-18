#!/usr/bin/env python3
"""Push-to-talk voice input for the Glassveil AI panel (live transcription, fully local).

  ai_voice.py status               one JSON line: what is installed and configured
  ai_voice.py setup [model]        create a venv, install faster-whisper, download the model
  ai_voice.py config lang <code>   "auto" or a language code such as id, en, ja
  ai_voice.py config model <name>  one of the models that setup has downloaded
  ai_voice.py serve                long-running helper used by the panel (needs the venv python)

serve protocol, one JSON object per line.
  stdin : {"cmd":"start","id":N} | {"cmd":"stop"} | {"cmd":"cancel"} | {"cmd":"quit"}
  stdout: {"t":"hello"} {"t":"loading","id":N} {"t":"listening","id":N}
          {"t":"partial","id":N,"text":"..."} {"t":"final","id":N,"text":"...","reason":""}
          {"t":"error","id":N,"msg":"..."} {"t":"bye"}
"""
import glob
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import threading
import time

SR = 16000
BPS = SR * 2                  # bytes per second of s16le mono
MAX_SECONDS = 30              # one Whisper window; recording ends (and is sent) here
STEP_SECONDS = 0.7            # new audio needed before another live decode
MIN_SECONDS = 0.8             # do not decode anything shorter than this live
LOAD_AFTER = 0.45             # seconds of recording before the speech model is loaded
PEAK_GATE = 0.012             # below this peak amplitude the buffer is treated as silence
IDLE_EXIT = 600               # seconds without a session before the helper quits (frees RAM)

MODELS = ("tiny", "base", "small", "medium", "large-v3-turbo")
DEFAULT_MODEL = "small"


def data_dir():
    base = os.environ.get("XDG_DATA_HOME") or os.path.join(os.path.expanduser("~"), ".local", "share")
    return os.path.join(base, "glassveil", "voice")


DATA = data_dir()
VENV = os.path.join(DATA, "venv")
VENV_PY = os.path.join(VENV, "bin", "python")
MODEL_DIR = os.path.join(DATA, "models")
CONFIG = os.path.join(DATA, "config.json")


# ------------------------------------------------------------------ config

def load_config():
    cfg = {"model": DEFAULT_MODEL, "lang": "auto"}
    try:
        with open(CONFIG, encoding="utf-8") as f:
            j = json.load(f)
        if isinstance(j, dict):
            if j.get("model") in MODELS:
                cfg["model"] = j["model"]
            if isinstance(j.get("lang"), str) and re.fullmatch(r"auto|[a-z]{2,3}", j["lang"]):
                cfg["lang"] = j["lang"]
    except (OSError, ValueError):
        pass
    return cfg


def save_config(cfg):
    os.makedirs(DATA, mode=0o700, exist_ok=True)
    tmp = CONFIG + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(cfg, f)
    os.replace(tmp, CONFIG)


def model_ready(name):
    return bool(glob.glob(os.path.join(MODEL_DIR, "models--*--faster-whisper-%s" % name, "snapshots", "*", "model.bin")))


def recorder_cmd():
    """Raw 16 kHz mono s16le on stdout. GLASSVEIL_VOICE_RECORDER overrides it (custom setups, tests)."""
    override = os.environ.get("GLASSVEIL_VOICE_RECORDER")
    if override:
        return shlex.split(override)
    if shutil.which("pw-record"):
        return ["pw-record", "--raw", "--rate=16000", "--channels=1", "--format=s16", "--latency=50ms", "-"]
    if shutil.which("parec"):
        return ["parec", "--format=s16le", "--rate=16000", "--channels=1", "--latency-msec=50"]
    return None


def recorder_name():
    cmd = recorder_cmd()
    return os.path.basename(cmd[0]) if cmd else ""


def mic_muted():
    if not shutil.which("wpctl"):
        return False
    try:
        r = subprocess.run(["wpctl", "get-volume", "@DEFAULT_AUDIO_SOURCE@"], capture_output=True, text=True, timeout=2)
        return "[MUTED]" in r.stdout
    except (OSError, subprocess.SubprocessError):
        return False


# ------------------------------------------------------------------ status / setup / config

def cmd_status():
    cfg = load_config()
    venv = os.path.isfile(VENV_PY) and bool(glob.glob(os.path.join(VENV, "lib", "python*", "site-packages", "faster_whisper")))
    ready = model_ready(cfg["model"])
    rec = recorder_name()
    out = {
        "ok": True, "venv": venv, "model": cfg["model"], "model_ready": ready, "lang": cfg["lang"],
        "recorder": rec, "python": VENV_PY, "installed": bool(venv and ready and rec),
        "downloaded": [m for m in MODELS if model_ready(m)],
    }
    print(json.dumps(out))


def run(cmd, **kw):
    print("\n$ " + " ".join(shlex.quote(c) for c in cmd), flush=True)
    return subprocess.call(cmd, **kw)


def cmd_setup(argv):
    model = argv[0] if argv else load_config()["model"]
    if model not in MODELS:
        print("Unknown model '%s'. Choose one of: %s" % (model, ", ".join(MODELS)))
        return 2
    sizes = {"tiny": "~75 MB", "base": "~145 MB", "small": "~480 MB", "medium": "~1.5 GB", "large-v3-turbo": "~1.6 GB"}
    print("Glassveil voice input setup\n  model: %s (%s download)\n  folder: %s" % (model, sizes[model], DATA), flush=True)
    os.makedirs(DATA, mode=0o700, exist_ok=True)

    if not os.path.isfile(VENV_PY):
        if run([sys.executable, "-m", "venv", VENV]) != 0:
            print("\nCould not create a Python virtual environment. Is the 'python' package complete?")
            return 1
    if run([VENV_PY, "-m", "pip", "install", "--upgrade", "pip", "faster-whisper"]) != 0:
        print("\npip failed. Check your internet connection and try again.")
        return 1

    snippet = ("import sys\n"
               "from faster_whisper.utils import download_model\n"
               "try:\n"
               "    print(download_model(sys.argv[1], cache_dir=sys.argv[2]))\n"
               "except Exception as e:\n"
               "    print('download error:', str(e).strip().splitlines()[0][:200]); sys.exit(1)\n")
    if run([VENV_PY, "-c", snippet, model, MODEL_DIR]) != 0:
        print("\nThe model download failed. Check your connection and try again, or pick a smaller model: /voice setup base")
        return 1

    cfg = load_config()
    cfg["model"] = model
    save_config(cfg)
    rec = recorder_name()
    print("\nDone." if rec else "\nModel installed, but no recorder was found. Install 'pipewire' (pw-record) or 'libpulse' (parec).")
    if rec:
        print("Hold the orb (or Enter) in the AI panel and speak. Recorder: %s" % rec)
    return 0


def cmd_config(argv):
    if len(argv) != 2 or argv[0] not in ("lang", "model"):
        print(json.dumps({"ok": False, "error": "usage: config lang <auto|code> | config model <name>"}))
        return 2
    key, val = argv[0], argv[1].lower()
    cfg = load_config()
    if key == "lang":
        if not re.fullmatch(r"auto|[a-z]{2,3}", val):
            print(json.dumps({"ok": False, "error": "language must be 'auto' or a code like id, en, ja"}))
            return 2
    else:
        if val not in MODELS:
            print(json.dumps({"ok": False, "error": "model must be one of: " + ", ".join(MODELS)}))
            return 2
        if not model_ready(val):
            print(json.dumps({"ok": False, "error": "model '%s' is not downloaded; run /voice setup %s" % (val, val)}))
            return 2
    cfg[key] = val
    save_config(cfg)
    print(json.dumps({"ok": True, key: val}))
    return 0


# ------------------------------------------------------------------ serve

_out_lock = threading.Lock()


def emit(obj):
    with _out_lock:
        sys.stdout.write(json.dumps(obj, ensure_ascii=False) + "\n")
        sys.stdout.flush()


_CREDITS = re.compile(r"amara\.org|subtitles? by|subtitled by|transcribed by|www\.\w+\.\w+", re.I)


def tidy(text):
    text = re.sub(r"\s+", " ", text or "").strip()
    return "" if _CREDITS.search(text) else text


class Engine:
    """faster-whisper on CPU (int8). Loads only from the local model folder: it never downloads at runtime."""

    def __init__(self, name):
        self.name = name
        self.model = None

    def load(self):
        from faster_whisper import WhisperModel
        self.model = WhisperModel(self.name, device="cpu", compute_type="int8", download_root=MODEL_DIR,
                                  local_files_only=True, cpu_threads=min(8, os.cpu_count() or 4))

    def transcribe(self, audio, lang, final):
        kw = {} if final else {"temperature": 0.0}      # final pass keeps the library's retry schedule
        segments, info = self.model.transcribe(
            audio, language=lang, beam_size=5 if final else 1,
            vad_filter=True, vad_parameters={"min_silence_duration_ms": 500},
            condition_on_previous_text=False, without_timestamps=True, **kw)
        parts = []
        for s in segments:
            if s.no_speech_prob > 0.6 and s.avg_logprob < -1.0:
                continue          # Whisper's own "this is silence" rule
            if s.compression_ratio > 2.4:
                continue          # repetition loop
            parts.append(s.text)
        return " ".join(parts), info.language, info.language_probability


class Session:
    def __init__(self, daemon, sid, lang):
        self.d = daemon
        self.id = sid
        self.lang = None if lang == "auto" else lang
        self.buf = bytearray()
        self.lock = threading.Lock()
        self.stop_ev = threading.Event()
        self.cancel_ev = threading.Event()
        self.captured = threading.Event()
        self.rec = None
        self.heard = 0
        self.gated = False
        self.last_partial = ""

    # -- recording
    def start(self, cmd):
        try:
            self.rec = subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                        stderr=subprocess.DEVNULL, bufsize=0)
        except OSError as e:
            emit({"t": "error", "id": self.id, "msg": "Could not start the recorder (%s)." % (e.strerror or e)})
            return False
        threading.Thread(target=self._capture, daemon=True).start()
        threading.Thread(target=self._work, daemon=True).start()
        emit({"t": "listening", "id": self.id})
        return True

    def _kill_rec(self):
        if self.rec and self.rec.poll() is None:
            try:
                self.rec.terminate()
            except OSError:
                pass

    def _capture(self):
        try:
            while True:
                data = self.rec.stdout.read(3200)
                if not data:
                    break
                with self.lock:
                    self.buf += data
                    n = len(self.buf)
                self.heard += len(data)
                if n >= MAX_SECONDS * BPS:
                    self.stop_ev.set()      # window is full: finish as if the user let go
                    break
        finally:
            self._kill_rec()
            if self.heard == 0 and not self.stop_ev.is_set() and not self.cancel_ev.is_set():
                emit({"t": "error", "id": self.id, "msg": "No audio from the microphone. Is PipeWire running?"})
                self.cancel_ev.set()
            self.captured.set()

    def request_stop(self):
        self.stop_ev.set()
        self._kill_rec()

    def cancel(self):
        self.cancel_ev.set()
        self.stop_ev.set()
        self._kill_rec()

    # -- transcription
    def _decode(self, pcm, final):
        import numpy as np
        audio = np.frombuffer(pcm[: len(pcm) & ~1], dtype=np.int16).astype(np.float32) / 32768.0
        if audio.size < 0.3 * SR or float(np.max(np.abs(audio))) < PEAK_GATE:
            self.gated = True
            return ""
        self.gated = False
        text, lang, prob = self.d.engine.transcribe(audio, self.lang, final)
        if self.lang is None and lang and prob >= 0.6 and (final or audio.size >= 1.5 * SR):
            self.lang = lang          # keep one language for the rest of the utterance
        return tidy(text)

    def _work(self):
        # A tap that is cancelled within this window never pays for loading the model.
        self.stop_ev.wait(LOAD_AFTER)
        if self.cancel_ev.is_set():
            return
        try:
            self.d.ensure_engine(self.id)
        except Exception as e:      # noqa: BLE001 - reported to the panel
            if not self.cancel_ev.is_set():
                emit({"t": "error", "id": self.id, "msg": self.d.explain(e)})
            self.cancel()
            return
        last = 0
        while not self.stop_ev.is_set():
            with self.lock:
                n = len(self.buf)
                snap = bytes(self.buf) if (n - last >= STEP_SECONDS * BPS and n >= MIN_SECONDS * BPS) else None
            if snap is None:
                self.stop_ev.wait(0.05)
                continue
            last = len(snap)
            try:
                text = self._decode(snap, False)
            except Exception:       # noqa: BLE001 - a failed live decode must not kill the session
                text = None
            if self.cancel_ev.is_set():
                return
            if text is not None and text != self.last_partial:
                self.last_partial = text
                emit({"t": "partial", "id": self.id, "text": text})
        if self.cancel_ev.is_set():
            return
        self.captured.wait(3)
        with self.lock:
            snap = bytes(self.buf)
        try:
            text = self._decode(snap, True)
        except Exception as e:      # noqa: BLE001
            emit({"t": "error", "id": self.id, "msg": "Transcription failed: %s" % str(e)[:160]})
            self.d.finished(self)
            return
        if self.cancel_ev.is_set():
            return
        reason = "" if text else ("silence" if self.gated or self.heard == 0 else "nospeech")
        emit({"t": "final", "id": self.id, "text": text, "reason": reason})
        self.d.finished(self)


class Daemon:
    def __init__(self, engine_factory=Engine):
        self.engine_factory = engine_factory
        self.engine = None
        self.session = None
        self.lock = threading.Lock()
        self.engine_lock = threading.Lock()
        self.last_activity = time.time()

    def explain(self, e):
        if isinstance(e, ImportError):
            return "faster-whisper is not installed. Type /voice setup."
        msg = str(e)
        if any(w in msg.lower() for w in ("local", "snapshot", "not found", "cache", "outgoing traffic")):
            return "The speech model is not downloaded. Type /voice setup."
        return "Could not load the speech model: %s" % msg[:160]

    def ensure_engine(self, sid):
        want = load_config()["model"]
        with self.engine_lock:
            if self.engine is not None and self.engine.name == want:
                return
            emit({"t": "loading", "id": sid})
            import numpy  # noqa: F401 - warm the import now so the first live decode is not slowed by it
            eng = self.engine_factory(want)
            eng.load()
            self.engine = eng

    def finished(self, s):
        with self.lock:
            if self.session is s:
                self.session = None
        self.last_activity = time.time()

    def handle(self, msg):
        self.last_activity = time.time()
        cmd = msg.get("cmd")
        if cmd == "start":
            self._start(int(msg.get("id", 0)))
        elif cmd == "stop":
            with self.lock:
                s = self.session
            if s:
                s.request_stop()
        elif cmd == "cancel":
            with self.lock:
                s, self.session = self.session, None
            if s:
                s.cancel()
        elif cmd == "quit":
            self.shutdown()
            emit({"t": "bye"})
            os._exit(0)

    def _start(self, sid):
        with self.lock:
            old, self.session = self.session, None
        if old:
            old.cancel()
        cmd = recorder_cmd()
        if not cmd:
            emit({"t": "error", "id": sid, "msg": "No recorder found. Install pipewire (pw-record) or libpulse (parec)."})
            return
        if mic_muted():
            emit({"t": "error", "id": sid, "msg": "The microphone is muted."})
            return
        s = Session(self, sid, load_config()["lang"])
        with self.lock:
            self.session = s
        if not s.start(cmd):
            with self.lock:
                if self.session is s:
                    self.session = None

    def shutdown(self):
        with self.lock:
            s, self.session = self.session, None
        if s:
            s.cancel()


def cmd_serve():
    os.makedirs(DATA, mode=0o700, exist_ok=True)
    try:        # keep library warnings out of the panel; useful when something goes wrong
        log = os.path.join(DATA, "voice.log")
        if os.path.exists(log) and os.path.getsize(log) > 1_000_000:
            os.remove(log)
        fd = os.open(log, os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o600)
        os.dup2(fd, 2)
    except OSError:
        pass
    d = Daemon()

    def idle_watch():
        while True:
            time.sleep(30)
            with d.lock:
                busy = d.session is not None
            if not busy and time.time() - d.last_activity > IDLE_EXIT:
                emit({"t": "bye"})
                os._exit(0)
    threading.Thread(target=idle_watch, daemon=True).start()

    emit({"t": "hello"})
    for line in sys.stdin:
        try:
            msg = json.loads(line)
        except ValueError:
            continue
        if isinstance(msg, dict):
            d.handle(msg)
    d.shutdown()        # the panel closed our stdin: stop recording and leave


def main():
    a = sys.argv[1:]
    if not a or a[0] == "status":
        return cmd_status() or 0
    if a[0] == "setup":
        return cmd_setup(a[1:])
    if a[0] == "config":
        return cmd_config(a[1:])
    if a[0] == "serve":
        return cmd_serve() or 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main())
