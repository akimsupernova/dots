import QtQuick
import QtQuick.Effects
import qs.common
import qs.services

Item {
    id: root

    property real u: Theme.u
    readonly property string kind: Prefs.aiTheme
    readonly property int level: Prefs.aiThemeLevel === "low" ? 0 : (Prefs.aiThemeLevel === "high" ? 2 : 1)
    property real cornerRadius: Math.round(10 * u)

    visible: kind !== "none" && !Toggles.gameMode


    layer.enabled: visible
    layer.smooth: true
    layer.samples: 4
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: effectMask
    }

    Item {
        id: effectMask
        visible: false
        width: root.width
        height: root.height
        layer.enabled: true
        layer.smooth: true
        layer.samples: 4

        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            antialiasing: true
            color: "black"
        }
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "rain"
        sourceComponent: rainComponent
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "meteor"
        sourceComponent: meteorComponent
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "sakura"
        sourceComponent: sakuraComponent
    }

    Loader {
        anchors.fill: parent
        active: root.kind === "firefly"
        sourceComponent: fireflyComponent
    }

    Component {
        id: rainComponent

        Item {
            id: field

            Repeater {
                model: [14, 26, 44][root.level]

                Item {
                    id: drop

                    readonly property real slant: 0.2
                    property real len: Math.round((9 + Math.random() * 13) * root.u)
                    property real thick: Math.max(1, Math.round((0.9 + Math.random() * 0.7) * root.u))
                    property bool tinted: Math.random() < 0.3
                    property int dur: 650 + Math.round(Math.random() * 650)
                    property int gap: 0
                    property real startX: 0

                    width: thick
                    height: len
                    y: -len
                    rotation: slant * 180 / Math.PI

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        gradient: Gradient {
                            orientation: Gradient.Vertical
                            GradientStop { position: 0.0; color: Qt.alpha(drop.tinted ? Theme.accent1 : Theme.ink, 0) }
                            GradientStop { position: 1.0; color: Qt.alpha(drop.tinted ? Theme.accent1 : Theme.ink, drop.tinted ? 0.55 : 0.38) }
                        }
                    }

                    SequentialAnimation {
                        running: drop.visible
                        loops: Animation.Infinite

                        ScriptAction {
                            script: {
                                drop.startX = Math.random() * (field.width + field.height * drop.slant)
                                drop.gap = Math.round(Math.random() * 600)
                            }
                        }
                        PauseAnimation { duration: drop.gap }
                        ParallelAnimation {
                            NumberAnimation {
                                target: drop; property: "y"
                                from: -drop.len; to: field.height + drop.len
                                duration: drop.dur
                            }
                            NumberAnimation {
                                target: drop; property: "x"
                                from: drop.startX
                                to: drop.startX - (field.height + drop.len * 2) * drop.slant
                                duration: drop.dur
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: meteorComponent

        Item {
            id: sky

            Repeater {
                model: [3, 5, 8][root.level]

                Item {
                    id: m

                    readonly property real slope: 0.53
                    readonly property real tailLen: Math.round((55 + Math.random() * 70) * root.u)
                    readonly property real thick: Math.max(1, Math.round((1.4 + Math.random() * 0.8) * root.u))
                    readonly property int dur: 900 + Math.round(Math.random() * 600)
                    readonly property int cycle: dur + 600 + Math.round(Math.random() * 2400)
                    readonly property real delay: Math.random() * (cycle - dur)

                    property real phase: 0
                    property real lastPhase: 0
                    property real fx: Math.random()
                    property real fy: Math.random()
                    property real fd: Math.random()

                    readonly property real p: Math.max(0, Math.min(1, (phase * cycle - delay) / dur))
                    readonly property real travel: sky.width * (0.6 + 0.3 * fd)

                    width: tailLen
                    height: thick
                    rotation: -Math.atan(slope) * 180 / Math.PI
                    transformOrigin: Item.Left

                    x: sky.width * (0.35 + 0.65 * fx) + 30 * root.u * fx - travel * p
                    y: -20 * root.u + sky.height * 0.4 * fy + travel * slope * p
                    opacity: (p <= 0 || p >= 1) ? 0 : (p < 0.2 ? p / 0.2 : (p > 0.6 ? (1 - p) / 0.4 : 1))

                    onPhaseChanged: {
                        if (phase < lastPhase) {
                            fx = Math.random()
                            fy = Math.random()
                            fd = Math.random()
                        }
                        lastPhase = phase
                    }

                    NumberAnimation on phase {
                        from: 0
                        to: 1
                        duration: m.cycle
                        loops: Animation.Infinite
                        running: m.visible
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Qt.alpha(Theme.accent1, 0.95) }
                            GradientStop { position: 1.0; color: Qt.alpha(Theme.accent1, 0) }
                        }
                    }

                    Rectangle {
                        width: m.thick * 6
                        height: width
                        radius: width / 2
                        x: -width / 2
                        y: (m.height - height) / 2
                        color: Qt.alpha(Theme.accent1, 0.22)
                    }

                    Rectangle {
                        width: m.thick * 2.4
                        height: width
                        radius: width / 2
                        x: -width / 2
                        y: (m.height - height) / 2
                        color: Theme.ink
                    }
                }
            }
        }
    }

    Component {
        id: sakuraComponent

        Item {
            id: garden

            Repeater {
                model: [8, 14, 24][root.level]

                Rectangle {
                    id: petal

                    readonly property bool tinted: Math.random() < 0.25
                    readonly property color shade: tinted ? Theme.accent1 : (Math.random() < 0.5 ? "#ffb7d5" : "#ff8fbf")
                    readonly property real size: Math.max(4, Math.round((5 + Math.random() * 5) * root.u))
                    readonly property real bx: Math.random()
                    readonly property real swayFx: 0.03 + 0.06 * Math.random()
                    readonly property int swayK: 1 + Math.floor(Math.random() * 3)
                    readonly property int spinK: 1 + Math.floor(Math.random() * 2)
                    readonly property real spinDir: Math.random() < 0.5 ? -1 : 1
                    readonly property real ox: Math.random()
                    readonly property real offset: Math.random()
                    readonly property int dur: 7000 + Math.round(Math.random() * 6000)

                    property real phase: 0

                    readonly property real p: (phase + offset) % 1

                    width: size
                    height: Math.round(size * 1.3)
                    topLeftRadius: width
                    bottomRightRadius: width
                    topRightRadius: width * 0.15
                    bottomLeftRadius: width * 0.15
                    color: Qt.alpha(shade, 0.8)
                    antialiasing: true

                    x: garden.width * (0.05 + 0.9 * bx) + garden.width * swayFx * Math.sin(2 * Math.PI * (p * swayK + ox))
                    y: -height + (garden.height + height * 2) * p
                    rotation: spinDir * 360 * spinK * p + ox * 360

                    NumberAnimation on phase {
                        from: 0
                        to: 1
                        duration: petal.dur
                        loops: Animation.Infinite
                        running: petal.visible
                    }
                }
            }
        }
    }

    Component {
        id: fireflyComponent

        Item {
            id: meadow

            Repeater {
                model: [10, 18, 30][root.level]

                Item {
                    id: fly

                    readonly property bool tinted: Math.random() < 0.4
                    readonly property color glow: tinted ? Theme.accent1 : "#d9ff7a"
                    readonly property real size: Math.max(2, Math.round((2 + Math.random() * 2.5) * root.u))
                    readonly property real bx: 0.06 + 0.88 * Math.random()
                    readonly property real by: 0.06 + 0.88 * Math.random()
                    readonly property real ampFx: 0.04 + 0.08 * Math.random()
                    readonly property real ampFy: 0.04 + 0.1 * Math.random()
                    readonly property real ampX: meadow.width * ampFx
                    readonly property real ampY: meadow.height * ampFy
                    readonly property int kx: 1 + Math.floor(Math.random() * 3)
                    readonly property int ky: 1 + Math.floor(Math.random() * 3)
                    readonly property int kt: 4 + Math.floor(Math.random() * 6)
                    readonly property real ox: Math.random()
                    readonly property real oy: Math.random()
                    readonly property real ot: Math.random()
                    readonly property int dur: 16000 + Math.round(Math.random() * 14000)

                    property real phase: 0

                    readonly property real blink: Math.pow(0.5 + 0.5 * Math.sin(2 * Math.PI * (phase * kt + ot)), 2)

                    width: size
                    height: size
                    x: meadow.width * bx + ampX * Math.sin(2 * Math.PI * (phase * kx + ox))
                    y: meadow.height * by + ampY * Math.sin(2 * Math.PI * (phase * ky + oy))
                    opacity: 0.12 + 0.88 * blink

                    NumberAnimation on phase {
                        from: 0
                        to: 1
                        duration: fly.dur
                        loops: Animation.Infinite
                        running: fly.visible
                    }

                    Rectangle {
                        width: fly.size * 6
                        height: width
                        radius: width / 2
                        x: (fly.size - width) / 2
                        y: (fly.size - height) / 2
                        color: Qt.alpha(fly.glow, 0.1)
                    }

                    Rectangle {
                        width: fly.size * 3
                        height: width
                        radius: width / 2
                        x: (fly.size - width) / 2
                        y: (fly.size - height) / 2
                        color: Qt.alpha(fly.glow, 0.28)
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: Theme.ink
                    }
                }
            }
        }
    }
}
