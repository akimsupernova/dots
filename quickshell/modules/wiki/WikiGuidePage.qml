import QtQuick
import QtQuick.Layouts
import qs.common

Item {
    id: page

    readonly property real u: Theme.u
    readonly property real contentW: Math.min(width - 96 * u, 1340 * u)
    readonly property int cols: contentW >= 1000 * u ? 3 : (contentW >= 640 * u ? 2 : 1)
    signal linkRequested(string url)
    signal pageRequested(int targetPage)

    function scrollBy(dy) {
        const maxY = Math.max(0, flick.contentHeight - flick.height)
        const base = scrollAnim.running ? scrollAnim.to : flick.contentY
        scrollAnim.stop()
        scrollAnim.from = flick.contentY
        scrollAnim.to = Math.max(0, Math.min(maxY, base + dy))
        scrollAnim.start()
    }

    NumberAnimation {
        id: scrollAnim
        target: flick
        property: "contentY"
        duration: 240
        easing.type: Easing.OutCubic
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentWidth: width
        contentHeight: col.y + col.implicitHeight + 132 * page.u
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        ColumnLayout {
            id: col
            x: (flick.width - width) / 2
            y: 44 * page.u
            width: page.contentW
            spacing: 28 * page.u

            ColumnLayout {
                id: hero
                Layout.fillWidth: true
                spacing: 12 * page.u

                Rectangle {
                    id: eyebrow
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredWidth: eyebrowRow.implicitWidth + 24 * page.u
                    Layout.preferredHeight: Math.round(28 * page.u)
                    height: Math.round(28 * page.u)
                    width: eyebrowRow.implicitWidth + 24 * page.u
                    radius: height / 2
                    color: Qt.alpha(WikiPalette.hi, WikiPalette.light ? 0.12 : 0.16)
                    border.width: 1
                    border.color: Qt.alpha(WikiPalette.hi, 0.32)

                    Row {
                        id: eyebrowRow
                        anchors.centerIn: parent
                        spacing: 7 * page.u
                        Icon {
                            anchors.verticalCenter: parent.verticalCenter
                            name: "sparkle"
                            size: Math.round(12 * page.u)
                            color: WikiPalette.hi

                            RotationAnimator on rotation {
                                from: 0
                                to: 360
                                duration: 9000
                                loops: Animation.Infinite
                                running: page.visible
                            }
                            SequentialAnimation on scale {
                                loops: Animation.Infinite
                                running: page.visible
                                NumberAnimation { to: 1.18; duration: 1400; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 0.9; duration: 1400; easing.type: Easing.InOutSine }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "DOTFILES WIKI  ·  FULL GUIDE"
                            color: WikiPalette.hi
                            font.family: Theme.font
                            font.pixelSize: Math.round(9.5 * page.u)
                            font.weight: Font.Bold
                            font.letterSpacing: 1.8 * page.u
                        }
                    }
                }

                WaveTitle {
                    id: heroTitle
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.preferredHeight: Math.round(58 * page.u * 1.35)
                    text: Links.projectName
                    pixelSize: Math.round(58 * page.u)
                }

                Text {
                    id: heroTag
                    Layout.alignment: Qt.AlignHCenter
                    text: Links.tagline
                    color: WikiPalette.inkDim
                    font.family: Theme.font
                    font.pixelSize: Math.round(13.5 * page.u)
                    font.weight: Font.Normal
                }

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 6 * page.u
                    spacing: 10 * page.u

                    WikiLink {
                        primary: true
                        icon: "table"
                        text: "Browse Elements"
                        onClicked: page.pageRequested(1)
                    }
                    WikiLink {
                        icon: "github"
                        text: "Repository"
                        onClicked: page.linkRequested(Links.github)
                    }
                }

            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 20 * page.u

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 20 * page.u

                    WikiCard {
                        order: 0
                        icon: "download"
                        title: "Install"
                        subtitle: "Quick setup for Glassveil Shell"

                        WikiCode { code: "git clone --depth 1 https://github.com/akimsupernova/dots" }
                        WikiCode { code: "cd dots && ./setup install" }
                        WikiText { text: "Copies files, backs up existing configs once, and stays safe to re-run. After editing the repo, run ./setup install --no-deps." }
                        WikiText { size: 10; text: "Commands: uninstall · deps · specs · welcome · help" }
                    }

                    WikiCard {
                        order: 3
                        icon: "sparkle"
                        title: "What is inside"
                        subtitle: "Every module of the shell"

                        Flow {
                            Layout.fillWidth: true
                            spacing: 8 * page.u

                            Repeater {
                                model: [
                                    { i: "bar-top", t: "Bar" }, { i: "search", t: "Launcher" },
                                    { i: "bell", t: "Sidebar" }, { i: "sparkle", t: "AI panel" },
                                    { i: "image", t: "Wallpapers" }, { i: "monitor", t: "Monitors" },
                                    { i: "flower", t: "Emoji picker" }, { i: "book", t: "Notepad" },
                                    { i: "gem", t: "Name card" }, { i: "shield-lock", t: "Lock screen" },
                                    { i: "power", t: "Power menu" }, { i: "brightness", t: "Volume OSD" },
                                    { i: "timer", t: "Pomodoro" }, { i: "clock", t: "Desktop clock" },
                                    { i: "keyboard", t: "Cheatsheet" }, { i: "settings", t: "Settings" }
                                ]

                                Rectangle {
                                    required property var modelData
                                    height: Math.round(30 * page.u)
                                    width: chip.implicitWidth + 20 * page.u
                                    radius: 10 * page.u
                                    color: ch.hovered ? Qt.alpha(WikiPalette.hi, 0.14) : Theme.inkA(WikiPalette.light ? 0.045 : 0.065)
                                    border.width: 1
                                    border.color: ch.hovered ? Qt.alpha(WikiPalette.hi, 0.35) : WikiPalette.line
                                    Behavior on color { ColorAnimation { duration: 120 } }
                                    Behavior on border.color { ColorAnimation { duration: 120 } }

                                    HoverHandler { id: ch }

                                    Row {
                                        id: chip
                                        anchors.centerIn: parent
                                        spacing: 6 * page.u
                                        Icon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            name: modelData.i
                                            size: Math.round(13 * page.u)
                                            color: WikiPalette.hi
                                        }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: modelData.t
                                            color: WikiPalette.ink
                                            font.family: Theme.font
                                            font.pixelSize: Math.round(10.5 * page.u)
                                            font.weight: Font.Medium
                                        }
                                    }
                                }
                            }
                        }
                    }

                    WikiCard {
                        order: 6
                        icon: "folder"
                        title: "Where things live"
                        subtitle: "Click any path to copy"

                        Repeater {
                            model: [
                                { l: "Shell", p: "~/.config/quickshell" },
                                { l: "Hyprland", p: "~/.config/hypr" },
                                { l: "Settings", p: "~/.config/glassveil/settings.json" },
                                { l: "Accent", p: "~/.local/state/quickshell/accent.json" },
                                { l: "Wallpapers", p: "~/Pictures/Wallpapers" },
                                { l: "Screenshots", p: "~/Pictures/Screenshots" }
                            ]

                            ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 4 * page.u
                                Text {
                                    text: modelData.l.toUpperCase()
                                    color: WikiPalette.inkFaint
                                    font.family: Theme.font
                                    font.pixelSize: Math.round(9 * page.u)
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1 * page.u
                                }
                                WikiCode { code: modelData.p }
                            }
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 20 * page.u

                    WikiCard {
                        order: 1
                        icon: "keyboard"
                        title: "Essential shortcuts"
                        subtitle: "Super is the Windows key"

                        WikiShortcut { keys: ["Super", "Space"]; label: "Launcher" }
                        WikiShortcut { keys: ["Super", "A"]; label: "AI panel" }
                        WikiShortcut { keys: ["Super", "N"]; label: "Sidebar" }
                        WikiShortcut { keys: ["Super", "B"]; label: "Settings" }
                        WikiShortcut { keys: ["Super", "R"]; label: "Wallpapers" }
                        WikiShortcut { keys: ["Super", "/"]; label: "Live key list" }
                        WikiShortcut { keys: ["Super", "L"]; label: "Lock screen" }
                        WikiShortcut { keys: ["Super", "Shift", "P"]; label: "Power menu" }
                        WikiShortcut { keys: ["Super", "I"]; label: "This wiki" }
                    }

                    WikiCard {
                        order: 4
                        icon: "settings"
                        title: "Settings"
                        subtitle: "Press Super + B to open settings"

                        Repeater {
                            model: [
                                { i: "palette", t: "Appearance", h: "Glass style, accent, scale, bar, radius" },
                                { i: "clock", t: "Clock and weather", h: "Digital or ring clock, city, units" },
                                { i: "image", t: "Wallpaper", h: "Pick images and set up monitors" },
                                { i: "speaker", t: "Audio", h: "Volume step, maximum, pop-up" },
                                { i: "sparkle", t: "AI", h: "Provider, style, panel position" },
                                { i: "bell", t: "Notifications", h: "Sounds, rules, and pop-up timing" },
                                { i: "shield-lock", t: "Lock and night light", h: "Lock rules, color temperature" },
                                { i: "info", t: "About", h: "System info, links, reset all" }
                            ]

                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: settingRow.implicitHeight + 12 * page.u
                                radius: 11 * page.u
                                color: srHover.hovered ? Theme.inkA(WikiPalette.light ? 0.045 : 0.06) : "transparent"
                                Behavior on color { ColorAnimation { duration: 120 } }

                                HoverHandler { id: srHover }

                                RowLayout {
                                    id: settingRow
                                    anchors.fill: parent
                                    anchors.leftMargin: 6 * page.u
                                    anchors.rightMargin: 6 * page.u
                                    spacing: 11 * page.u

                                    Rectangle {
                                        Layout.preferredWidth: Math.round(28 * page.u)
                                        Layout.preferredHeight: Math.round(28 * page.u)
                                        radius: 8 * page.u
                                        color: Qt.alpha(WikiPalette.hi, 0.12)
                                        Icon {
                                            anchors.centerIn: parent
                                            name: modelData.i
                                            size: Math.round(14 * page.u)
                                            color: WikiPalette.hi
                                        }
                                    }

                                    Column {
                                        Layout.fillWidth: true
                                        spacing: 1 * page.u
                                        Text {
                                            text: modelData.t
                                            color: WikiPalette.ink
                                            font.family: Theme.font
                                            font.pixelSize: Math.round(11 * page.u)
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            width: parent.width
                                            text: modelData.h
                                            elide: Text.ElideRight
                                            color: WikiPalette.inkFaint
                                            font.family: Theme.font
                                            font.pixelSize: Math.round(9.8 * page.u)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    WikiCard {
                        order: 7
                        icon: "terminal"
                        title: "Control from the terminal"
                        subtitle: "Every panel exposes an IPC target"

                        WikiCode { code: "qs ipc show" }
                        WikiCode { code: "qs ipc call settings toggle" }
                        WikiCode { code: "qs ipc call wiki toggle" }
                        WikiText { text: "Restart the shell if something looks stuck:" }
                        WikiCode { code: "pkill quickshell; quickshell &" }
                        WikiText { size: 10; text: "Run quickshell inside a terminal to inspect live error logs." }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    Layout.alignment: Qt.AlignTop
                    spacing: 20 * page.u

                    WikiCard {
                        order: 2
                        icon: "monitor"
                        title: "Windows and apps"
                        subtitle: "Tiling, workspaces, screenshots"

                        WikiShortcut { keys: ["Super", "Return"]; label: "Terminal" }
                        WikiShortcut { keys: ["Super", "W"]; label: "Browser" }
                        WikiShortcut { keys: ["Super", "E"]; label: "File manager" }
                        WikiShortcut { keys: ["Super", "Q"]; label: "Close window" }
                        WikiShortcut { keys: ["Super", "F"]; label: "Fullscreen" }
                        WikiShortcut { keys: ["Super", "V"]; label: "Toggle float" }
                        WikiShortcut { keys: ["Super", "1…0"]; label: "Go to workspace" }
                        WikiShortcut { keys: ["Super", "Alt", "1…0"]; label: "Move to workspace" }
                        WikiShortcut { keys: ["Alt", "Space"]; label: "Screenshot" }
                        WikiShortcut { keys: ["Super", "Alt", "Space"]; label: "Screenshot area" }
                    }

                    WikiCard {
                        order: 5
                        icon: "palette"
                        title: "Colors from your wallpaper"
                        subtitle: "Synced across shell, terminal, GTK and Qt"

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: swatchRow.implicitHeight + 20 * page.u
                            radius: 14 * page.u
                            color: Qt.alpha(Theme.accent1, WikiPalette.light ? 0.10 : 0.14)
                            border.width: 1
                            border.color: Qt.alpha(Theme.accent1, 0.28)

                            RowLayout {
                                id: swatchRow
                                anchors.fill: parent
                                anchors.margins: 10 * page.u
                                spacing: 12 * page.u

                                Rectangle {
                                    Layout.preferredWidth: Math.round(42 * page.u)
                                    Layout.preferredHeight: Math.round(42 * page.u)
                                    radius: 12 * page.u
                                    color: Theme.accent1
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.35)
                                }
                                Column {
                                    Layout.fillWidth: true
                                    spacing: 2 * page.u
                                    Text {
                                        text: "ACTIVE ACCENT"
                                        color: WikiPalette.inkFaint
                                        font.family: Theme.font
                                        font.pixelSize: Math.round(8.5 * page.u)
                                        font.weight: Font.Bold
                                        font.letterSpacing: 1 * page.u
                                    }
                                    Text {
                                        text: Theme.accent1.toString().toUpperCase()
                                        color: WikiPalette.ink
                                        font.family: "JetBrainsMono Nerd Font"
                                        font.pixelSize: Math.round(13 * page.u)
                                        font.bold: true
                                    }
                                }
                            }
                        }

                        WikiText { text: "Change the wallpaper and the accent updates automatically. Open apps may need a restart to apply new colors." }
                        WikiShortcut { keys: ["Super", "R"]; label: "Wallpaper picker" }
                        WikiShortcut { keys: ["Super", "Shift", "R"]; label: "Random wallpaper" }
                        WikiCode { code: "python ~/.config/quickshell/scripts/theme_sync.py" }
                    }

                    WikiCard {
                        order: 8
                        icon: "wrench"
                        title: "Quick fixes"
                        subtitle: "Troubleshooting common issues"

                        Repeater {
                            model: [
                                { q: "Installer failed", a: "Check ~/.local/state/glassveil-shell/last-command.log, fix it, then re-run ./setup install." },
                                { q: "Wi-Fi or Bluetooth menus empty", a: "sudo systemctl enable --now NetworkManager bluetooth" },
                                { q: "Colors not changing", a: "Check the apply-wallpaper log in $XDG_RUNTIME_DIR, then run theme_sync.py manually." },
                                { q: "Emoji or Japanese text missing", a: "Run fc-cache -f and install noto-fonts-emoji and noto-fonts-cjk." },
                                { q: "Brightness on external monitors", a: "Enable DDC/CI in the monitor menu and join the i2c group." }
                            ]

                            Rectangle {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: fixCol.implicitHeight + 16 * page.u
                                radius: 11 * page.u
                                color: Theme.inkA(WikiPalette.light ? 0.035 : 0.045)
                                border.width: 1
                                border.color: WikiPalette.line

                                ColumnLayout {
                                    id: fixCol
                                    anchors.fill: parent
                                    anchors.margins: 10 * page.u
                                    spacing: 3 * page.u
                                    WikiText { text: modelData.q; size: 10.5; strong: true }
                                    WikiText { text: modelData.a; size: 9.5 }
                                }
                            }
                        }
                    }
                }
            }

            Rectangle {
                id: support
                property real enter: 0
                Layout.fillWidth: true
                implicitHeight: supportCol.implicitHeight + 48 * page.u
                radius: 24 * page.u
                color: Qt.alpha(WikiPalette.hi, WikiPalette.light ? 0.10 : 0.12)
                border.width: 1
                border.color: Qt.alpha(WikiPalette.hi, 0.30)
                opacity: enter
                transform: Translate { y: (1 - support.enter) * 16 * page.u }

                Component.onCompleted: supportAnim.start()
                SequentialAnimation {
                    id: supportAnim
                    PauseAnimation { duration: 480 }
                    NumberAnimation { target: support; property: "enter"; to: 1; duration: 440; easing.type: Easing.OutCubic }
                }

                ColumnLayout {
                    id: supportCol
                    anchors.fill: parent
                    anchors.margins: 24 * page.u
                    spacing: 14 * page.u

                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 10 * page.u
                        Icon {
                            name: "heart-fill"
                            size: Math.round(18 * page.u)
                            color: WikiPalette.hi
                        }
                        Text {
                            text: "Enjoying Glassveil Shell?"
                            color: WikiPalette.ink
                            font.family: Theme.font
                            font.pixelSize: Math.round(16 * page.u)
                            font.weight: Font.Bold
                            font.letterSpacing: -0.2 * page.u
                        }
                    }

                    WikiText {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.maximumWidth: 540 * page.u
                        horizontalAlignment: Text.AlignHCenter
                        text: "A coffee or a follow keeps this project growing. Thank you for using it!"
                    }

                    Flow {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 10 * page.u

                        WikiLink { primary: true; icon: "coffee"; text: "Donate on Ko-fi"; onClicked: page.linkRequested(Links.donate) }
                        WikiLink { icon: "patreon"; text: "Patreon"; onClicked: page.linkRequested(Links.patreon) }
                        WikiLink { icon: "github"; text: "GitHub"; onClicked: page.linkRequested(Links.github) }
                        WikiLink { icon: "instagram"; text: "Instagram"; onClicked: page.linkRequested(Links.instagram) }
                    }
                }
            }
        }
    }
}
