import QtQuick
import QtQuick.Layouts
import qs.common

Rectangle {
    id: root

    property var keys: []
    property string label: ""
    property real enter: 0
    readonly property real u: Theme.u
    readonly property bool hovered: hh.hovered

    Layout.fillWidth: true
    implicitHeight: Math.max(30 * u, row.implicitHeight + 8 * u)
    radius: 10 * u
    color: root.hovered ? Theme.inkA(WikiPalette.light ? 0.045 : 0.06) : "transparent"
    opacity: enter
    transform: Translate { x: (1 - root.enter) * -14 * root.u }

    Behavior on color { ColorAnimation { duration: 120 } }

    Component.onCompleted: enterAnim.start()

    SequentialAnimation {
        id: enterAnim
        PauseAnimation { duration: 180 }
        NumberAnimation { target: root; property: "enter"; from: 0; to: 1; duration: 360; easing.type: Easing.OutCubic }
    }

    HoverHandler { id: hh }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 6 * root.u
        anchors.rightMargin: 6 * root.u
        spacing: 10 * root.u

        WikiText {
            Layout.fillWidth: true
            text: root.label
            size: 11
            strong: true
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }

        Row {
            id: keyRow
            Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
            spacing: 4 * root.u

            Repeater {
                model: root.keys

                Row {
                    required property int index
                    required property string modelData
                    spacing: 4 * root.u

                    Text {
                        visible: index > 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "+"
                        color: root.hovered ? WikiPalette.hi : WikiPalette.inkFaint
                        Behavior on color { ColorAnimation { duration: 120 } }
                        font.family: Theme.font
                        font.pixelSize: Math.round(9.5 * root.u)
                    }
                    WikiKey {
                        anchors.verticalCenter: parent.verticalCenter
                        label: modelData
                        active: root.hovered
                    }
                }
            }
        }
    }
}
