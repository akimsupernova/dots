pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string apiUrl: "https://wallhaven.cc/api/v1/search"
    readonly property string categories: "010"
    readonly property string purity: "100"
    readonly property string script: Quickshell.env("HOME") + "/.config/quickshell/scripts/online-wallpaper.sh"
    readonly property string minSize: {
        const s = Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
        return Math.max(1920, s ? s.width : 0) + "x" + Math.max(1080, s ? s.height : 0)
    }
    readonly property var model: listModel

    property string query: ""
    property string sorting: "toplist"
    property int page: 0
    property int lastPage: 0
    property string seed: ""
    property bool loading: false
    property bool applying: false
    property string status: ""
    property bool statusBad: false

    property int _gen: 0
    property var _xhr: null
    property var _rxhr: null

    function init() {}

    function _setStatus(text, bad) {
        root.status = text
        root.statusBad = bad
    }

    function _errorText(st) {
        if (st === 0) return "Could not reach wallhaven.cc"
        if (st === 429) return "Too many requests, wait a moment and try again"
        return "Wallhaven error " + st
    }

    function _url(pg, sorting, seed) {
        let u = root.apiUrl
            + "?categories=" + root.categories
            + "&purity=" + root.purity
            + "&sorting=" + encodeURIComponent(sorting)
            + "&atleast=" + root.minSize
            + "&page=" + pg
        const q = root.query.trim()
        if (q !== "") u += "&q=" + encodeURIComponent(q)
        if (sorting === "random" && seed !== "") u += "&seed=" + encodeURIComponent(seed)
        return u
    }

    function _get(url, random, cb) {
        const xhr = new XMLHttpRequest()
        const timer = random ? rtimeout : timeout
        if (random) root._rxhr = xhr
        else root._xhr = xhr

        xhr.open("GET", url)
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== 4) return
            if (xhr !== (random ? root._rxhr : root._xhr)) return
            timer.stop()
            let j = null
            try { j = JSON.parse(xhr.responseText) } catch (e) {}
            cb(xhr.status, j)
        }
        timer.restart()
        xhr.send()
    }

    function search(q) {
        if (q !== undefined) root.query = String(q)
        root._gen++
        root.page = 0
        root.lastPage = 0
        root.seed = ""
        listModel.clear()
        root._load(1)
    }

    function loadMore() {
        if (root.loading || root.page === 0 || root.page >= root.lastPage) return
        root._load(root.page + 1)
    }

    function _load(pg) {
        const gen = root._gen
        root.loading = true
        root._setStatus("Loading…", false)

        root._get(root._url(pg, root.sorting, root.seed), false, (st, j) => {
            if (gen !== root._gen) return
            root.loading = false

            if (!j || !Array.isArray(j.data)) {
                root._setStatus(root._errorText(st), true)
                return
            }

            for (const d of j.data) {
                if (!d || typeof d.path !== "string" || !d.thumbs) continue
                listModel.append({
                    wid: String(d.id),
                    thumb: String(d.thumbs.large || d.thumbs.small || ""),
                    full: d.path,
                    res: String(d.resolution || "")
                })
            }

            const meta = j.meta || {}
            root.page = pg
            root.lastPage = Number(meta.last_page) || pg
            if (meta.seed) root.seed = String(meta.seed)

            root._setStatus(listModel.count === 0 ? "No results, try another search" : "", false)
        })
    }

    function apply(full) {
        if (root.applying || typeof full !== "string" || full === "") return
        root.applying = true
        root._setStatus("Downloading wallpaper…", false)
        downloader.command = ["bash", root.script, full]
        downloader.running = true
    }

    function random() {
        if (root.applying) return
        root.applying = true
        root._setStatus("Loading…", false)

        root._get(root._url(1, "random", ""), true, (st, j) => {
            const items = (j && Array.isArray(j.data)) ? j.data : []
            const pick = items[Math.floor(Math.random() * items.length)]

            if (!pick || typeof pick.path !== "string") {
                const msg = j ? "No results for this search" : root._errorText(st)
                root._setStatus(msg, true)
                root.applying = false
                Quickshell.execDetached(["notify-send", "-a", "Wallpaper", "Online wallpaper failed", msg])
                return
            }

            downloader.command = ["bash", root.script, pick.path]
            downloader.running = true
        })
    }

    ListModel { id: listModel }

    Process {
        id: downloader
        onExited: (exitCode, exitStatus) => {
            const ok = exitCode === 0
            root._setStatus(ok ? "Wallpaper applied" : "Download failed", !ok)
            root.applying = false
            if (ok) clearStatus.restart()
        }
    }

    Timer {
        id: clearStatus
        interval: 4000
        onTriggered: if (!root.loading && !root.applying && !root.statusBad) root.status = ""
    }

    Timer {
        id: timeout
        interval: 15000
        onTriggered: if (root._xhr) root._xhr.abort()
    }

    Timer {
        id: rtimeout
        interval: 15000
        onTriggered: if (root._rxhr) root._rxhr.abort()
    }

    IpcHandler {
        target: "onlinewp"

        function random(): void { root.random() }
        function search(query: string): void { root.search(query) }
    }
}
