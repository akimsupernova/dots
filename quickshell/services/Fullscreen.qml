pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root

    property list<string> screens: []
    readonly property bool active: root.isFull(Hyprland.focusedMonitor?.name ?? "")

    function init() {}

    function isFull(name: string): bool { return root.screens.indexOf(name) >= 0 }

    function refresh() { debounce.restart() }

    function refreshNow() {
        if (query.running) debounce.restart()
        else query.running = true
    }

    Timer {
        id: debounce
        interval: 60
        onTriggered: root.refreshNow()
    }

    Process {
        id: query
        command: ["sh", "-c", "printf '['; hyprctl -j monitors; printf ','; hyprctl -j clients; printf ']'"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const [monitors, clients] = JSON.parse(this.text)
                    const full = new Set(clients.filter(c => c.fullscreen >= 2).map(c => c.workspace.id))
                    root.screens = monitors
                        .filter(m => full.has(m.specialWorkspace?.id || m.activeWorkspace.id))
                        .map(m => m.name)
                } catch (e) {
                    console.warn("Fullscreen query failed:", e)
                }
            }
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            switch (event.name) {
            case "fullscreen":
                root.refreshNow()
                break
            case "workspace":
            case "workspacev2":
            case "activewindow":
            case "activewindowv2":
            case "focusedmon":
            case "focusedmonv2":
            case "openwindow":
            case "closewindow":
            case "movewindow":
            case "movewindowv2":
            case "activespecial":
                root.refresh()
            }
        }
    }

    Component.onCompleted: root.refresh()
}
