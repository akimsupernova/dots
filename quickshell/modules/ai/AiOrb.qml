import QtQuick

Item {
    id: root

    property int size: 26
    property bool busy: false
    property color eyeColor: "#14142a"

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size

    readonly property int skinCount: 12
    readonly property int skinMs: 2700
    readonly property int fadeMs: 1500
    readonly property int loopMs: skinCount * skinMs
    property real t: 0

    SequentialAnimation {
        running: root.busy && root.visible
        NumberAnimation {
            target: root
            property: "t"
            from: root.fadeMs
            to: root.loopMs
            duration: root.loopMs - root.fadeMs
        }
        NumberAnimation {
            target: root
            property: "t"
            from: 0
            to: root.loopMs
            duration: root.loopMs
            loops: Animation.Infinite
        }
    }

    onTChanged: if (busy && visible) canvas.requestPaint()
    onVisibleChanged: if (visible) canvas.requestPaint()
    onBusyChanged: {
        if (!busy) t = 0
        canvas.requestPaint()
    }
    onSizeChanged: canvas.requestPaint()
    onEyeColorChanged: canvas.requestPaint()

    readonly property bool idleActive: !busy && visible

    property real gaze: -1
    property real gazeTarget: -1
    property real blink: 0

    readonly property list<real> gazeStops: [-1, -0.5, 0, 0.5, 1]

    onGazeChanged: if (idleActive) canvas.requestPaint()
    onBlinkChanged: if (idleActive) canvas.requestPaint()

    function nextGaze(): real {
        let g = gazeTarget
        while (Math.abs(g - gazeTarget) < 0.4)
            g = gazeStops[Math.floor(Math.random() * gazeStops.length)]
        return g
    }

    Behavior on gaze {
        NumberAnimation {
            duration: 420
            easing.type: Easing.InOutCubic
        }
    }

    Timer {
        id: gazeTimer
        running: root.idleActive
        repeat: true
        interval: 1400
        onTriggered: {
            root.gazeTarget = root.nextGaze()
            root.gaze = root.gazeTarget
            interval = 1500 + Math.random() * 2800
        }
    }

    SequentialAnimation {
        id: blinkAnim
        NumberAnimation { target: root; property: "blink"; to: 1; duration: 70; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "blink"; to: 0; duration: 100; easing.type: Easing.InQuad }
    }

    Timer {
        id: blinkTimer
        running: root.idleActive
        repeat: true
        interval: 2600
        onTriggered: {
            blinkAnim.loops = Math.random() < 0.2 ? 2 : 1
            blinkAnim.restart()
            interval = 2200 + Math.random() * 3400
        }
    }

    onIdleActiveChanged: if (!idleActive) {
        blinkAnim.stop()
        blink = 0
    }

    readonly property var auras: [
        "#5025ff", "#ffffff", "#ef4444", "#f472b6", "#22c55e", "#f97316",
        "#cbd5e1", "#d9f04a", "#3b82f6", "#a855f7", "#facc15", "#ef4444"
    ]

    function rgba(hex, a) {
        const n = parseInt(hex.slice(1), 16)
        return "rgba(" + ((n >> 16) & 255) + "," + ((n >> 8) & 255) + "," + (n & 255) + "," + a + ")"
    }

    function pill(ctx, w, h) {
        const r = w / 2
        ctx.beginPath()
        ctx.arc(0, -h / 2 + r, r, Math.PI, 0)
        ctx.lineTo(r, h / 2 - r)
        ctx.arc(0, h / 2 - r, r, 0, Math.PI)
        ctx.closePath()
    }

    function paintSkin(ctx, k, R, t) {
        const TAU = Math.PI * 2
        switch (k) {
        case 0: {
            ctx.fillStyle = "#5025ff"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            const g = ctx.createRadialGradient(-0.15 * R, -0.25 * R, 0.5 * R, -0.15 * R, -0.25 * R, 1.5 * R)
            g.addColorStop(0.00, "rgba(190,175,255,0)")
            g.addColorStop(0.35, "rgba(190,175,255,0.05)")
            g.addColorStop(0.75, "rgba(195,182,255,0.55)")
            g.addColorStop(1.00, "rgba(210,198,255,1)")
            ctx.fillStyle = g
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.strokeStyle = "rgba(255,255,255,0.3)"
            ctx.lineWidth = R * 0.05
            ctx.beginPath()
            ctx.arc(0, 0, R, 0, TAU)
            ctx.stroke()
            break
        }
        case 1:
            ctx.fillStyle = "#ffffff"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            break
        case 2: {
            ctx.fillStyle = "#ffffff"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.fillStyle = "#e11d48"
            const rot = TAU * t / 3600
            for (let i = 0; i < 6; i++) {
                const s = rot + i * TAU / 6
                ctx.beginPath()
                ctx.moveTo(0, 0)
                ctx.arc(0, 0, R * 1.6, s, s + TAU / 12)
                ctx.closePath()
                ctx.fill()
            }
            break
        }
        case 3:
            ctx.fillStyle = "#f6a5c0"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.strokeStyle = "#ffffff"
            ctx.lineWidth = R * 0.07
            ctx.lineCap = "round"
            for (let i = 0; i < 16; i++) {
                const s = i * TAU / 16
                ctx.beginPath()
                ctx.arc(0, 0, R * 0.76, s, s + TAU / 34)
                ctx.stroke()
            }
            break
        case 4:
            ctx.fillStyle = "#22c55e"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.save()
            ctx.rotate(-0.5)
            ctx.fillStyle = "rgba(255,255,255,0.55)"
            ctx.beginPath()
            ctx.ellipse(-R * 0.62, -R * 0.2, R * 0.3, R * 0.16)
            ctx.fill()
            ctx.restore()
            break
        case 5:
            ctx.fillStyle = "#f97316"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.fillStyle = "#fff1dc"
            ctx.fillRect(-R, -R * 0.1, 2 * R, R * 0.26)
            break
        case 6: {
            ctx.fillStyle = "#9aa0aa"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            const c = R * 0.34
            ctx.fillStyle = "rgba(235,238,245,0.55)"
            for (let ix = -4; ix < 4; ix++)
                for (let iy = -4; iy < 4; iy++)
                    if (((ix + iy) & 1) === 0) ctx.fillRect(ix * c, iy * c, c, c)
            ctx.strokeStyle = "#3f4450"
            ctx.lineWidth = R * 0.05
            ctx.beginPath()
            for (let i = -4; i <= 4; i++) {
                ctx.moveTo(i * c, -R); ctx.lineTo(i * c, R)
                ctx.moveTo(-R, i * c); ctx.lineTo(R, i * c)
            }
            ctx.stroke()
            break
        }
        case 7:
            ctx.fillStyle = "#c8e03a"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.strokeStyle = "#ffffff"
            ctx.lineWidth = R * 0.09
            ctx.beginPath()
            ctx.arc(-R * 1.15, 0, R * 0.95, -0.8, 0.8)
            ctx.stroke()
            ctx.beginPath()
            ctx.arc(R * 1.15, 0, R * 0.95, Math.PI - 0.8, Math.PI + 0.8)
            ctx.stroke()
            break
        case 8: {
            ctx.fillStyle = "#ffffff"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.fillStyle = "rgba(59,110,240,0.65)"
            const p = R * 0.44
            for (let i = -3; i <= 3; i++) {
                ctx.fillRect(i * p - p / 4, -R, p / 2, 2 * R)
                ctx.fillRect(-R, i * p - p / 4, 2 * R, p / 2)
            }
            break
        }
        case 9: {
            ctx.fillStyle = "#7c3aed"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.fillStyle = "#fbbf24"
            const p = R * 0.46
            for (let iy = -3; iy <= 3; iy++)
                for (let ix = -3; ix <= 3; ix++) {
                    ctx.beginPath()
                    ctx.arc(ix * p + ((iy & 1) ? p / 2 : 0), iy * p * 0.9, R * 0.09, 0, TAU)
                    ctx.fill()
                }
            break
        }
        case 10: {
            ctx.fillStyle = "#facc15"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.save()
            ctx.rotate(-Math.PI / 4)
            ctx.fillStyle = "#18181b"
            const p = R * 0.56
            const shift = p * ((t % 1800) / 1800)
            for (let i = -6; i <= 6; i++) ctx.fillRect(i * p + shift - p / 4, -2 * R, p / 2, 4 * R)
            ctx.restore()
            break
        }
        default:
            ctx.fillStyle = "#ef4444"
            ctx.fillRect(-R, -R, 2 * R, 2 * R)
            ctx.strokeStyle = "#16a34a"
            ctx.lineWidth = R * 0.24
            ctx.beginPath()
            ctx.arc(0, 0, R * 0.9, 0, TAU)
            ctx.stroke()
            ctx.strokeStyle = "#f1f5f9"
            ctx.lineWidth = R * 0.05
            ctx.beginPath()
            ctx.arc(0, 0, R * 0.74, 0, TAU)
            ctx.stroke()
            ctx.fillStyle = "#1f1315"
            const seeds = [[-0.3, -0.25], [0.25, -0.3], [-0.12, 0.22], [0.36, 0.16], [-0.46, 0.1]]
            for (const s of seeds) {
                ctx.beginPath()
                ctx.ellipse(s[0] * R - R * 0.04, s[1] * R - R * 0.07, R * 0.08, R * 0.14)
                ctx.fill()
            }
            break
        }
    }

    function draw(ctx, S, t) {
        const TAU = Math.PI * 2
        ctx.clearRect(0, 0, S, S)
        const busy = t >= 0
        const R = S * 0.36
        const cx = S / 2

        let sx = 1, sy = 1, tilt = 0, lift = 0
        if (busy) {
            const w = Math.sin(TAU * t / 1200)
            sx = 1 + 0.09 * w
            sy = 1 - 0.09 * w
            tilt = 0.10 * Math.sin(TAU * t / 2700)
            lift = -0.05 * R * Math.abs(Math.sin(TAU * t / 1200))
        }

        ctx.save()
        ctx.translate(cx, S / 2 + lift)
        ctx.rotate(tilt)
        ctx.scale(sx, sy)

        let k = 0, f = 1
        if (busy) {
            k = Math.floor(t / root.skinMs) % root.skinCount
            const x = Math.min(1, (t % root.skinMs) / root.fadeMs)
            f = x * x * (3 - 2 * x)
        }
        const prev = (k + root.skinCount - 1) % root.skinCount

        const pulse = busy ? 0.75 + 0.25 * Math.sin(TAU * t / 600) : 0.9
        const glow = (idx, a) => {
            const g = ctx.createRadialGradient(0, 0, R * 0.85, 0, 0, S / 2)
            g.addColorStop(0, root.rgba(root.auras[idx], 0.6 * a * pulse))
            g.addColorStop(0.45, root.rgba(root.auras[idx], 0.22 * a * pulse))
            g.addColorStop(1, root.rgba(root.auras[idx], 0))
            ctx.fillStyle = g
            ctx.beginPath()
            ctx.arc(0, 0, S / 2, 0, TAU)
            ctx.fill()
        }
        if (busy && f < 1) glow(prev, 1 - f)
        glow(k, f)

        ctx.save()
        ctx.beginPath()
        ctx.arc(0, 0, R, 0, TAU)
        ctx.clip()
        if (busy && f < 1) {
            paintSkin(ctx, prev, R, t)
            ctx.globalAlpha = f
        }
        paintSkin(ctx, k, R, t)
        ctx.restore()

        let ex = 0.355 * R * root.gaze, ey = -0.12 * R, lean = 0.3 * (ex / R), open = 1 - 0.88 * root.blink
        if (busy) {
            ex = R * (0.08 + 0.30 * Math.sin(TAU * t / 5400))
            ey = -R * (0.16 + 0.05 * Math.sin(TAU * t / 2700))
            lean = 0.5 * (ex / R)
            open = 1
            const b = t % 2700
            if (b < 140) open = 1 - 0.88 * Math.sin(Math.PI * b / 140)
        }
        const ew = R * 0.23, eh = Math.max(ew, R * 0.55 * open), gap = R * 0.29

        let purple = 1
        if (busy) purple = (k === 0 ? f : 0) + (prev === 0 ? 1 - f : 0)
        const ec = root.eyeColor
        ctx.fillStyle = Qt.rgba(
            ec.r + (1 - ec.r) * purple,
            ec.g + (1 - ec.g) * purple,
            ec.b + (1 - ec.b) * purple,
            1)
        for (const side of [-1, 1]) {
            ctx.save()
            ctx.translate(ex + side * gap, ey)
            ctx.rotate(lean)
            root.pill(ctx, ew, eh)
            ctx.fill()
            ctx.restore()
        }
        ctx.restore()
    }

    Canvas {
        id: canvas
        readonly property int px: Math.round(root.size * 3)
        width: px
        height: px
        scale: root.size / px
        transformOrigin: Item.TopLeft
        smooth: true
        renderTarget: Canvas.Image
        onPaint: root.draw(getContext("2d"), px, root.busy ? root.t : -1)
    }
}
