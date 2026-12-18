pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// Push-to-talk voice input for the AI panel.
// The heavy lifting (recording + live Whisper transcription) happens in scripts/ai_voice.py; this file
// only tracks the state, forwards hold/release, and hands the finished sentence to Ai.submit().
Singleton {
    id: root

    // idle -> starting -> listening -> finishing -> idle
    property string state: "idle"
    property string partial: ""
    property string notice: ""
    property bool modelLoading: false

    // True once the press has lasted long enough to be "talking" (a shorter press is a tap).
    property bool held: false
    // Text that was already typed when the press began. The spoken words are appended to it.
    property string prefix: ""
    // True when the last session ended by sending a message, so the input box should be emptied.
    property bool lastSent: false

    // A short press (not a hold): the panel treats it as the normal "send" click.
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

    // ---- setup / status -------------------------------------------------------------------------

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

    // Shows the status in the chat once it is known (used by /voice).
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

    // ---- push to talk ---------------------------------------------------------------------------

    function _flash(msg) {
        root.notice = msg
        noticeTimer.restart()
    }

    // typed text + spoken words, joined by one space
    function compose(spoken) {
        const p = String(root.prefix), s = String(spoken)
        if (p === "") return s
        if (s === "") return p
        return /\s$/.test(p) ? p + s : p + " " + s
    }

    // Called when the user presses the orb / Enter. `typed` is whatever is already in the input box.
    // Returns false when voice is not available; the caller then treats the press as a normal click.
    function begin(typed) {
        if (root.state !== "idle") return false
        const pre = String(typed || "")
        if (pre.trim()[0] === "/") return false          // a typed command stays a command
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
        // With an empty box the press can only mean "talk", so the microphone opens at once and no word
        // is lost. With typed text it may just be Enter/click to send, so the microphone waits for the hold.
        if (pre.trim() === "") root._startRecording()
        return true
    }

    function _startRecording() {
        if (root._started) return
        root._started = true
        root._send({ cmd: "start", id: root._sid }, true)
    }

    // Called when the user lets go. A press shorter than the hold time is only a tap.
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
        root._sid++          // anything the helper still says about this session is stale now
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
        // Speech must never turn into a slash command.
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
            root.prefix = full          // nothing is lost: the words go back into the input box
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

    // A press longer than this is talking, not a tap.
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

    // Safety net: the helper normally answers within a second or two of letting go.
    Timer {
        id: finishTimer
        interval: 25000
        onTriggered: {
            root.cancel()
            root._flash("Voice transcription timed out")
        }
    }
}
