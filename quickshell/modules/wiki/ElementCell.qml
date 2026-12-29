import QtQuick
import qs.common

Rectangle {
    id: root

    property int num: 0
    property string sym: ""
    property string label: ""
    property string mass: ""
    property color tone: "white"
    property bool selected: false
    property int delay: 0
    readonly property bool hovered: hh.hovered
    property real enter: 0

    radius: Math.max(6, height * 0.14)
    color: Qt.alpha(tone, hovered || selected ? (WikiPalette.light ? 0.34 : 0.42) : (WikiPalette.light ? 0.16 : 0.22))
    border.width: selected ? 1.5 : 1
    border.color: Qt.alpha(tone, selected ? 0.95 : (hovered ? 0.78 : 0.42))
    scale: hovered ? 1.10 : 1
    z: hovered ? 5 : (selected ? 2 : 0)
    opacity: enter

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }
    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    Component.onCompleted: enterAnim.start()
    SequentialAnimation {
        id: enterAnim
        PauseAnimation { duration: 90 + root.delay }
        NumberAnimation { target: root; property: "enter"; from: 0; to: 1; duration: 300; easing.type: Easing.OutCubic }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Math.max(4, root.radius - 1)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, WikiPalette.light ? 0.32 : 0.14) }
            GradientStop { position: 0.45; color: "transparent" }
        }
    }

    HoverHandler { id: hh }

    Text {
        x: root.height * 0.08
        y: root.height * 0.06
        text: root.num
        color: WikiPalette.inkDim
        font.family: Theme.font
        font.pixelSize: Math.max(7, Math.round(root.height * 0.135))
        font.weight: Font.Medium
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: root.height * 0.08
        y: root.height * 0.06
        text: root.mass
        color: WikiPalette.inkDim
        font.family: Theme.font
        font.pixelSize: Math.max(7, Math.round(root.height * 0.12))
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.21
        text: root.sym
        color: WikiPalette.ink
        font.family: Theme.font
        font.pixelSize: Math.round(Math.min(root.height * 0.42, root.width * 0.38))
        font.bold: true
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.07
        width: parent.width - 6
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        elide: Text.ElideRight
        color: WikiPalette.ink
        opacity: 0.88
        font.family: Theme.font
        font.pixelSize: Math.max(7, Math.round(root.height * 0.12))
    }
}
