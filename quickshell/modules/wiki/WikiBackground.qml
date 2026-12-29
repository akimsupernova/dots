import QtQuick
import qs.common

Rectangle {
    id: root
    radius: 0
    color: WikiPalette.surface
    border.width: 0
    clip: true

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.accent1, WikiPalette.light ? 0.16 : 0.20) }
            GradientStop { position: 0.42; color: Qt.alpha(Theme.accent1, WikiPalette.light ? 0.03 : 0.05) }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.tint, WikiPalette.light ? 0.28 : 0.42) }
        }
    }

    Rectangle {
        width: Math.max(root.width, root.height) * 0.72
        height: width
        radius: width / 2
        x: -width * 0.22
        y: -height * 0.34
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: Qt.alpha(Theme.accent1, WikiPalette.light ? 0.22 : 0.28) }
            GradientStop { position: 1.0; color: "transparent" }
        }
        opacity: 0.75
    }

    Rectangle {
        width: Math.max(root.width, root.height) * 0.60
        height: width
        radius: width / 2
        x: root.width - width * 0.62
        y: root.height - height * 0.56
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.accent1, WikiPalette.light ? 0.16 : 0.22) }
        }
        opacity: 0.65
    }

    Canvas {
        id: gridCanvas
        anchors.fill: parent
        opacity: WikiPalette.light ? 0.055 : 0.045
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()

        Connections {
            target: Theme
            function onInkChanged() { gridCanvas.requestPaint() }
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const step = Math.max(28, Math.round(40 * Theme.u))
            ctx.strokeStyle = WikiPalette.ink.toString()
            ctx.lineWidth = 1
            ctx.beginPath()
            for (let x = 0; x <= width; x += step) {
                ctx.moveTo(x + 0.5, 0)
                ctx.lineTo(x + 0.5, height)
            }
            for (let y = 0; y <= height; y += step) {
                ctx.moveTo(0, y + 0.5)
                ctx.lineTo(width, y + 0.5)
            }
            ctx.stroke()
        }
    }
}
