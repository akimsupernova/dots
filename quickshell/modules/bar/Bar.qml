import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import qs.common
import qs.services

PanelWindow {
    id: bar

    property var modelData
    screen: modelData
    visible: !LockState.locked

    property real hide: Fullscreen.isFull(bar.screen?.name ?? "") ? 1 : 0

    Behavior on hide {
        NumberAnimation {
            duration: 420
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1]
        }
    }

    anchors { top: true; left: true; right: true }
    margins { left: Theme.gap; right: Theme.gap }
    implicitHeight: Theme.gap + Theme.barHeight
    exclusiveZone: Theme.gap + Theme.barHeight
    color: "transparent"
    mask: Region { item: surface }

    WlrLayershell.layer: WlrLayer.Overlay

    WlrLayershell.namespace: "Glassveil Shell Bar"

    Rectangle {
        id: surface
        y: Theme.gap - bar.hide * (Theme.gap + Theme.barHeight)
        width: parent.width
        height: Theme.barHeight
        visible: bar.hide < 1
        radius: Theme.radius
        color: Theme.tint

        ActiveWindow {
            visible: Prefs.barTitle
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: middle.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
        }

        Row {
            id: middle
            anchors.centerIn: parent
            spacing: 2.5

            BarGroup {
                visible: Prefs.barResources || media.active
                Resources { visible: Prefs.barResources; trimEnd: !media.active; Layout.alignment: Qt.AlignVCenter }
                Media     { id: media; Layout.alignment: Qt.AlignVCenter }
            }
            BarGroup {
                visible: Prefs.barWorkspaces
                Workspaces { Layout.alignment: Qt.AlignVCenter }
            }
            BarGroup {
                visible: Prefs.barClock
                Clock   { Layout.alignment: Qt.AlignVCenter }
            }
        }

        RowLayout {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 5
            spacing: 0

            Tray { visible: Prefs.barTray }
            StatusIcons {
                visible: Prefs.barStatus
                Layout.leftMargin: 5
                Layout.rightMargin: 6
            }
            WeatherStatus { Layout.alignment: Qt.AlignVCenter }
            Battery {}
            Volume { visible: Prefs.barVolume }
        }
    }
}
