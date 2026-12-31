import QtQuick
import Quickshell
import qs.services
import qs.modules.bar
import qs.modules.cheatsheet
import qs.modules.launcher
import qs.modules.monitors
import qs.modules.osd
import qs.modules.wallpaper
import qs.modules.clock
import qs.modules.polkit
import qs.modules.emoji
import qs.modules.clipboard
import qs.modules.power
import qs.modules.namecard
import qs.modules.welcome
import qs.modules.sidebar
import qs.modules.settings
import qs.modules.notifications
import qs.modules.lock
import qs.modules.ai
import qs.modules.notepad
import qs.modules.wiki
import qs.modules.overview

ShellRoot {
    Component.onCompleted: {
        HyprLook.init()
        Toggles.init()
        UsbMonitor.init()
        NoteStore.init()
        OnlineWallpaper.init()
    }

    Variants {
        model: Quickshell.screens
        Bar {}
    }

    WallpaperPicker {}
    Monitors {}
    Cheatsheet {}
    VolumeOsd {}
    BrightnessOsd {}
    Launcher {}
    ClockWidget {}
    Polkit {}
    EmojiPicker {}
    ClipboardHistory {}
    PowerMenu {}
    NameCard {}
    Welcome {}
    Sidebar {}
    SettingsPanel {}
    NotificationPopups {}
    Lock {}
    AiPanel {}
    AiStatus {}
    Notepad {}
    Wiki {}
    Overview {}
}
