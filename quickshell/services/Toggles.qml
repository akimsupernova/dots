pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

Singleton {
    id: root

    property bool keepAwake: false
    property bool nightLight: false
    property bool nightAvailable: false
    readonly property int nightTemp: Prefs.nightTemp

    property bool gameMode: false
    property bool _gamePrevDnd: false
    property bool _gamePrevAwake: false
    property bool _gameRestoring: false
    property bool _gameAuto: false
    property var _runningGames: []

    readonly property string _runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string _gameStateFile: root._runtimeDir + "/glassveil-gamemode"
    readonly property string _gameProfileFile: root._runtimeDir + "/glassveil-prevprofile"
    readonly property string _gameHyprOn: "hl.config({ "
        + "animations = { enabled = false }, "
        + "decoration = { blur = { enabled = false }, shadow = { enabled = false } }, "
        + "general = { allow_tearing = true } })"

    property bool _cycling: false
    property bool _primed: false
    property bool _inWindow: false

    function init(): void {}

    IpcHandler {
        target: "gamemode"

        function started(id: string): void {
            if (!root._runningGames.includes(id))
                root._runningGames = [...root._runningGames, id]
            if (!root.gameMode) {
                root._gameAuto = true
                root.gameMode = true
            }
        }

        function stopped(id: string): void {
            root._runningGames = root._runningGames.filter(game => game !== id)
            if (root._runningGames.length === 0 && root._gameAuto)
                root.gameMode = false
        }
    }

    Process {
        running: root.keepAwake
        command: ["systemd-inhibit", "--what=idle", "--who=Glassveil Shell",
                  "--why=Keep awake", "--mode=block", "sleep", "infinity"]
    }

    Process {
        running: root.nightLight && root.nightAvailable && !root._cycling
        command: ["hyprsunset", "-t", String(root.nightTemp)]
    }

    onGameModeChanged: {
        if (root.gameMode) {
            if (!root._gameRestoring) {
                root._gamePrevDnd = Notifs.dnd
                root._gamePrevAwake = root.keepAwake
                Quickshell.execDetached(["sh", "-c", 'printf "%s %s %s" "$1" "$2" "$3" > "$4"', "sh",
                    root._gamePrevDnd ? "1" : "0", root._gamePrevAwake ? "1" : "0",
                    root._gameAuto ? "1" : "0", root._gameStateFile])
                Sounds.play("gamemode")
                Quickshell.execDetached(["notify-send", "-a", "Game mode", "-i", "input-gaming",
                    "-h", "string:x-canonical-private-synchronous:game-mode",
                    "Gamemode enabled", "Where FPS go brrr?"])
            }
            root._gameRestoring = false

            Notifs.dnd = true
            root.keepAwake = true
            Quickshell.execDetached(["hyprctl", "eval", root._gameHyprOn])
            Quickshell.execDetached(["sh", "-c",
                'f="$1"; [ -s "$f" ] || powerprofilesctl get > "$f" 2>/dev/null; powerprofilesctl set performance 2>/dev/null',
                "sh", root._gameProfileFile])
        } else {
            root._gameAuto = false
            Notifs.dnd = root._gamePrevDnd
            root.keepAwake = root._gamePrevAwake
            Quickshell.execDetached(["hyprctl", "reload"])
            HyprLook.init()
            Quickshell.execDetached(["sh", "-c",
                'p=$(cat "$1" 2>/dev/null); powerprofilesctl set "${p:-balanced}" 2>/dev/null; rm -f "$1" "$2"',
                "sh", root._gameProfileFile, root._gameStateFile])
        }
    }

    Process {
        running: true
        command: ["sh", "-c", 'cat "$1" 2>/dev/null', "sh", root._gameStateFile]

        stdout: StdioCollector {
            onStreamFinished: {
                const m = this.text.trim().match(/^([01]) ([01])(?: ([01]))?$/)
                if (!m) return
                root._gamePrevDnd = m[1] === "1"
                root._gamePrevAwake = m[2] === "1"
                root._gameAuto = m[3] === "1"
                root._gameRestoring = true
                root.gameMode = true
            }
        }
    }

    onNightTempChanged: {
        if (root.nightLight && root.nightAvailable) {
            root._cycling = true
            cycleTimer.restart()
        }
    }

    Timer {
        id: cycleTimer
        interval: 450
        onTriggered: root._cycling = false
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.nightAvailable = code === 0
    }

    function _nowMin() {
        const d = new Date()
        return d.getHours() * 60 + d.getMinutes()
    }

    function _inSchedule() {
        const s = Prefs.nightStart
        const e = Prefs.nightEnd
        const n = root._nowMin()
        if (s === e) return false
        return s < e ? (n >= s && n < e) : (n >= s || n < e)
    }

    function _tick() {
        if (!Prefs.nightSchedule) { root._primed = false; return }
        const cur = root._inSchedule()
        if (!root._primed || cur !== root._inWindow) {
            root._primed = true
            root._inWindow = cur
            root.nightLight = cur
        }
    }

    Timer {
        interval: 30000
        repeat: true
        running: Prefs.nightSchedule
        triggeredOnStart: true
        onTriggered: root._tick()
    }

    Connections {
        target: Prefs
        function onNightScheduleChanged() { root._primed = false; root._tick() }
        function onNightStartChanged() { root._primed = false; root._tick() }
        function onNightEndChanged() { root._primed = false; root._tick() }
    }
}
