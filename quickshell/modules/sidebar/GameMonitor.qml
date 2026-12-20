import QtQuick
import QtQuick.Layouts
import qs.common
import qs.services

Rectangle {
    id: root

    property real u: Theme.u

    readonly property bool on: Toggles.gameMode
    readonly property bool shown: root.visible && (Window.window ? Window.window.visible : true)
    readonly property bool live: root.on && root.shown
    readonly property bool hasData: root.on && GameStats.ready

    readonly property real memFrac: ResourceUsage.memoryUsed
    readonly property bool hasPower: GameStats.power >= 0
    readonly property bool hasClock: GameStats.clock >= 0

    property bool _counted: false

    implicitHeight: Math.round(90 * u)
    radius: Math.round(16 * u)
    color: Theme.inkA(root.on ? 0.1 : 0.06)
    Behavior on color { ColorAnimation { duration: 140 } }

    function _sync() {
        if (root.live && !root._counted) {
            root._counted = true
            GameStats.watchers += 1
        } else if (!root.live && root._counted) {
            root._counted = false
            GameStats.watchers -= 1
        }
    }

    onLiveChanged: root._sync()
    Component.onCompleted: root._sync()
    Component.onDestruction: {
        if (root._counted) {
            root._counted = false
            GameStats.watchers -= 1
        }
    }

    function fmtBytes(b) {
        const g = b / 1073741824
        return (g >= 10 ? Math.round(g) : g.toFixed(1)) + " GB"
    }

    function fmtClock(mhz) {
        return mhz >= 1000 ? (mhz / 1000).toFixed(2) + " GHz" : Math.round(mhz) + " MHz"
    }

    readonly property string gpuText: root.hasData && GameStats.gpuLoad >= 0
        ? (GameStats.approx ? "~" : "") + Math.round(GameStats.gpuLoad * 100) + "%"
        : "--"

    readonly property string cpuText: {
        if (GameStats.cpuLoad < 0) return "--"
        const base = Math.round(GameStats.cpuLoad * 100) + "%"
        return GameStats.cpuTemp >= 0 ? base + " · " + Math.round(GameStats.cpuTemp) + "°" : base
    }

    Rectangle {
        id: dot
        width: Math.round(5 * root.u)
        height: width
        radius: width / 2
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: Math.round(7 * root.u)
        anchors.rightMargin: Math.round(8 * root.u)
        color: root.on ? Theme.accent1 : Theme.inkA(0.25)

        SequentialAnimation on opacity {
            running: root.live
            loops: Animation.Infinite
            onRunningChanged: if (!running) dot.opacity = 1

            NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Math.round(10 * root.u)
        spacing: Math.round(12 * root.u)

        Item {
            Layout.preferredWidth: Math.round(54 * root.u)
            Layout.fillHeight: true

            CircularProgress {
                anchors.centerIn: parent
                size: Math.round(54 * root.u)
                lineWidth: Math.round(4.5 * root.u)
                value: root.hasData ? Math.max(0, GameStats.gpuLoad) : 0
                colPrimary: Theme.accent1
                colTrack: Theme.inkA(root.on ? 0.14 : 0.08)

                Behavior on value { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }

            Column {
                anchors.centerIn: parent
                spacing: 0

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.gpuText
                    color: root.on ? Theme.ink : Theme.inkA(0.3)
                    font.family: Theme.font
                    font.pixelSize: Math.round(11.5 * root.u)
                    font.bold: true
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "GPU"
                    color: root.on ? Theme.inkA(0.6) : Theme.inkA(0.25)
                    font.family: Theme.font
                    font.pixelSize: Math.round(7.5 * root.u)
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: Math.round(12 * root.u)
            rowSpacing: Math.round(8 * root.u)

            GameStat {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                active: root.hasData
                label: "Temp"
                value: GameStats.gpuTemp >= 0 ? Math.round(GameStats.gpuTemp) + "°C" : "--"
                frac: GameStats.gpuTemp >= 0 ? GameStats.gpuTemp / 100 : -1
                hot: GameStats.gpuTemp >= 85
            }

            GameStat {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                active: root.hasData
                label: GameStats.hasVram ? "VRAM" : "RAM"
                value: GameStats.hasVram ? root.fmtBytes(GameStats.vramUsed) : Math.round(root.memFrac * 100) + "%"
                frac: GameStats.hasVram ? GameStats.vramUsed / GameStats.vramTotal : root.memFrac
                hot: (GameStats.hasVram ? GameStats.vramUsed / GameStats.vramTotal : root.memFrac) >= 0.95
            }

            GameStat {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                active: root.hasData
                label: "CPU"
                value: root.cpuText
                frac: GameStats.cpuLoad
            }

            GameStat {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                active: root.hasData
                label: root.hasPower || !root.hasClock ? "Power" : "Clock"
                value: root.hasPower ? Math.round(GameStats.power) + " W"
                                     : (root.hasClock ? root.fmtClock(GameStats.clock) : "--")
                frac: root.hasPower
                    ? (GameStats.powerCap > 0 ? GameStats.power / GameStats.powerCap : -1)
                    : (root.hasClock && GameStats.clockMax > 0 ? GameStats.clock / GameStats.clockMax : -1)
            }
        }
    }
}
