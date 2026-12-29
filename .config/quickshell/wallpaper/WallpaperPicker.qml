// Wallpaper picker (Super+I -> `qs ipc call wallpaper toggle`).
// Big preview of the selected wallpaper + a strip of rounded cards at the bottom.
// Sources: local images, Wallhaven (wallhaven.cc, SFW only, no API key) and live
// wallpapers from MotionBGs (motionbgs.com, no API: the search page is parsed).
// An online wallpaper is downloaded into the local folder as online-<id> when it is
// applied; set-wall.sh deletes it once another wallpaper is set.
// Left/Right or wheel: browse · Enter or double click: apply · Tab: switch source
// Online: type and press Enter to search · Esc or click outside: close
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import "../bar"

PanelWindow {
    id: root

    readonly property string folder: Quickshell.env("HOME") + "/.config/hypr/image"
    property bool open: false
    property string current: ""          // path of the wallpaper in use

    // ---------- Online sources ----------
    property int source: 0               // index in sources
    readonly property var sources: ["Local", "Wallhaven", "Live"]
    readonly property bool online: source > 0
    readonly property bool live: source === 2
    property string query: ""            // last search; empty = top of the month
    property int page: 0
    property int lastPage: 1
    property int request: 0              // number of the newest request, older replies are dropped
    property bool loading: false
    property string status: ""           // message shown instead of the file name

    // Selected online wallpaper, or null
    readonly property var webItem: online && strip.currentIndex >= 0 && strip.currentIndex < web.count
        ? web.get(strip.currentIndex) : null

    function show() {
        status = ""
        currentProc.running = true
        open = true
        grabFocus()
    }
    function hide() {
        download.running = false         // closing the picker cancels the download
        open = false
    }
    function grabFocus() { online ? search.forceActiveFocus() : content.forceActiveFocus() }
    function setSource(index) {
        if (source === index || download.running) return
        request++                        // drop the reply for the previous source
        source = index
        status = ""
        grabFocus()
        if (online) newSearch(search.text)
        else currentProc.running = true
    }

    function searchIn(index, text) {
        if (!open) show()
        search.text = text
        if (source === index) newSearch(text)
        else setSource(index)
    }

    function setWall(path) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.config/hypr/Scripts/set-wall.sh", path])
        hide()
    }
    function apply() {
        if (!online) {
            const path = files.get(strip.currentIndex, "filePath")
            if (path) setWall(path)
            else hide()
        } else if (webItem && !download.running) {
            status = "Downloading…"
            download.target = webItem.filePath
            download.command = [Quickshell.env("HOME") + "/.config/hypr/Scripts/fetch-wall.sh"]
                .concat(live ? ["--live"] : [], [webItem.url, webItem.filePath])
            download.running = true
        }
    }

    function newSearch(text) {
        query = text.trim()
        page = 0
        lastPage = 1
        loading = false
        web.clear()
        fetchPage()
    }
    function fetchPage() {
        if (loading || page >= lastPage) return
        loading = true
        if (web.count === 0) status = "Searching…"
        const id = ++request
        const site = live ? "MotionBGs" : "Wallhaven"
        const parse = live ? parseMotion : parseWallhaven
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || id !== root.request) return
            root.loading = false
            if (xhr.status !== 200) {
                root.status = xhr.status === 429 ? "Too many requests, try again in a minute"
                    : xhr.status === 0 ? "No connection to " + site : site + " error " + xhr.status
                return
            }
            const first = web.count === 0
            try { parse(xhr.responseText) } catch (e) {
                console.warn(site + ":", e)
                root.status = site + " sent a bad reply"
                return
            }
            if (first && web.count > 0) strip.currentIndex = 0
            root.status = web.count === 0 ? "Nothing found" : ""
        }
        const q = encodeURIComponent(query), next = page + 1
        xhr.open("GET", live
            ? "https://motionbgs.com/" + (query ? "search?q=" + q + "&page=" + next : next > 1 ? next + "/" : "")
            : "https://wallhaven.cc/api/v1/search?categories=110&purity=100&atleast=1920x1080&ratios=16x9"
                + (query ? "&sorting=relevance&q=" + q : "&sorting=toplist&topRange=1M") + "&page=" + next)
        xhr.send()
    }

    // Both parsers fill web and update page / lastPage. Ids become file names,
    // so only the characters the sites really use are accepted.
    function parseWallhaven(text) {
        const reply = JSON.parse(text)
        page = reply.meta.current_page
        lastPage = reply.meta.last_page
        for (const w of reply.data) {
            if (!/^[a-z0-9]+$/i.test(w.id) || !w.path.startsWith("https://w.wallhaven.cc/")) continue
            const ext = w.file_type === "image/png" ? "png" : "jpg"
            web.append({
                filePath: folder + "/online-" + w.id + "." + ext,
                url: w.path, full: w.path, thumb: w.thumbs.large, video: "",
                info: w.resolution + "  ·  " + (w.file_size / 1048576).toFixed(1) + " MB"
            })
        }
    }
    function parseMotion(html) {
        const site = "https://motionbgs.com"
        const known = {}
        for (let i = 0; i < web.count; i++) known[web.get(i).url] = true
        for (const card of html.split("<a title=").slice(1)) {
            const slug = card.match(/ href=\/([a-z0-9-]+)>/)
            const image = card.match(/ src=\/i\/c\/364x205(\/media\/(\d+)\/[\w.-]+\.jpg)/)
            const title = card.match(/class=ttl>([^<]*)</)
            if (!slug || !image || !title) continue
            const url = site + "/dl/hd/" + image[2]      // 1920x1080
            if (known[url]) continue
            known[url] = true
            web.append({
                filePath: folder + "/online-motionbgs-" + image[2] + ".jpg",
                url: url,
                full: site + "/i/c/960x540" + image[1],
                thumb: site + "/i/c/364x205" + image[1],
                video: site + "/media/" + image[2] + "/" + slug[1] + ".960x540.mp4",
                info: title[1].replace(/&#0?39;|&#x27;/g, "'").replace(/&quot;/g, '"').replace(/&amp;/g, "&")
            })
        }
        page++
        const next = page + 1
        lastPage = html.includes("page=" + next) || html.includes("href=/" + next + "/") ? next : page
    }

    ListModel { id: web }

    Process {
        id: download
        property string target: ""
        onExited: code => {
            if (!root.open) return       // cancelled
            if (code === 0) root.setWall(target)
            else root.status = "Download failed"
        }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.open ? root.hide() : root.show() }
        // Open the picker with search results: images or live wallpapers
        function search(text: string): void { root.searchIn(1, text) }
        function live(text: string): void { root.searchIn(2, text) }
    }

    // Which wallpaper is in use right now
    Process {
        id: currentProc
        command: ["readlink", "-f", Quickshell.env("HOME") + "/.cache/current_wall"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.current = text.trim()
                if (root.online) return
                for (let i = 0; i < files.count; i++)
                    if (files.get(i, "filePath") === root.current) { strip.positionViewAtIndex(i, ListView.Center); strip.currentIndex = i; break }
            }
        }
    }

    FolderListModel {
        id: files
        folder: "file://" + root.folder
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.JPG", "*.PNG"]
        showDirs: false
        sortField: FolderListModel.Name
    }

    // Fullscreen overlay that takes the keyboard while open; stays mapped
    // until the fade-out finishes
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    visible: open || backdrop.opacity > 0

    // Dimmed, blurred backdrop (blur comes from the Hyprland layer rule)
    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: Qt.alpha(Theme.surface, 0.55)
        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent; onClicked: root.hide() }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: backdrop.opacity
        scale: 0.96 + 0.04 * backdrop.opacity
        focus: true

        Keys.onPressed: e => {
            if (e.key === Qt.Key_Escape) root.hide()
            else if (e.key === Qt.Key_Tab) root.setSource((root.source + 1) % root.sources.length)
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.apply()
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_H) strip.decrementCurrentIndex()
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_L) strip.incrementCurrentIndex()
            else return
            e.accepted = true
        }

        // ---------- Source tabs and search ----------
        Row {
            id: topRow
            anchors { horizontalCenter: parent.horizontalCenter; bottom: preview.top; bottomMargin: 12 }
            height: 40
            spacing: 10

            Rectangle {
                width: tabs.implicitWidth + 8
                height: parent.height
                radius: Theme.radius
                color: Theme.glass
                border.width: 1
                border.color: Theme.glassBorder

                Row {
                    id: tabs
                    anchors.centerIn: parent
                    spacing: 4
                    Repeater {
                        model: root.sources
                        Rectangle {
                            id: tab
                            required property int index
                            required property string modelData
                            readonly property bool active: root.source === index
                            width: tabText.implicitWidth + 28
                            height: 32
                            radius: Theme.radiusInner
                            color: active ? Theme.primary : tabHover.hovered ? Theme.glassSelected : "transparent"
                            Behavior on color { ColorAnimation { duration: Theme.anim } }
                            Text {
                                id: tabText
                                anchors.centerIn: parent
                                text: tab.modelData
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                font.bold: true
                                color: tab.active ? Theme.onPrimary : Theme.textDim
                            }
                            HoverHandler { id: tabHover; cursorShape: Qt.PointingHandCursor }
                            // A MouseArea keeps the click from closing the picker
                            MouseArea { anchors.fill: parent; onClicked: root.setSource(tab.index) }
                        }
                    }
                }
            }

            Rectangle {
                visible: root.online
                width: 380
                height: parent.height
                radius: Theme.radius
                color: Theme.glass
                border.width: 1
                border.color: search.activeFocus ? Theme.primary : Theme.glassBorder

                MouseArea { anchors.fill: parent; onClicked: search.forceActiveFocus() }

                Text {
                    id: searchIcon
                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                    text: "search"
                    font.family: Theme.iconFont
                    font.pixelSize: 20
                    color: Theme.primary
                }
                TextInput {
                    id: search
                    anchors { left: searchIcon.right; leftMargin: 8; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    clip: true
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    color: Theme.text
                    selectionColor: Theme.primary
                    selectedTextColor: Theme.onPrimary

                    // Arrows browse the strip. Enter searches if the text changed, otherwise applies
                    Keys.onPressed: e => {
                        if (e.key === Qt.Key_Escape) root.hide()
                        else if (e.key === Qt.Key_Tab) root.setSource((root.source + 1) % root.sources.length)
                        else if (e.key === Qt.Key_Left) strip.decrementCurrentIndex()
                        else if (e.key === Qt.Key_Right) strip.incrementCurrentIndex()
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) {
                            if (text.trim() !== root.query || web.count === 0) root.newSearch(text)
                            else root.apply()
                        }
                        else return
                        e.accepted = true
                    }

                    Text {
                        visible: !search.text
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search " + (root.live ? "MotionBGs" : "Wallhaven") + ", Enter to find"
                        font: search.font
                        color: Theme.textDim
                    }
                }
            }
        }

        // ---------- Big preview ----------
        ClippingRectangle {
            id: preview
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: parent.height * 0.10 }
            width: parent.width * 0.62
            height: width * 9 / 16
            radius: Theme.radius
            color: Theme.glassField
            border.width: 1
            border.color: Theme.glassBorder

            // Online: the small thumbnail shows until the full image is loaded
            Image {
                anchors.fill: parent
                source: root.webItem?.thumb ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            // Full images are heavy: load one only after the selection rests on it
            Timer {
                id: rest
                property string url: ""
                interval: 400
                onTriggered: url = root.webItem?.full ?? ""
            }
            Connections {
                target: root
                function onWebItemChanged() { rest.url = ""; rest.restart() }
            }

            Image {
                id: big
                anchors.fill: parent
                source: root.online ? rest.url
                    : strip.currentIndex >= 0 && strip.currentIndex < files.count ? "file://" + files.get(strip.currentIndex, "filePath") : ""
                sourceSize.width: 1600
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
            }

            // Live wallpapers: a short moving preview over the picture
            Loader {
                anchors.fill: parent
                active: root.live && root.open
                source: "LivePreview.qml"
                onLoaded: item.url = Qt.binding(() => rest.url ? (root.webItem?.video ?? "") : "")
            }

            MouseArea { anchors.fill: parent; onDoubleClicked: root.apply() }
        }

        // File name under the preview
        Text {
            anchors { horizontalCenter: preview.horizontalCenter; top: preview.bottom; topMargin: 14 }
            text: root.status ? root.status
                : root.online ? (root.webItem?.info ?? "")
                : strip.currentIndex >= 0 && strip.currentIndex < files.count ? files.get(strip.currentIndex, "fileBaseName") : ""
            font.family: Theme.font
            font.pixelSize: 15
            font.bold: true
            color: Theme.text
        }

        // ---------- Strip of cards ----------
        ListView {
            id: strip
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; bottomMargin: parent.height * 0.06 }
            height: 170
            orientation: ListView.Horizontal
            spacing: 18
            model: root.online ? web : files
            // Next page of online results when the end is near
            onCurrentIndexChanged: if (root.online && web.count > 0 && currentIndex >= web.count - 6) root.fetchPage()
            clip: false
            focus: false
            // Keep the selected card in the middle of the screen
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: width / 2 - 120
            preferredHighlightEnd: width / 2 + 120
            highlightMoveDuration: Theme.anim

            WheelHandler {
                onWheel: e => e.angleDelta.y > 0 || e.angleDelta.x > 0 ? strip.decrementCurrentIndex() : strip.incrementCurrentIndex()
            }

            delegate: Item {
                id: card
                required property int index
                required property var model
                readonly property string filePath: model.filePath ?? ""
                readonly property bool selected: ListView.isCurrentItem
                readonly property bool inUse: filePath === root.current

                width: 240
                height: strip.height

                ClippingRectangle {
                    id: thumb
                    anchors.centerIn: parent
                    width: 240
                    height: 135
                    radius: Theme.radiusInner
                    color: Theme.surfaceHigh
                    scale: card.selected ? 1.12 : (hover.hovered ? 1.04 : 0.94)
                    opacity: card.selected ? 1 : 0.7
                    Behavior on scale { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutBack } }
                    Behavior on opacity { NumberAnimation { duration: Theme.anim } }

                    Image {
                        anchors.fill: parent
                        source: card.model.thumb ?? (card.filePath ? "file://" + card.filePath : "")
                        sourceSize: Qt.size(480, 270)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }

                    // Accent frame on the selected card
                    Rectangle {
                        anchors.fill: parent
                        radius: thumb.radius
                        color: "transparent"
                        border.width: card.selected ? 3 : 1
                        border.color: card.selected ? Theme.primary : Qt.alpha(Theme.text, 0.15)
                        Behavior on border.color { ColorAnimation { duration: Theme.anim } }
                    }

                    // "Current" badge on the wallpaper in use
                    Rectangle {
                        visible: card.inUse
                        anchors { top: parent.top; left: parent.left; margins: 8 }
                        width: badge.implicitWidth + 14
                        height: 20
                        radius: 10
                        color: Theme.primary
                        Text {
                            id: badge
                            anchors.centerIn: parent
                            text: "Current"
                            font.family: Theme.font
                            font.pixelSize: 10
                            font.bold: true
                            color: Theme.onPrimary
                        }
                    }
                }

                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler {
                    onTapped: strip.currentIndex = card.index
                    onDoubleTapped: { strip.currentIndex = card.index; root.apply() }
                }
            }
        }
    }
}
