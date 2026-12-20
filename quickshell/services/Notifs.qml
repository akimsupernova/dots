pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.common

Singleton {
    id: root

    property bool dnd: false

    property var times: ({})
    property var soundedIds: ({})
    readonly property var ownSoundApps: ["Pomodoro", "Battery", "Game mode"]
    readonly property var dndExemptApps: ["Game mode"]
    property real tick: Date.now()
    readonly property int toastMs: Prefs.notifTimeout * 1000
    readonly property int maxToasts: Prefs.notifMax
    readonly property ListModel toastModel: toastStore

    signal sweepRequested()
    property bool sweeping: false
    readonly property int sweepMs: 780

    ListModel { id: toastStore }

    readonly property var all: server.trackedNotifications.values.slice().reverse()
    readonly property int count: server.trackedNotifications.values.length

    function timeAgo(id, _tick) {
        const t = root.times[id]
        if (!t) return ""
        const s = Math.max(0, Math.floor((_tick - t) / 1000))
        if (s < 60) return "now"
        const m = Math.floor(s / 60)
        if (m < 60) return m + "m"
        const h = Math.floor(m / 60)
        if (h < 24) return h + "h"
        return Math.floor(h / 24) + "d"
    }

    function byId(id) {
        const list = server.trackedNotifications.values
        for (let i = 0; i < list.length; i++)
            if (list[i].id === id) return list[i]
        return null
    }

    function toastIndex(id) {
        for (let i = 0; i < toastStore.count; i++)
            if (toastStore.get(i).nid === id) return i
        return -1
    }

    function showToast(n) {
        const at = root.toastIndex(n.id)
        if (at > 0) toastStore.move(at, 0, 1)
        else if (at < 0) toastStore.insert(0, { nid: n.id, evicting: false })

        let live = 0
        for (let i = 0; i < toastStore.count; i++) {
            if (toastStore.get(i).evicting) continue
            live++
            if (live > root.maxToasts) toastStore.setProperty(i, "evicting", true)
        }
    }

    function playSound(n) {
        if (root.soundedIds[n.id]) return
        root.soundedIds[n.id] = true
        if (root.ownSoundApps.indexOf(n.appName) >= 0) return
        Sounds.play("notifications")
    }

    function hideId(id) {
        const at = root.toastIndex(id)
        if (at >= 0) toastStore.remove(at)
    }

    function hideToast(n) {
        root.hideId(n.id)
    }

    function dismiss(n) {
        hideToast(n)
        n.dismiss()
    }

    function clearAll() {
        const list = server.trackedNotifications.values.slice()
        toastStore.clear()
        for (let i = 0; i < list.length; i++) list[i].dismiss()
    }

    function sweepAll() {
        if (root.sweeping || root.count === 0) return
        root.sweeping = true
        root.sweepRequested()
        sweepTimer.restart()
    }

    Timer {
        id: sweepTimer
        interval: root.sweepMs
        onTriggered: {
            root.sweeping = false
            root.clearAll()
        }
    }

    Connections {
        target: UiState
        function onSidebarOpenChanged() {
            if (UiState.sidebarOpen) toastStore.clear()
        }
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true
            const next = Object.assign({}, root.times)
            next[n.id] = Date.now()
            root.times = next

            const critical = n.urgency === NotificationUrgency.Critical
            const exempt = root.dndExemptApps.indexOf(n.appName) >= 0
            if (!root.dnd || critical || exempt) {
                root.showToast(n)
                root.playSound(n)
            }
        }
    }

    Timer {
        interval: 30000
        running: root.count > 0
        repeat: true
        onTriggered: root.tick = Date.now()
    }

    IpcHandler {
        target: "notifications"
        function clear(): void { root.clearAll() }
        function toggleDnd(): void { root.dnd = !root.dnd }
    }
}
