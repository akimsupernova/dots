import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import qs.common
import qs.services

ColumnLayout {
    id: page

    property real u: Theme.u
    spacing: Math.round(12 * u)

    readonly property string home: Quickshell.env("HOME")
    readonly property string wallpaperDir: home + "/Pictures/Wallpapers"
    readonly property string thumbCacheDir: home + "/.cache/wallpaper-thumbs"
    readonly property string applyScript: home + "/.config/quickshell/scripts/apply-wallpaper.sh"
    readonly property string randomScript: home + "/.config/quickshell/scripts/random-wallpaper.sh"
    property string currentPath: ""

    function isVideo(path) {
        const l = String(path).toLowerCase()
        return [".mp4", ".webm", ".mkv", ".mov", ".avi", ".m4v", ".gif"].some(e => l.endsWith(e))
    }

    function thumbUrl(filePath) {
        let h = 0
        const s = String(filePath)
        for (let i = 0; i < s.length; i++) h = ((h << 5) - h + s.charCodeAt(i)) | 0
        return "file://" + page.thumbCacheDir + "/" + (h >>> 0).toString(16) + ".jpg"
    }

    function apply(path) {
        Quickshell.execDetached(["bash", page.applyScript, page.isVideo(path) ? "video" : "image", path])
    }

    function searchOnline() {
        OnlineWallpaper.search(onlineQuery.text)
    }

    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || (page.home + "/.config")) + "/wallpaper/current"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            for (const line of text().split("\n")) {
                if (line.startsWith("path=")) page.currentPath = line.slice(5).trim()
            }
        }
    }

    Card {
        title: "Change wallpaper"

        Flow {
            Layout.fillWidth: true
            spacing: Math.round(8 * page.u)

            GlassButton {
                primary: true
                icon: "shuffle"
                text: "Random wallpaper"
                onClicked: Quickshell.execDetached(["bash", page.randomScript])
            }
            GlassButton {
                icon: "sparkle"
                text: "Random (online)"
                enabled: !OnlineWallpaper.applying
                onClicked: OnlineWallpaper.random()
            }
            GlassButton {
                icon: "image"
                text: "Open wallpaper panel"
                onClicked: UiState.openWallpaperFromSettings()
            }
        }
    }

    Card {
        title: "Online wallpapers"

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * page.u)

            GlassField {
                id: onlineQuery
                Layout.fillWidth: true
                placeholder: "Search wallpapers"
                Component.onCompleted: text = OnlineWallpaper.query
                onAccepted: page.searchOnline()
            }
            GlassButton {
                primary: true
                icon: "search"
                text: OnlineWallpaper.model.count > 0 ? "Search" : "Browse"
                enabled: !OnlineWallpaper.loading
                onClicked: page.searchOnline()
            }
        }

        Choice {
            options: [
                { label: "Top", value: "toplist" },
                { label: "Random", value: "random" },
                { label: "Latest", value: "date_added" },
                { label: "Most viewed", value: "views" }
            ]
            current: OnlineWallpaper.sorting
            onPicked: value => {
                OnlineWallpaper.sorting = value
                page.searchOnline()
            }
        }

        Text {
            visible: OnlineWallpaper.status !== ""
            Layout.fillWidth: true
            text: OnlineWallpaper.status
            color: OnlineWallpaper.statusBad ? Theme.warn : Theme.ink
            opacity: OnlineWallpaper.statusBad ? 1 : 0.7
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Math.round(9.5 * page.u)
        }

        GridView {
            id: onlineGrid
            visible: OnlineWallpaper.model.count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(270 * page.u)
            clip: true
            model: OnlineWallpaper.model
            cellWidth: Math.floor(width / 2)
            cellHeight: Math.round(cellWidth * 0.6)
            boundsBehavior: Flickable.StopAtBounds
            onAtYEndChanged: if (atYEnd && count > 0) OnlineWallpaper.loadMore()

            delegate: Item {
                id: onCell

                required property string wid
                required property string thumb
                required property string full
                required property string res

                width: GridView.view.cellWidth
                height: GridView.view.cellHeight

                readonly property real pad: Math.round(4 * page.u)

                RoundedImage {
                    anchors.fill: parent
                    anchors.margins: onCell.pad
                    radius: Math.round(12 * page.u)
                    decodeSize: 360
                    source: onCell.thumb
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.margins: onCell.pad + Math.round(6 * page.u)
                    width: resLabel.implicitWidth + Math.round(10 * page.u)
                    height: Math.round(14 * page.u)
                    radius: height / 2
                    color: "#0d0d0f"
                    opacity: 0.8

                    Text {
                        id: resLabel
                        anchors.centerIn: parent
                        text: onCell.res
                        color: "white"
                        font.family: Theme.font
                        font.pixelSize: Math.round(7 * page.u)
                        font.bold: true
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: onCell.pad
                    radius: Math.round(12 * page.u)
                    color: "transparent"
                    border.width: onMa.containsMouse ? 2 : 0
                    border.color: Theme.accent1
                }

                MouseArea {
                    id: onMa
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !OnlineWallpaper.applying
                    cursorShape: Qt.PointingHandCursor
                    onClicked: OnlineWallpaper.apply(onCell.full)
                }
            }
        }
    }

    Card {
        title: "Your wallpapers"

        FolderListModel {
            id: folderModel
            folder: "file://" + page.wallpaperDir
            nameFilters: [
                "*.jpg", "*.jpeg", "*.png", "*.webp", "*.bmp",
                "*.JPG", "*.JPEG", "*.PNG", "*.WEBP",
                "*.mp4", "*.webm", "*.mkv", "*.mov", "*.avi", "*.m4v", "*.gif",
                "*.MP4", "*.WEBM", "*.MKV", "*.MOV", "*.AVI", "*.M4V", "*.GIF"
            ]
            showDirs: false
            showDotAndDotDot: false
            sortField: FolderListModel.Name
            caseSensitive: false
        }

        Text {
            visible: folderModel.status === FolderListModel.Ready && folderModel.count === 0
            Layout.fillWidth: true
            text: "No wallpapers found. Put images or videos in ~/Pictures/Wallpapers."
            color: Theme.ink
            opacity: 0.7
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Math.round(10 * page.u)
        }

        GridView {
            id: grid
            visible: folderModel.count > 0
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(270 * page.u)
            clip: true
            model: folderModel
            cellWidth: Math.floor(width / 2)
            cellHeight: Math.round(cellWidth * 0.6)
            boundsBehavior: Flickable.StopAtBounds

            delegate: Item {
                id: cell

                required property string filePath
                required property url fileUrl

                width: GridView.view.cellWidth
                height: GridView.view.cellHeight

                readonly property bool video: page.isVideo(filePath)
                readonly property bool active: filePath === page.currentPath
                readonly property real pad: Math.round(4 * page.u)

                RoundedImage {
                    anchors.fill: parent
                    anchors.margins: cell.pad
                    radius: Math.round(12 * page.u)
                    decodeSize: 360
                    source: page.thumbUrl(cell.filePath)

                    Icon {
                        anchors.centerIn: parent
                        visible: cell.video
                        name: "play"
                        size: Math.round(22 * page.u)
                        color: "white"
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: cell.pad
                    radius: Math.round(12 * page.u)
                    color: "transparent"
                    border.width: cell.active ? 3 : (ma.containsMouse ? 2 : 0)
                    border.color: Theme.accent1
                }

                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: page.apply(cell.filePath)
                }
            }
        }
    }

    MonitorSection {}
}
