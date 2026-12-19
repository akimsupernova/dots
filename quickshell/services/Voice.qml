pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

Singleton {
    id: root

    property string state: "idle"
    property string partial: ""
    property string notice: ""
    property bool modelLoading: false

    property bool held: false
    property string prefix: ""
    property bool lastSent: false

    signal tapped()

    property bool checked: false
    property bool installed: false
    property bool venvOk: false
    property bool modelOk: false
    property string model: ""
    property string lang: "auto"
    property string recorder: ""
    property string python: ""
    property var downloaded: []

    readonly property string script: Quickshell.shellPath("scripts/ai_voice.py")

    property int _sid: 0
    property bool _started: false
    property var _pending: []
    property string _report: ""

    function refresh() {
        if (statusProc.running) return
        statusProc.running = true
    }

    function _status(raw) {
        let j = null
        try { j = JSON.parse(String(raw).trim().split("\n").pop()) } catch (e) {}
        if (!j || !j.ok) return
        root.checked = true
        root.installed = !!j.installed
        root.venvOk = !!j.venv
        root.modelOk = !!j.model_ready
        root.model = String(j.model || "")
        root.lang = String(j.lang || "auto")
        root.recorder = String(j.recorder || "")
        root.python = String(j.python || "")
        root.downloaded = j.downloaded || []
        if (root.installed) root._ensureDaemon()
        if (root._report !== "") {
            const extra = root._report
            root._report = ""
            Ai._sys(root.summary() + "\n\n" + extra)
        }
    }

    function report(extra) {
        root._report = extra
        root.refresh()
    }

    function summary() {
        if (!root.checked) return "Checking voice input…"
        return "Voice input: **" + (root.installed ? "ready" : "not ready") + "**\n" +
            "- model: `" + root.model + "`" + (root.modelOk ? "" : " (not downloaded)") + "\n" +
            "- language: `" + root.lang + "`\n" +
            "- recorder: " + (root.recorder !== "" ? "`" + root.recorder + "`" : "none found") + "\n" +
            "- downloaded models: " + (root.downloaded.length > 0 ? root.downloaded.map(m => "`" + m + "`").join(" ") : "none")
    }

    function _whyNot() {
        if (!root.venvOk) return "Voice input isn't installed yet. Type /voice setup"
        if (!root.modelOk) return "The speech model isn't downloaded. Type /voice setup"
        if (root.recorder === "") return "No recorder found. Install pipewire or libpulse"
        return "Voice input isn't ready"
    }

    function setup(model) {
        Quickshell.execDetached(["kitty", "--hold", "python3", root.script, "setup", model])
    }

    function setLang(code) { _config("lang", code) }
    function setModel(name) { _config("model", name) }
    function _config(key, value) {
        if (cfgProc.running) return
        cfgProc.command = ["python3", root.script, "config", key, String(value)]
        cfgProc.running = true
    }
    function _configDone(raw) {
        let j = null
        try { j = JSON.parse(String(raw).trim().split("\n").pop()) } catch (e) {}
        if (!j) return Ai._sys("Could not change the voice setting.", true)
        if (!j.ok) return Ai._sys(String(j.error || "Could not change the voice setting."), true)
        root.refresh()
        Ai._sys(j.lang !== undefined ? "Voice language: `" + j.lang + "`." : "Voice model: `" + j.model + "`.")
    }

    function _flash(msg) {
        root.notice = msg
        noticeTimer.restart()
    }

    function compose(spoken) {
        const p = String(root.prefix), s = String(spoken)
        if (p === "") return s
        if (s === "") return p
        return /\s$/.test(p) ? p + s : p + " " + s
    }

    function begin(typed) {
        if (root.state !== "idle") return false
        const pre = String(typed || "")
        if (pre.trim()[0] === "/") return false
        if (!root.checked) {
            root.refresh()
            root._flash("Checking voice setup, hold again in a moment")
            return false
        }
        if (!root.installed) {
            root._flash(root._whyNot())
            root.refresh()
            return false
        }
        if (Ai.busy) return false
        root._sid++
        root.partial = ""
        root.notice = ""
        root.modelLoading = false
        root.held = false
        root.lastSent = false
        root.prefix = pre
        root._started = false
        root.state = "starting"
        holdTimer.restart()
        if (pre.trim() === "") root._startRecording()
        return true
    }

    function _startRecording() {
        if (root._started) return
        root._started = true
        root._send({ cmd: "start", id: root._sid }, true)
    }

    function end() {
        if (root.state !== "starting" && root.state !== "listening") return
        if (!root.held) {
            const empty = root.prefix.trim() === ""
            root.cancel()
            if (empty) root._flash("Hold the orb (or Enter) and speak")
            root.tapped()
            return
        }
        root.state = "finishing"
        finishTimer.restart()
        root._send({ cmd: "stop" }, false)
    }

    function cancel() {
        if (root.state === "idle") return
        root._sid++
        const had = root._started
        root.state = "idle"
        root.held = false
        root.lastSent = false
        root.partial = ""
        root.modelLoading = false
        root._started = false
        holdTimer.stop()
        finishTimer.stop()
        if (had) root._send({ cmd: "cancel" }, false)
    }

    function _ensureDaemon() {
        if (!root.installed || daemon.running) return
        daemon.command = [root.python, root.script, "serve"]
        daemon.running = true
    }

    function _send(obj, queue) {
        const line = JSON.stringify(obj) + "\n"
        if (daemon.running) { daemon.write(line); return }
        if (!queue) return
        root._pending = root._pending.concat([line])
        root._ensureDaemon()
        if (daemon.running) root._flushPending()
    }

    function _flushPending() {
        const p = root._pending
        root._pending = []
        for (const l of p) daemon.write(l)
    }

    function _line(data) {
        let o = null
        try { o = JSON.parse(data) } catch (e) { return }
        if (!o || o.t === "hello" || o.t === "bye") return
        if (o.id !== undefined && o.id !== root._sid) return
        if (root.state === "idle") return
        if (o.t === "loading") root.modelLoading = true
        else if (o.t === "listening") { if (root.state === "starting") root.state = "listening" }
        else if (o.t === "partial") { root.modelLoading = false; root.partial = String(o.text || "") }
        else if (o.t === "final") root._done(String(o.text || ""), String(o.reason || ""))
        else if (o.t === "error") root._fail(String(o.msg || "Voice input failed"))
    }

    function _done(text, reason) {
        finishTimer.stop()
        root.modelLoading = false
        const spoken = String(text).replace(/^[\/\s]+/, "").trim()
        root.held = false
        root._started = false
        root.partial = ""
        if (spoken === "") {
            root.lastSent = false
            root.state = "idle"
            root._flash(reason === "silence" ? "I didn't hear anything" : "I couldn't make out any words")
            return
        }
        const full = root.compose(spoken)
        if (Ai.busy) {
            root.prefix = full
            root.lastSent = false
            root.state = "idle"
            root._flash("The AI is still answering")
            return
        }
        root.lastSent = true
        root.state = "idle"
        Ai.submit(full)
    }

    function _fail(msg) {
        finishTimer.stop()
        holdTimer.stop()
        root.state = "idle"
        root.held = false
        root.lastSent = false
        root._started = false
        root.partial = ""
        root.modelLoading = false
        root._flash(msg)
    }

    Process {
        id: statusProc
        command: ["python3", root.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: root._status(this.text)
        }
    }

    Process {
        id: cfgProc
        stdout: StdioCollector {
            onStreamFinished: root._configDone(this.text)
        }
    }

    Process {
        id: daemon
        stdinEnabled: true
        stdout: SplitParser {
            onRead: data => root._line(data)
        }
        onStarted: root._flushPending()
        onExited: {
            root._pending = []
            if (root.state !== "idle") root._fail("The voice helper stopped unexpectedly")
        }
    }

    Timer {
        id: holdTimer
        interval: 300
        onTriggered: {
            if (root.state !== "starting" && root.state !== "listening") return
            root.held = true
            root._startRecording()
        }
    }

    Timer {
        id: noticeTimer
        interval: 4000
        onTriggered: root.notice = ""
    }

    Timer {
        id: finishTimer
        interval: 25000
        onTriggered: {
            root.cancel()
            root._flash("Voice transcription timed out")
        }
    }
}
