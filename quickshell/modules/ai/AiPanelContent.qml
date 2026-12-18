pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Effects
import qs.common
import qs.services

Item {
    id: root

    property real u: Theme.u
    readonly property real pillH: Math.round(46 * u)
    readonly property real gap: Math.round(10 * u)
    property alias text: field.text

    property bool menuOpen: false
    property bool subOpen: false

    signal closeRequested()

    property bool voiceKey: false
    property bool voiceKeyStarted: false

    Component.onCompleted: {
        if (Ai.draft !== "") { field.text = Ai.draft; Ai.draft = "" }
        Voice.refresh()
    }
    Component.onDestruction: Voice.cancel()
    onVisibleChanged: if (!visible) Voice.cancel()

    function closeMenu() { menuOpen = false; subOpen = false; field.forceActiveFocus() }
    function prefill(t) {
        field.text = t
        field.cursorPosition = t.length
        closeMenu()
    }

    function focusInput() { field.forceActiveFocus() }

    function submit() {
        if (Voice.state !== "idle") return
        const t = field.text
        if (Ai.busy && t.trim()[0] !== "/") return
        field.text = ""
        Ai.submit(t)
    }

    function cancelOrClose() {
        if (Voice.state !== "idle") Voice.cancel()
        else if (root.menuOpen) root.closeMenu()
        else if (Ai.busy) Ai.stop()
        else root.closeRequested()
    }

    readonly property var cmds: [
        "/apikey <provider> <key>", "/provider <name>", "/model <name>",
        "/endpoint <provider> <url>", "/web on|off", "/think on|off", "/maxtokens <n>", "/ctx <n>", "/attach <path>", "/attach clipboard", "/image <text>", "/voice setup", "/voice lang <code>", "/new", "/history", "/load <n>", "/help"
    ]
    readonly property string hint: {
        const t = field.text
        if (t.length === 0 || t[0] !== "/") return ""
        const m = t.match(/^\/(apikey|key|provider|use|endpoint)\s+(\S*)$/i)
        if (m) {
            const q = m[2].toLowerCase()
            return Ai.providerIds.filter(id => id.startsWith(q)).join("   ·   ")
        }
        if (t.indexOf(" ") >= 0) return ""
        return root.cmds.filter(c => c.startsWith(t.toLowerCase())).join("   ·   ")
    }
    readonly property bool secret: /^\/(apikey|key)\s+\S+\s+\S/i.test(field.text) || /^\/web\s+key\s+\S/i.test(field.text)

    property real appear: 0
    NumberAnimation on appear { from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
    opacity: appear
    transform: Translate { y: (1 - root.appear) * 14 * root.u }

    GlassPanel {
        id: chat
        visible: Ai.messages.length > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: hintChip.visible ? hintChip.top : (attachRow.visible ? attachRow.top : pill.top)
        anchors.bottomMargin: root.gap
        height: Math.min(Math.round(Prefs.aiChatHeight * root.u), list.contentHeight + padding * 2)
        padding: Math.round(14 * root.u)
        feather: Math.round(14 * root.u)
        coreRadius: Math.round(22 * root.u)

        AiEffect {
            anchors.fill: parent
            u: root.u
            cornerRadius: list.maskRadius
        }

        Item {
            id: clipBox
            anchors.fill: parent
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: roundMask
            }

            ListView {
                id: list

                readonly property real maskRadius: Math.round(14 * root.u)
                readonly property real fadeLen: Math.round(26 * root.u)

                anchors.fill: parent
                clip: false
                spacing: 0
                model: Ai.messages
                boundsBehavior: Flickable.StopAtBounds

                readonly property real topScrolled: contentY - originY + topMargin
                readonly property real bottomScrolled: (contentHeight + originY + bottomMargin) - (contentY + height)
                readonly property real topFade: Math.max(0, Math.min(1, topScrolled / (fadeLen * 0.5)))
                readonly property real bottomFade: Math.max(0, Math.min(1, bottomScrolled / (fadeLen * 0.5)))

                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: maskItem
                }

                property bool stick: true
                onContentHeightChanged: if (stick) Qt.callLater(positionViewAtEnd)
                onMovementStarted: stick = false
                onMovementEnded: stick = atYEnd
                Component.onCompleted: Qt.callLater(positionViewAtEnd)

                delegate: AiMessage {
                    required property var modelData
                    required property int index
                    width: list.width
                    msg: modelData
                    isLast: index === Ai.messages.length - 1
                }

                Connections {
                    target: Ai
                    function onMessagesChanged() { list.stick = true; Qt.callLater(list.positionViewAtEnd) }
                }
            }
        }

        Item {
            id: roundMask
            visible: false
            width: clipBox.width
            height: clipBox.height
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4

            Rectangle {
                anchors.fill: parent
                radius: list.maskRadius
                antialiasing: true
                color: "black"
            }
        }

        Rectangle {
            id: maskItem
            visible: false
            layer.enabled: true
            layer.smooth: true
            layer.samples: 4
            antialiasing: true
            width: list.width
            height: list.height

            readonly property real fp: Math.min(0.5, list.fadeLen / Math.max(1, height))

            gradient: Gradient {
                GradientStop { position: 0.0;                color: Qt.rgba(1, 1, 1, 1 - list.topFade) }
                GradientStop { position: maskItem.fp;        color: "white" }
                GradientStop { position: 1.0 - maskItem.fp;  color: "white" }
                GradientStop { position: 1.0;                color: Qt.rgba(1, 1, 1, 1 - list.bottomFade) }
            }
        }

        Rectangle {
            id: toBottom
            readonly property bool show: !list.stick && list.contentHeight > list.height + Math.round(24 * root.u)
            visible: opacity > 0.01
            opacity: show ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 140 } }
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(6 * root.u)
            width: Math.round(30 * root.u)
            height: width
            radius: width / 2
            color: Qt.alpha(Theme.tint, 0.92)
            border.width: 1
            border.color: Theme.inkA(0.3)
            scale: toBottomArea.containsMouse ? 1.08 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }

            Icon {
                anchors.centerIn: parent
                name: "chevron-down"
                size: Math.round(14 * root.u)
                color: Theme.ink
            }
            MouseArea {
                id: toBottomArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: { list.stick = true; list.positionViewAtEnd() }
            }
        }
    }

    Flow {
        id: attachRow
        visible: Ai.attachments.length > 0 || Ai.attaching
        anchors.left: parent.left
        anchors.leftMargin: root.pillH / 2
        anchors.right: parent.right
        anchors.rightMargin: root.pillH / 2
        anchors.bottom: pill.top
        anchors.bottomMargin: Math.round(8 * root.u)
        spacing: Math.round(6 * root.u)

        Repeater {
            model: Ai.attachments

            Rectangle {
                id: chipItem
                required property var modelData
                required property int index

                height: Math.round(26 * root.u)
                width: Math.min(attachRow.width, chipRow.implicitWidth + Math.round(18 * root.u))
                radius: height / 2
                color: Qt.alpha(Theme.tint, 0.8)
                border.width: 1
                border.color: Theme.inkA(0.2)

                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: Math.round(6 * root.u)

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        name: chipItem.modelData.kind === "image" ? "image" : "book"
                        size: Math.round(12 * root.u)
                        color: Theme.ink
                        opacity: 0.8
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(implicitWidth, Math.round(150 * root.u))
                        elide: Text.ElideMiddle
                        text: chipItem.modelData.name
                        color: Theme.ink
                        opacity: 0.85
                        font.family: Theme.font
                        font.pixelSize: Math.round(9.5 * root.u)
                    }
                    Item {
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.round(14 * root.u)
                        height: width

                        Icon {
                            anchors.centerIn: parent
                            name: "x"
                            size: Math.round(10 * root.u)
                            color: Theme.ink
                            opacity: removeArea.containsMouse ? 1 : 0.6
                        }
                        MouseArea {
                            id: removeArea
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ai.removeAttachment(chipItem.index)
                        }
                    }
                }
            }
        }

        Rectangle {
            visible: Ai.attaching
            height: Math.round(26 * root.u)
            width: readingText.implicitWidth + Math.round(24 * root.u)
            radius: height / 2
            color: Qt.alpha(Theme.tint, 0.8)
            border.width: 1
            border.color: Theme.inkA(0.2)

            Text {
                id: readingText
                anchors.centerIn: parent
                text: "Reading file…"
                color: Theme.ink
                opacity: 0.7
                font.family: Theme.font
                font.pixelSize: Math.round(9.5 * root.u)
            }
        }
    }

    Rectangle {
        id: hintChip
        visible: root.hint !== ""
        anchors.left: parent.left
        anchors.leftMargin: root.pillH / 2
        anchors.bottom: attachRow.visible ? attachRow.top : pill.top
        anchors.bottomMargin: Math.round(8 * root.u)
        width: Math.min(parent.width - root.pillH, hintText.implicitWidth + Math.round(24 * root.u))
        height: Math.round(26 * root.u)
        radius: height / 2
        color: Qt.alpha(Theme.tint, 0.8)
        border.width: 1
        border.color: Theme.inkA(0.2)

        Text {
            id: hintText
            anchors.centerIn: parent
            width: parent.width - Math.round(20 * root.u)
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignHCenter
            text: root.hint
            color: Theme.ink
            opacity: 0.75
            font.family: Theme.font
            font.pixelSize: Math.round(9.5 * root.u)
        }
    }

    function applyVoice() {
        field.text = Voice.compose(Voice.partial)
        field.cursorPosition = field.text.length
    }

    Connections {
        target: Voice
        function onPartialChanged() { if (Voice.held) root.applyVoice() }
        function onHeldChanged() { if (Voice.held) root.applyVoice() }
        function onStateChanged() {
            if (Voice.state === "idle") field.text = Voice.lastSent ? "" : Voice.prefix
        }
        function onTapped() { root.submit() }
    }

    Rectangle {
        id: pill
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: Math.max(root.pillH, inputFlick.height + Math.round(18 * root.u))
        radius: Math.min(height / 2, root.pillH / 2)
        Behavior on height { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        color: Qt.alpha(Theme.tint, Math.min(0.9, Theme.panelAlpha * 0.78))
        border.width: 1
        border.color: Theme.inkA(0.30)

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: mouse => { mouse.accepted = true; field.forceActiveFocus() }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: pill.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.20) }
                GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.06) }
            }
        }

        Rectangle {
            id: plusBtn
            anchors.left: parent.left
            anchors.leftMargin: Math.round(5 * root.u)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(5 * root.u)
            width: root.pillH - Math.round(10 * root.u)
            height: width
            radius: width / 2
            color: Theme.inkA(plusArea.containsMouse ? 0.24 : 0.14)
            border.width: 1
            border.color: Theme.inkA(0.18)
            scale: plusArea.pressed ? 0.92 : 1
            Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
            Behavior on color { ColorAnimation { duration: 120 } }

            Icon {
                anchors.centerIn: parent
                name: "plus"
                size: Math.round(15 * root.u)
                color: Theme.ink
                opacity: 0.85
                rotation: root.menuOpen ? 45 : 0
                Behavior on rotation { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            }
            MouseArea {
                id: plusArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.menuOpen = !root.menuOpen
            }
        }

        Rectangle {
            id: sendBtn
            anchors.right: parent.right
            anchors.rightMargin: Math.round(5 * root.u)
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(5 * root.u)
            width: Math.round(66 * root.u)
            height: plusBtn.height
            radius: height / 2
            border.width: 1
            border.color: Voice.held ? Theme.accent1 : Qt.rgba(1, 1, 1, 0.14)
            Behavior on border.color { ColorAnimation { duration: 150 } }
            gradient: Gradient {
                GradientStop { position: 0.0; color: "#3a3a3e" }
                GradientStop { position: 1.0; color: "#0c0c0e" }
            }
            scale: sendArea.pressed ? 0.94 : (sendArea.containsMouse ? 1.04 : 1)
            Behavior on scale { NumberAnimation { duration: 170; easing.type: Easing.OutBack } }

            Row {
                id: spectrum
                readonly property real maxH: Math.round(16 * root.u)
                anchors.centerIn: parent
                height: maxH
                spacing: Math.max(2, Math.round(2.5 * root.u))
                visible: Voice.held
                opacity: Voice.state === "finishing" ? 0.55 : 1
                Behavior on opacity { NumberAnimation { duration: 150 } }

                Repeater {
                    model: [
                        { lo: 0.25, hi: 0.70, d: 520 },
                        { lo: 0.30, hi: 1.00, d: 430 },
                        { lo: 0.20, hi: 0.85, d: 610 },
                        { lo: 0.35, hi: 0.95, d: 480 },
                        { lo: 0.25, hi: 0.60, d: 560 }
                    ]

                    Rectangle {
                        id: bar
                        required property var modelData
                        property real level: 0.3
                        width: Math.max(2, Math.round(2.4 * root.u))
                        height: Math.max(2, spectrum.maxH * level)
                        y: (spectrum.height - height) / 2
                        radius: width / 2
                        color: "white"

                        SequentialAnimation {
                            running: spectrum.visible
                            loops: Animation.Infinite
                            NumberAnimation { target: bar; property: "level"; to: bar.modelData.hi; duration: bar.modelData.d; easing.type: Easing.InOutSine }
                            NumberAnimation { target: bar; property: "level"; to: bar.modelData.lo; duration: bar.modelData.d; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }

            AiOrb {
                id: orb
                anchors.centerIn: parent
                size: Math.round(sendBtn.height * 0.95)
                busy: Ai.busy
                visible: !Voice.held
            }
            MouseArea {
                id: sendArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                property bool talking: false
                property bool wasVoice: false

                onPressed: {
                    talking = false
                    wasVoice = false
                    if (!Ai.busy && Voice.state === "idle") {
                        talking = Voice.begin(field.text)
                        wasVoice = talking
                    }
                }
                onReleased: {
                    if (talking) { talking = false; Voice.end() }
                }
                onCanceled: {
                    if (talking) { talking = false; Voice.cancel() }
                }
                onClicked: {
                    if (Ai.busy) Ai.stop()
                    else if (!wasVoice) root.submit()
                }
            }
        }

        Text {
            id: chip
            anchors.right: sendBtn.left
            anchors.rightMargin: Math.round(12 * root.u)
            anchors.verticalCenter: sendBtn.verticalCenter
            text: Ai.label
            color: Theme.ink
            opacity: chipArea.containsMouse ? 0.9 : 0.5
            font.family: Theme.font
            font.pixelSize: Math.round(9.5 * root.u)
            Behavior on opacity { NumberAnimation { duration: 120 } }

            MouseArea {
                id: chipArea
                anchors.fill: parent
                anchors.margins: -6
                hoverEnabled: true
                cursorShape: Ai.configured.length > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Ai.cycle()
            }
        }

        Flickable {
            id: inputFlick

            readonly property real maxH: Math.round(150 * root.u)

            anchors.left: plusBtn.right
            anchors.leftMargin: Math.round(14 * root.u)
            anchors.right: chip.left
            anchors.rightMargin: Math.round(10 * root.u)
            anchors.verticalCenter: parent.verticalCenter
            height: Math.min(Math.max(field.contentHeight, Math.round(16 * root.u)) + 2, maxH)
            contentWidth: width
            contentHeight: field.height
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            function ensureVisible() {
                const r = field.cursorRectangle
                if (r.y < contentY) contentY = r.y
                else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height
            }

            TextEdit {
                id: field
                width: inputFlick.width
                height: Math.max(contentHeight, inputFlick.height)
                wrapMode: TextEdit.Wrap
                readOnly: Voice.held
                color: root.secret ? "transparent" : Theme.ink
                selectionColor: Theme.accent1
                selectedTextColor: "#101216"
                selectByMouse: true
                persistentSelection: false
                font.family: root.secret ? "monospace" : Theme.font
                font.pixelSize: Math.round(12 * root.u)
                cursorDelegate: Rectangle {
                    width: Math.max(1, Math.round(1.2 * root.u))
                    color: Theme.ink
                    visible: field.activeFocus && !field.readOnly
                }

                onCursorRectangleChanged: inputFlick.ensureVisible()
                onActiveFocusChanged: if (!activeFocus && root.voiceKey) {
                    root.voiceKey = false
                    root.voiceKeyStarted = false
                    Voice.cancel()
                }

                Keys.onPressed: event => {
                    if (event.matches(StandardKey.Paste) && !root.secret) {
                        Ai.attachClipboard(true)
                        event.accepted = true
                        return
                    }
                    if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !(event.modifiers & Qt.ShiftModifier)) {
                        event.accepted = true
                        if (root.voiceKey || event.isAutoRepeat) return
                        root.voiceKey = true
                        root.voiceKeyStarted = !Ai.busy && Voice.state === "idle" && Voice.begin(field.text)
                    }
                }
                Keys.onReleased: event => {
                    if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !event.isAutoRepeat && root.voiceKey) {
                        root.voiceKey = false
                        event.accepted = true
                        if (root.voiceKeyStarted) {
                            root.voiceKeyStarted = false
                            Voice.end()
                        } else {
                            root.submit()
                        }
                    }
                }
                Keys.onEscapePressed: root.cancelOrClose()

                Connections {
                    target: Ai
                    function onClipboardTextPaste() { if (field.activeFocus) field.paste() }
                }

                Text {
                    visible: root.secret
                    width: field.width
                    wrapMode: Text.Wrap
                    font: field.font
                    color: Theme.ink
                    text: {
                        const t = field.text
                        const m = t.match(/^(\/(?:apikey|key)\s+\S+\s+)([\s\S]*)$/i) || t.match(/^(\/web\s+key\s+)([\s\S]*)$/i)
                        return m ? m[1] + "\u2022".repeat(m[2].length) : t
                    }
                }

                Text {
                    text: !Voice.held ? (Voice.notice !== "" ? Voice.notice : "Ask AI")
                        : Voice.state === "finishing" ? "Transcribing…"
                        : Voice.modelLoading ? "Loading voice model…" : "Listening…"
                    color: Theme.ink
                    opacity: field.text === "" ? 0.5 : 0
                    font: field.font
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                }
            }
        }
    }

    MouseArea {
        id: scrim
        z: 5
        anchors.fill: parent
        visible: root.menuOpen
        acceptedButtons: Qt.AllButtons
        onClicked: root.closeMenu()
    }

    Timer {
        id: subTimer
        interval: 180
        onTriggered: root.subOpen = false
    }
    readonly property bool subWant: providerRow.hovered || flyHover.hovered
    onSubWantChanged: {
        if (subWant) { subTimer.stop(); subOpen = true }
        else subTimer.restart()
    }

    Rectangle {
        id: menu
        z: 10
        readonly property real pad: Math.round(6 * root.u)
        anchors.left: parent.left
        anchors.leftMargin: Math.round(4 * root.u)
        anchors.bottom: pill.top
        anchors.bottomMargin: Math.round(8 * root.u)
        width: Math.round(220 * root.u)
        height: col.height + pad * 2
        radius: Math.round(16 * root.u)
        readonly property color tintColor: Qt.alpha(Theme.tint, Math.min(0.9, Theme.panelAlpha * 0.78))
        color: "transparent"
        border.width: 1
        border.color: Theme.inkA(0.30)

        opacity: root.menuOpen ? 1 : 0
        visible: opacity > 0
        scale: 0.96 + 0.04 * opacity
        transformOrigin: Item.BottomLeft
        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

        BlurBackdrop { source: chat; target: menu; radius: menu.radius }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: menu.tintColor }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.20) }
                GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.06) }
            }
        }

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: mouse => { mouse.accepted = true } }

        Column {
            id: col
            x: menu.pad
            y: menu.pad
            width: menu.width - menu.pad * 2
            spacing: 2

            AiMenuItem {
                width: col.width
                icon: "plus"
                text: "New chat"
                onClicked: { Ai.clear(); root.closeMenu() }
            }
            AiMenuItem {
                width: col.width
                icon: "copy"
                text: "Copy last reply"
                onClicked: { Ai.copyLast(); root.closeMenu() }
            }

            Rectangle {
                width: col.width - Math.round(16 * root.u)
                x: Math.round(8 * root.u)
                height: 1
                color: Theme.inkA(0.14)
            }

            AiMenuItem {
                id: providerRow
                width: col.width
                icon: "sparkle"
                text: "Provider"
                trailing: Ai.label
                chevron: true
                highlighted: root.subOpen
                onClicked: root.subOpen = true
            }
            AiMenuItem {
                width: col.width
                icon: "search"
                text: "Web search"
                checked: Ai.web.on
                onClicked: { Ai.toggleWeb(); root.closeMenu() }
            }
            AiMenuItem {
                width: col.width
                icon: "folder"
                text: "Attach file…"
                onClicked: { root.closeMenu(); Ai.pickFile() }
            }
            AiMenuItem {
                width: col.width
                icon: "copy"
                text: "Attach from clipboard"
                onClicked: { Ai.attachClipboard(false); root.closeMenu() }
            }
            AiMenuItem {
                width: col.width
                visible: Ai.active === "ollama"
                icon: "image"
                text: "Generate image…"
                onClicked: root.prefill("/image ")
            }
            AiMenuItem {
                width: col.width
                icon: "settings"
                text: "Model…"
                onClicked: root.prefill("/model ")
            }
            AiMenuItem {
                width: col.width
                icon: "shield-lock"
                text: "API key…"
                onClicked: root.prefill("/apikey ")
            }

            Rectangle {
                width: col.width - Math.round(16 * root.u)
                x: Math.round(8 * root.u)
                height: 1
                color: Theme.inkA(0.14)
            }

            AiMenuItem {
                width: col.width
                icon: "book"
                text: "Help & commands"
                onClicked: { Ai.submit("/help"); root.closeMenu() }
            }
        }
    }

    Rectangle {
        id: flyout
        z: 11
        x: menu.x + menu.width + Math.round(6 * root.u)
        y: Math.max(0, Math.min(menu.y + col.y + providerRow.y - menu.pad,
                                menu.y + menu.height - height))
        width: Math.round(200 * root.u)
        height: flyCol.height + menu.pad * 2
        radius: Math.round(16 * root.u)
        color: "transparent"
        border.width: 1
        border.color: Theme.inkA(0.30)

        opacity: (root.menuOpen && root.subOpen) ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

        BlurBackdrop { source: chat; target: flyout; radius: flyout.radius }
        Rectangle { anchors.fill: parent; radius: parent.radius; color: menu.tintColor }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: parent.radius - 1
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.20) }
                GradientStop { position: 0.55; color: Qt.rgba(1, 1, 1, 0.0) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.06) }
            }
        }

        HoverHandler { id: flyHover }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: mouse => { mouse.accepted = true } }

        Column {
            id: flyCol
            x: menu.pad
            y: menu.pad
            width: flyout.width - menu.pad * 2
            spacing: 2

            Repeater {
                model: Ai.providerIds

                AiMenuItem {
                    required property string modelData
                    width: flyCol.width
                    text: Ai.providers[modelData].name
                    checked: Ai.active === modelData
                    muted: !Ai.hasKey(modelData)
                    trailing: Ai.hasKey(modelData) ? "" : "add key"
                    onClicked: {
                        if (Ai.hasKey(modelData)) {
                            Ai.submit("/provider " + modelData)
                            root.closeMenu()
                        } else {
                            root.prefill("/apikey " + modelData + " ")
                        }
                    }
                }
            }
        }
    }
}
