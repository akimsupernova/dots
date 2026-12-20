pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/gpu_stats.py"

    property int watchers: 0
    readonly property bool wanted: root.watchers > 0

    property bool ready: false
    property string vendor: ""
    property bool approx: false

    property real gpuLoad: -1
    property real gpuTemp: -1
    property real vramUsed: -1
    property real vramTotal: -1
    property real power: -1
    property real powerCap: -1
    property real clock: -1
    property real clockMax: -1
    property real cpuLoad: -1
    property real cpuTemp: -1

    readonly property bool hasVram: root.vramTotal > 0

    function _num(v) {
        return typeof v === "number" && isFinite(v) ? v : -1
    }

    function reset() {
        root.ready = false
        root.vendor = ""
        root.approx = false
        root.gpuLoad = -1
        root.gpuTemp = -1
        root.vramUsed = -1
        root.vramTotal = -1
        root.power = -1
        root.powerCap = -1
        root.clock = -1
        root.clockMax = -1
        root.cpuLoad = -1
        root.cpuTemp = -1
    }

    function handleLine(line) {
        let s = null
        try { s = JSON.parse(line) } catch (e) { return }
        if (!s || typeof s !== "object") return

        root.vendor = s.vendor ?? ""
        root.approx = s.approx === true
        root.gpuLoad = root._num(s.load)
        root.gpuTemp = root._num(s.temp)
        root.vramUsed = root._num(s.vramUsed)
        root.vramTotal = root._num(s.vramTotal)
        root.power = root._num(s.power)
        root.powerCap = root._num(s.powerCap)
        root.clock = root._num(s.clock)
        root.clockMax = root._num(s.clockMax)
        root.cpuLoad = root._num(s.cpu)
        root.cpuTemp = root._num(s.cpuTemp)
        root.ready = true
    }

    onWantedChanged: {
        if (root.wanted) {
            poller.running = true
        } else {
            poller.running = false
            root.reset()
        }
    }

    Process {
        id: poller
        command: ["python3", root.script, "1"]

        stdout: SplitParser {
            onRead: line => root.handleLine(line)
        }

        onExited: if (root.wanted) restartTimer.restart()
    }

    Timer {
        id: restartTimer
        interval: 5000
        onTriggered: if (root.wanted) poller.running = true
    }
}
