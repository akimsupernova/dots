import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.common

Rectangle {
    id: root

    property string code: ""
    property bool copied: false
    readonly property real u: Theme.u

    Layout.fillWidth: true
    implicitHeight: Math.round(36 * u)
    radius: 11 * u
    color: root.copied ? Qt.alpha(WikiPalette.hi, 0.14)
                       : Theme.inkA(area.containsMouse ? (WikiPalette.light ? 0.085 : 0.12) : (WikiPalette.light ? 0.055 : 0.08))
    border.width: 1
    border.color: root.copied ? Qt.alpha(WikiPalette.hi, 0.45)
                              : (area.containsMouse ? WikiPalette.lineStrong : WikiPalette.line)
    Behavior on color { ColorAnimation { duration: 130 } }
    Behavior on border.color { ColorAnimation { duration: 130 } }

    Text {
        id: prompt
        anchors.left: parent.left
        anchors.leftMargin: 12 * root.u
        anchors.verticalCenter: parent.verticalCenter
        text: "$"
        color: root.copied ? WikiPalette.hi : WikiPalette.inkFaint
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: Math.round(10.5 * root.u)
        font.bold: true
    }

    Text {
        anchors.left: prompt.right
        anchors.leftMargin: 8 * root.u
        anchors.right: copyBadge.left
        anchors.rightMargin: 8 * root.u
        anchors.verticalCenter: parent.verticalCenter
        text: root.code
        elide: Text.ElideRight
        color: WikiPalette.ink
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: Math.round(10.5 * root.u)
    }

    Rectangle {
        id: copyBadge
        anchors.right: parent.right
        anchors.rightMargin: 7 * root.u
        anchors.verticalCenter: parent.verticalCenter
        height: Math.round(22 * root.u)
        width: badgeRow.implicitWidth + 12 * root.u
        radius: 7 * root.u
        color: root.copied ? Qt.alpha(WikiPalette.hi, 0.22) : Theme.inkA(0.08)
        opacity: (area.containsMouse || root.copied) ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 120 } }

        Row {
            id: badgeRow
            anchors.centerIn: parent
            spacing: 4 * root.u
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                name: root.copied ? "check" : "copy"
                size: Math.round(11 * root.u)
                color: root.copied ? WikiPalette.hi : WikiPalette.inkDim
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.copied ? "Copied" : "Copy"
                color: root.copied ? WikiPalette.hi : WikiPalette.inkDim
                font.family: Theme.font
                font.pixelSize: Math.round(9.5 * root.u)
                font.weight: Font.Medium
            }
        }
    }

    Timer {
        id: resetTimer
        interval: 1400
        onTriggered: root.copied = false
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Quickshell.execDetached(["wl-copy", root.code])
            root.copied = true
            resetTimer.restart()
        }
    }
}
