import QtQuick
import QtQuick.Layouts
import qs.common

Rectangle {
    id: card

    property string title: ""
    property string subtitle: ""
    property string icon: ""
    property int order: 0
    property real enter: 0
    readonly property real u: Theme.u
    readonly property bool hovered: cardHover.hovered
    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: inner.implicitHeight + 44 * u
    radius: 22 * u
    color: "transparent"
    border.width: 1
    border.color: hovered ? Qt.alpha(WikiPalette.hi, 0.28) : WikiPalette.line
    opacity: enter
    transform: Translate { y: (1 - card.enter) * 16 * card.u }

    Behavior on border.color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }

    HoverHandler { id: cardHover }

    Component.onCompleted: enterAnim.start()

    SequentialAnimation {
        id: enterAnim
        PauseAnimation { duration: 80 + card.order * 45 }
        NumberAnimation { target: card; property: "enter"; from: 0; to: 1; duration: 420; easing.type: Easing.OutCubic }
    }

    ColumnLayout {
        id: inner
        anchors.fill: parent
        anchors.margins: 22 * card.u
        spacing: 16 * card.u

        RowLayout {
            Layout.fillWidth: true
            spacing: 12 * card.u

            Rectangle {
                visible: card.icon !== ""
                Layout.preferredWidth: Math.round(38 * card.u)
                Layout.preferredHeight: Math.round(38 * card.u)
                radius: 12 * card.u
                color: Qt.alpha(WikiPalette.hi, WikiPalette.light ? 0.14 : 0.18)
                border.width: 1
                border.color: Qt.alpha(WikiPalette.hi, 0.28)

                Icon {
                    anchors.centerIn: parent
                    name: card.icon
                    size: Math.round(18 * card.u)
                    color: WikiPalette.hi
                }
            }

            Column {
                Layout.fillWidth: true
                spacing: 2 * card.u
                Text {
                    text: card.title
                    color: WikiPalette.ink
                    font.family: Theme.font
                    font.pixelSize: Math.round(14.5 * card.u)
                    font.weight: Font.DemiBold
                    font.letterSpacing: -0.2 * card.u
                }
                Text {
                    visible: card.subtitle !== ""
                    text: card.subtitle
                    color: WikiPalette.inkFaint
                    font.family: Theme.font
                    font.pixelSize: Math.round(10.5 * card.u)
                }
            }
        }

        Rectangle {
            height: Math.max(2, Math.round(2 * card.u))
            radius: height / 2
            color: Theme.accent1
            Layout.preferredWidth: 28 * card.u * card.enter
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 10 * card.u
        }
    }
}
