import QtQuick
import qs.common

Item {
    id: root

    property real u: Theme.u
    property bool active: false
    property string label: ""
    property string value: "--"
    property real frac: -1
    property bool hot: false

    implicitHeight: col.implicitHeight

    readonly property real barFrac: root.active && root.frac >= 0 ? Math.max(0, Math.min(1, root.frac)) : 0

    Column {
        id: col
        width: parent.width
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(3 * root.u)

        Text {
            width: parent.width
            text: root.label
            elide: Text.ElideRight
            color: root.active ? Theme.inkA(0.6) : Theme.inkA(0.25)
            font.family: Theme.font
            font.pixelSize: Math.round(8 * root.u)
        }

        Text {
            width: parent.width
            text: root.active ? root.value : "--"
            elide: Text.ElideRight
            color: !root.active ? Theme.inkA(0.3) : (root.hot ? Theme.warn : Theme.ink)
            font.family: Theme.font
            font.pixelSize: Math.round(9.5 * root.u)
            font.weight: Font.Medium
        }

        Rectangle {
            width: parent.width
            height: Math.max(2, Math.round(3 * root.u))
            radius: height / 2
            color: Theme.inkA(root.active ? 0.14 : 0.08)

            Rectangle {
                width: parent.width * root.barFrac
                height: parent.height
                radius: parent.radius
                color: root.hot ? Theme.warn : Theme.accent1

                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }
}
