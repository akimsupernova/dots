pragma Singleton
import QtQuick

QtObject {
    readonly property color accent: Theme.accent1
    readonly property color hi: Theme.accent1
    readonly property color onHi: accent.hslLightness > 0.62 ? "#101216" : "#ffffff"

    readonly property bool light: Theme.glassLight
    readonly property color surface: Qt.alpha(Theme.tint, light ? 0.78 : 0.84)
    readonly property color surfaceElevated: Qt.alpha(Theme.tint, light ? 0.88 : 0.92)
    readonly property color ink: Theme.ink
    readonly property color inkDim: Theme.inkA(0.72)
    readonly property color inkFaint: Theme.inkA(0.48)
    readonly property color line: Theme.inkA(light ? 0.11 : 0.13)
    readonly property color lineStrong: Theme.inkA(light ? 0.18 : 0.22)
    readonly property color card: Theme.inkA(light ? 0.045 : 0.06)
    readonly property color cardHi: Theme.inkA(light ? 0.08 : 0.10)
    readonly property color sheenTop: Qt.rgba(1, 1, 1, light ? 0.55 : 0.12)
    readonly property color sheenBottom: Qt.rgba(1, 1, 1, light ? 0.10 : 0.02)
}
