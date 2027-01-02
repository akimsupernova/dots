import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.common
import qs.services

Scope {
    id: host

    readonly property bool asking: SystemTools.pending !== null
    readonly property bool want: asking || (Prefs.aiStatus && Ai.busy)
    property bool show: false
    property bool remapping: false
    property int secs: 0
    property int frame: 0

    readonly property string kind: {
        if (asking) return "ask"
        if (!Ai.busy) return "idle"
        const s = Ai.streamStatus
        if (s.indexOf("Searching") === 0) return "search"
        if (s.indexOf("Reading") === 0) return "read"
        if (s.indexOf("Creating the picture") === 0) return "image"
        if (Ai.streamText !== "") return "respond"
        return "think"
    }

    property string shownKind: "think"
    onKindChanged: if (kind !== "idle") shownKind = kind

    readonly property var labels: ({
        think: "Thinking", search: "Searching the web", read: "Reading page",
        image: "Creating image", respond: "Responding", ask: "Permission needed"
    })
    readonly property var tones: ({
        think: "#ffb070", search: "#6cc4ff", read: "#6cc4ff",
        image: "#ff6c8a", respond: "#5de6ff", ask: "#ff8a7e"
    })

    readonly property string modelName: (Ai.active && Ai.providers[Ai.active]) ? Ai.modelOf(Ai.active) : ""
    readonly property string detail: {
        const s = Ai.streamStatus
        if (shownKind === "ask") {
            const p = SystemTools.pending
            return p ? p.tool + (p.args === "{}" ? "" : " " + p.args) : ""
        }
        if (shownKind === "search" && s.indexOf("Searching: ") === 0) return s.slice(11).replace(/…$/, "")
        if (shownKind === "read" && s.indexOf("Reading: ") === 0) return s.slice(9).replace(/…$/, "")
        if (shownKind === "image") {
            const m = s.match(/with (.+?)…/)
            if (m) return m[1]
        }
        return modelName
    }
    readonly property string counter: {
        if (shownKind === "ask") return ""
        if (shownKind === "respond") {
            const t = Ai.streamText.trim()
            const n = t === "" ? 0 : t.split(/\s+/).length
            return n + (n === 1 ? " word" : " words")
        }
        return secs + "s"
    }

    onWantChanged: {
        if (want) { secs = 0; showDelay.restart() }
        else { showDelay.stop(); show = false }
    }

    Timer { id: showDelay; interval: 250; onTriggered: host.show = host.want }
    Timer { interval: 1000; repeat: true; running: host.show; onTriggered: host.secs++ }
    Timer { interval: 130; repeat: true; running: host.show; onTriggered: host.frame = (host.frame + 1) % 720 }

    Connections {
        target: UiState

        function onWikiOpenChanged() {
            if (UiState.wikiOpen && win.visible) raiseDelay.restart()
        }
    }

    Timer {
        id: raiseDelay
        interval: 120
        onTriggered: {
            host.remapping = true
            remapDelay.restart()
        }
    }

    Timer {
        id: remapDelay
        interval: 32
        onTriggered: host.remapping = false
    }

    PanelWindow {
        id: win

        screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)
                ?? (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)

        visible: !host.remapping && (host.show || pill.reveal > 0.001)
        anchors { top: true }

        readonly property bool barHidden: Fullscreen.active || UiState.wikiOpen
        readonly property int edgeTop: Theme.gap + Theme.barHeight - 1
        readonly property real floatGap: Math.max(Theme.gap, Math.round(8 * Theme.u))
        property real floating: win.barHidden ? 1 : 0
        readonly property real dockY: win.edgeTop + (win.floatGap - win.edgeTop) * win.floating

        Behavior on floating {
            enabled: win.visible
            NumberAnimation {
                duration: 420
                easing.type: Easing.BezierSpline
                easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1]
            }
        }

        implicitWidth: Math.round(560 * Theme.u)
        implicitHeight: win.edgeTop + Math.round(110 * Theme.u)
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        mask: Region { item: hit }

        Item {
            id: hit
            x: pill.x
            y: win.dockY
            width: host.asking ? pill.width : 0
            height: host.asking ? pill.height : 0
        }

        WlrLayershell.namespace: "Glassveil Shell AI Status"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Item {
            y: win.dockY - pill.y
            width: parent.width
            height: parent.height - y
            clip: true

            Item {
                id: pill

                readonly property real u: Theme.u
                readonly property real flare: Math.round(12 * u)
                readonly property real corner: Math.round(18 * u)
                readonly property real padX: Math.round(20 * u)
                readonly property real padTop: Math.round(9 * u)
                readonly property real padBottom: Math.round(12 * u)
                property real bodyW: Math.max(content.implicitWidth + 2 * padX, Math.round(150 * u))
                readonly property real fullW: bodyW + 2 * flare
                readonly property real fullH: content.implicitHeight + padTop + padBottom
                property real reveal: host.show ? 1 : 0
                property bool shrinking: false
                readonly property real grow: pill.shrinking ? 1 : pill.reveal

                scale: pill.shrinking ? Math.max(0, pill.reveal) : 1
                opacity: pill.shrinking ? Math.max(0, Math.min(1, pill.reveal * 1.4)) : 1
                transformOrigin: Item.Center

                Connections {
                    target: host

                    function onShowChanged() {
                        if (!host.show) pill.shrinking = win.floating > 0.5
                        else if (pill.reveal <= 0.001) pill.shrinking = false
                    }
                }

                width: fullW
                height: fullH
                x: Math.round((win.width - width) / 2)
                y: win.floatGap * win.floating

                Behavior on reveal {
                    NumberAnimation {
                        duration: host.show ? 560 : 360
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: host.show ? [0.34, 1.18, 0.64, 1, 1, 1]
                                                      : [0.4, 0, 0.2, 1, 1, 1]
                    }
                }
                Behavior on bodyW {
                    NumberAnimation {
                        duration: 360
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: [0.32, 0.72, 0, 1, 1, 1]
                    }
                }

                Shape {
                    id: body

                    readonly property real prog: Math.max(0, pill.grow)
                    readonly property real w: pill.fullW * (0.5 + 0.5 * Math.min(1, body.prog * 1.7))
                    readonly property real h: pill.fullH * body.prog
                    readonly property real k: Math.min(1, body.h / (pill.flare + 2 * pill.corner))
                    readonly property real fl: pill.flare * body.k
                    readonly property real cr: pill.corner * body.k
                    readonly property real bw: body.w - 2 * body.fl
                    readonly property real s: body.fl * (1 - win.floating) - body.cr * win.floating
                    readonly property real bendR: Math.abs(body.s)
                    readonly property int bend: body.s >= 0 ? PathArc.Clockwise : PathArc.Counterclockwise

                    x: (pill.width - body.w) / 2
                    y: 0
                    width: body.w
                    height: body.h
                    visible: body.h > 0.5
                    layer.enabled: true
                    layer.samples: 4
                    preferredRendererType: Shape.CurveRenderer
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: "black"
                        shadowOpacity: 0.35
                        shadowBlur: 0.8
                        shadowVerticalOffset: Math.round(4 * pill.u)
                    }

                    ShapePath {
                        fillColor: Theme.tint
                        strokeWidth: -1

                        startX: body.fl - body.s; startY: 0
                        PathArc {
                            x: body.fl; y: body.bendR
                            radiusX: body.bendR; radiusY: body.bendR
                            direction: body.bend
                        }
                        PathLine { x: body.fl; y: body.h - body.cr }
                        PathArc {
                            x: body.fl + body.cr; y: body.h
                            radiusX: body.cr; radiusY: body.cr
                            direction: PathArc.Counterclockwise
                        }
                        PathLine { x: body.fl + body.bw - body.cr; y: body.h }
                        PathArc {
                            x: body.fl + body.bw; y: body.h - body.cr
                            radiusX: body.cr; radiusY: body.cr
                            direction: PathArc.Counterclockwise
                        }
                        PathLine { x: body.fl + body.bw; y: body.bendR }
                        PathArc {
                            x: body.fl + body.bw + body.s; y: 0
                            radiusX: body.bendR; radiusY: body.bendR
                            direction: body.bend
                        }
                        PathLine { x: body.fl - body.s; y: 0 }
                    }
                }

                Item {
                    id: clipBox
                    width: pill.width
                    height: body.h
                    clip: true

                    ColumnLayout {
                        id: content
                        x: Math.round((pill.width - width) / 2)
                        y: pill.padTop - (1 - Math.min(1, pill.grow)) * Math.round(8 * pill.u)
                        opacity: Math.max(0, Math.min(1, (pill.grow - 0.55) / 0.4))
                        spacing: Math.round(3 * pill.u)

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: Math.round(8 * pill.u)
                            visible: detailText.text !== "" || host.counter !== ""

                            Text {
                                id: detailText
                                Layout.preferredWidth: Math.min(implicitWidth, Math.round(240 * pill.u))
                                visible: text !== ""
                                text: host.detail
                                elide: Text.ElideRight
                                color: "#99ffffff"
                                font.family: Theme.font
                                font.pixelSize: Math.round(11 * pill.u)
                            }
                            Text {
                                text: host.counter
                                color: "#d9ffffff"
                                font.family: Theme.font
                                font.pixelSize: Math.round(11 * pill.u)
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: Math.round(8 * pill.u)

                            Item {
                                id: glyph

                                readonly property real cell: Math.round(5 * pill.u)
                                readonly property real gap: Math.round(1.5 * pill.u)
                                readonly property color tone: host.tones[host.shownKind] ?? "#ffffff"

                                Layout.preferredWidth: cell * 3 + gap * 2
                                Layout.preferredHeight: cell * 3 + gap * 2

                                function lit(kind, f, i) {
                                    const r = Math.floor(i / 3), c = i % 3
                                    switch (kind) {
                                    case "think": {
                                        const ring = [0, 1, 2, 5, 8, 7, 6, 3]
                                        const p = ring.indexOf(i)
                                        if (p < 0) return 0
                                        const d = (f - p + 80) % 8
                                        return d === 0 ? 1 : d === 1 ? 0.55 : d === 2 ? 0.25 : 0
                                    }
                                    case "search":
                                        return c === f % 3 ? 1 : (c === (f + 2) % 3 ? 0.35 : 0)
                                    case "read":
                                        return r === f % 3 ? 1 : (r === (f + 2) % 3 ? 0.35 : 0)
                                    case "respond": {
                                        const set = (f % 2 === 0) ? [1, 3, 4, 5, 7] : [0, 2, 4, 6, 8]
                                        return set.indexOf(i) >= 0 ? 1 : 0.12
                                    }
                                    case "ask":
                                    case "image":
                                        return ((i + f) % 2 === 0) ? 1 : 0.15
                                    }
                                    return 0
                                }

                                Item {
                                    anchors.fill: parent
                                    layer.enabled: true
                                    layer.effect: MultiEffect {
                                        shadowEnabled: true
                                        shadowColor: glyph.tone
                                        shadowOpacity: 0.9
                                        shadowBlur: 1.0
                                        shadowHorizontalOffset: 0
                                        shadowVerticalOffset: 0
                                    }

                                    Repeater {
                                        model: 9

                                        Rectangle {
                                            required property int index
                                            x: (index % 3) * (glyph.cell + glyph.gap)
                                            y: Math.floor(index / 3) * (glyph.cell + glyph.gap)
                                            width: glyph.cell
                                            height: glyph.cell
                                            radius: Math.max(1, Math.round(glyph.cell * 0.2))
                                            color: glyph.tone
                                            opacity: glyph.lit(host.shownKind, host.frame, index)

                                            Behavior on opacity { NumberAnimation { duration: 120 } }
                                            Behavior on color { ColorAnimation { duration: 250 } }
                                        }
                                    }
                                }
                            }

                            Text {
                                text: host.labels[host.shownKind] ?? "Working"
                                color: "#ffffff"
                                font.family: Theme.font
                                font.pixelSize: Math.round(13 * pill.u)
                                font.weight: Font.DemiBold
                            }
                        }

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: Math.round(5 * pill.u)
                            spacing: Math.round(8 * pill.u)
                            visible: host.asking

                            Repeater {
                                model: [{ label: "Deny", approve: false }, { label: "Allow", approve: true }]

                                Rectangle {
                                    id: choice

                                    required property var modelData

                                    Layout.preferredWidth: Math.round(76 * pill.u)
                                    Layout.preferredHeight: Math.round(26 * pill.u)
                                    radius: height / 2
                                    color: choice.modelData.approve ? Theme.accent1 : "#ffffff"
                                    opacity: area.containsMouse ? 1 : 0.85

                                    Text {
                                        anchors.centerIn: parent
                                        text: choice.modelData.label
                                        color: "#15171c"
                                        font.family: Theme.font
                                        font.pixelSize: Math.round(12 * pill.u)
                                        font.weight: Font.DemiBold
                                    }

                                    MouseArea {
                                        id: area
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: SystemTools.answer(choice.modelData.approve)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
