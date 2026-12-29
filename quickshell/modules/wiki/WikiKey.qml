import QtQuick
import qs.common

Rectangle {
    id: root

    property string label: ""
    property bool active: false
    readonly property real u: Theme.u
    readonly property bool pressedLook: hh.hovered || root.active

    implicitWidth: face.implicitWidth + 2
    implicitHeight: face.implicitHeight + 2 + 3
    radius: 6 * u
    color: root.pressedLook ? Qt.alpha(WikiPalette.hi, 0.55) : Theme.inkA(0.24)
    Behavior on color { ColorAnimation { duration: 90 } }

    HoverHandler { id: hh }

    Rectangle {
        id: face
        anchors {
            fill: parent
            topMargin: root.pressedLook ? 3 : 1
            leftMargin: 1
            rightMargin: 1
            bottomMargin: root.pressedLook ? 1 : 3
        }
        Behavior on anchors.topMargin { NumberAnimation { duration: 90 } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: 90 } }
        radius: root.radius - 1
        color: Theme.glassLight ? (root.pressedLook ? "#ffffff" : "#f0f3fa")
                                : (root.pressedLook ? "#2f333d" : "#262a33")
        implicitWidth: txt.implicitWidth + 14 * root.u
        implicitHeight: txt.implicitHeight + 4 * root.u

        Text {
            id: txt
            anchors.centerIn: parent
            text: root.label
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: Math.round(9.5 * root.u)
            font.weight: Font.Medium
        }
    }
}
