// Wallpaper picker (Super+I -> `qs ipc call wallpaper toggle`).
// Big preview of the selected wallpaper + a strip of rounded cards at the bottom.
// Two sources: local images and Wallhaven (wallhaven.cc, SFW only, no API key).
// A Wallhaven image is downloaded into the local folder as online-<id> when it is
// applied; set-wall.sh deletes it once another wallpaper is set.
// Left/Right or wheel: browse · Enter or double click: apply · Tab: switch source
// Wallhaven: type and press Enter to search · Esc or click outside: close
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

    // ---------- Wallhaven ----------
    property bool online: false          // false: local folder, true: Wallhaven
    property string query: ""            // last search; empty = top of the month
    property int page: 0
    property int lastPage: 1
    property int request: 0              // number of the newest request, older replies are dropped
    property bool loading: false
    property string status: ""           // message shown instead of the file name

    // Selected Wallhaven image, or null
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
    function setSource(web_) {
        if (online === web_ || download.running) return
        online = web_
        status = ""
        grabFocus()
        if (!online) currentProc.running = true
        else if (web.count === 0) newSearch(search.text)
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
            download.command = ["sh", "-c",
                // Killed with TERM when the picker closes: stop curl and leave no partial file
                '[ -s "$2" ] && exit 0; mkdir -p "${2%/*}"; '
                + 'trap \'kill $p; rm -f "$2.part"; exit 1\' TERM; '
                + 'curl -fsSL --proto "=https" --connect-timeout 10 --max-time 120 -o "$2.part" "$1" & p=$!; '
                + 'wait $p && mv "$2.part" "$2" || { rm -f "$2.part"; exit 1; }',
                "sh", webItem.full, webItem.filePath]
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
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || id !== root.request) return
            root.loading = false
            if (xhr.status !== 200) {
                root.status = xhr.status === 429 ? "Too many requests, try again in a minute"
                    : xhr.status === 0 ? "No connection to Wallhaven" : "Wallhaven error " + xhr.status
                return
            }
            let reply
            try { reply = JSON.parse(xhr.responseText) } catch (e) { root.status = "Wallhaven sent a bad reply"; return }
            const first = web.count === 0
            root.page = reply.meta.current_page
            root.lastPage = reply.meta.last_page
            for (const w of reply.data) {
                // The id becomes a file name: accept only what Wallhaven really uses
                if (!/^[a-z0-9]+$/i.test(w.id) || !w.path.startsWith("https://w.wallhaven.cc/")) continue
                const ext = w.file_type === "image/png" ? "png" : "jpg"
                web.append({
                    filePath: root.folder + "/online-" + w.id + "." + ext,
                    full: w.path, thumb: w.thumbs.large,
                    info: w.resolution + "  ·  " + (w.file_size / 1048576).toFixed(1) + " MB"
                })
            }
            if (first && web.count > 0 && root.online) strip.currentIndex = 0
            root.status = web.count === 0 ? "Nothing found" : ""
        }
        xhr.open("GET", "https://wallhaven.cc/api/v1/search?categories=110&purity=100&atleast=1920x1080&ratios=16x9"
            + (query ? "&sorting=relevance&q=" + encodeURIComponent(query) : "&sorting=toplist&topRange=1M")
            + "&page=" + (page + 1))
        xhr.send()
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
        // Open the picker with Wallhaven results
        function search(text: string): void {
            if (!root.open) root.show()
            search.text = text
            if (root.online) root.newSearch(text)
            else { web.clear(); root.setSource(true) }
        }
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
            else if (e.key === Qt.Key_Tab) root.setSource(!root.online)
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
                        model: ["Local", "Wallhaven"]
                        Rectangle {
                            id: tab
                            required property int index
                            required property string modelData
                            readonly property bool active: root.online === (index === 1)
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
                            MouseArea { anchors.fill: parent; onClicked: root.setSource(tab.index === 1) }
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
                        else if (e.key === Qt.Key_Tab) root.setSource(false)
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
                        text: "Search Wallhaven, Enter to find"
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

            // Wallhaven: the small thumbnail shows until the full image is loaded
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
            // Next page of Wallhaven results when the end is near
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
