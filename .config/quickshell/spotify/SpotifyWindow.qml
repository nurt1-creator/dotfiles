// Spotify window (Super + G, or "Spotify" in the app launcher). A normal window:
// it can be moved, tiled and left open. Music keeps playing when it is closed.
// Keys: ↑ ↓ select, Enter play / open, Backspace back, / search, Space play/pause,
// ← → seek 10 s, , . previous/next, S shuffle, R repeat, F like, Q add to queue, Esc close.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../bar"
import "../music"

FloatingWindow {
    id: root
    title: "Spotify"
    visible: false
    color: Theme.glass
    implicitWidth: 1040
    implicitHeight: 680
    minimumSize: Qt.size(640, 420)

    // ---------- Open and close ----------
    function show() {
        visible = true
        Spotify.reconnect()
        Spotify.checkLiked()
        if (playlists.count === 0) loadPlaylists()
        if (!view.kind) open({ kind: "liked", name: "Liked Songs", icon: "favorite" })
        keys.forceActiveFocus()
    }
    IpcHandler {
        target: "spotify"
        // Hides the window only when it is in use; otherwise brings it to this workspace
        function toggle(): void {
            const focused = root.visible && keys.Window.active
            root.visible = false
            if (!focused) root.show()
        }
        // Not "show": `qs ipc call spotify show` is taken for the `qs ipc show` command
        function open(): void {
            root.visible = false
            root.show()
        }
    }
    Connections {
        target: Spotify
        enabled: root.visible
        function onTrackChanged() { Spotify.checkLiked() }
        function onUpcomingChanged() { if (root.view.kind === "queue") root.fillQueue() }
    }

    // ---------- What the main list shows ----------
    // kind: liked, queue, search, playlist, album, artist
    property var view: ({ kind: "" })
    property var history: []
    property string searchType: "track"
    property string nextPage: ""        // API path of the next page
    property int total: 0
    property bool loading: false
    property int request: 0             // replies to older requests are dropped

    ListModel { id: playlists }
    ListModel { id: items }

    function open(next, isBack) {
        if (view.kind && !isBack) history = history.concat([view]).slice(-30)
        view = next
        request++
        loading = false
        nextPage = ""
        total = 0
        items.clear()
        const id = (next.uri ?? "").split(":").pop()
        switch (next.kind) {
        case "queue": fillQueue(); return
        case "liked": nextPage = "/me/tracks?limit=50"; break
        case "playlist": nextPage = "/playlists/" + id + "/items?limit=50"; break
        case "album": nextPage = "/albums/" + id + "/tracks?limit=50"; break
        case "artist": nextPage = "/artists/" + id + "/albums?limit=10"; break
        case "search": nextPage = "/search?limit=10&type=" + searchType + "&q=" + encodeURIComponent(next.query); break
        }
        load()
    }
    function back() {
        if (!history.length) return
        const previous = history[history.length - 1]
        history = history.slice(0, -1)
        open(previous, true)
    }
    function find(text) {
        if (!text.trim()) return
        const isBack = view.kind === "search"      // a new search replaces the old one
        open({ kind: "search", name: text.trim(), query: text.trim(), icon: "search" }, isBack)
        keys.forceActiveFocus()
    }

    function load() {
        if (loading || !nextPage) return
        loading = true
        const id = request
        Spotify.api("GET", nextPage, null, reply => {
            if (id !== request) return
            loading = false
            const page = view.kind === "search" ? reply[searchType + "s"] : reply
            total = page.total
            nextPage = page.next ? page.next.replace(/^https:\/\/api\.spotify\.com\/v1/, "") : ""
            for (const entry of page.items) {
                // Playlists wrap tracks in "item", liked songs in "track"; both can be null
                const it = entry && ("item" in entry ? entry.item : "track" in entry && entry.track?.uri ? entry.track : entry)
                if (it?.uri) items.append(row(it))
            }
            if (list.currentIndex < 0 && items.count) list.currentIndex = 0
            // Liked songs are played as a list of tracks, so have a good part of it
            if (view.kind === "liked" && items.count < 200) load()
        })
    }
    function image(images, small) {
        if (!images?.length) return ""
        return (small ? images[images.length - 1] : images[0]).url
    }
    function row(it) {
        const artists = (it.artists ?? []).map(a => a.name).join(", ")
        return {
            kind: it.type === "episode" ? "track" : it.type,
            uri: it.uri,
            name: it.name,
            sub: it.type === "playlist" ? "Playlist · " + (it.owner?.display_name ?? "")
                : it.type === "artist" ? "Artist"
                : it.type === "album" ? [it.release_date?.slice(0, 4), artists].filter(Boolean).join(" · ") : artists,
            album: it.album?.name ?? (view.kind === "album" ? view.name : ""),
            image: image(it.album?.images ?? it.images, true) || (view.kind === "album" ? view.image ?? "" : ""),
            large: image(it.images, false),
            duration: it.duration_ms ?? 0
        }
    }
    function fillQueue() {
        items.clear()
        for (const t of Spotify.upcoming)
            items.append({ kind: "track", uri: t.uri, name: t.name, sub: t.artists, album: t.album, image: t.cover, large: "", duration: t.duration })
        total = items.count
    }
    function loadPlaylists() {
        const next = path => Spotify.api("GET", path, null, reply => {
            for (const p of reply.items)
                if (p) playlists.append({ uri: p.uri, name: p.name, image: image(p.images, true), large: image(p.images, false) })
            if (reply.next && playlists.count < 200) next(reply.next.replace(/^https:\/\/api\.spotify\.com\/v1/, ""))
        })
        playlists.clear()
        next("/me/playlists?limit=50")
    }

    // ---------- Playing ----------
    function trackUris() {
        const uris = []
        for (let i = 0; i < items.count; i++) uris.push(items.get(i).uri)
        return uris
    }
    function activate(index) {
        const it = items.get(index)
        if (!it) return
        if (it.kind !== "track") open({ kind: it.kind, uri: it.uri, name: it.name, image: it.large })
        else if (view.kind === "queue") Spotify.skipTo(index)
        else if (view.kind === "playlist" || view.kind === "album") Spotify.playContext(view.uri, it.uri)
        else Spotify.playTracks(trackUris(), index)
    }
    readonly property bool playable: ["playlist", "album", "artist"].includes(view.kind) || (view.kind === "liked" && items.count > 0)
    function playAll() {
        if (view.kind === "liked") Spotify.playTracks(trackUris(), 0)
        else Spotify.playContext(view.uri)
    }

    // ---------- Keyboard ----------
    FocusScope {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: e => {
            const typing = search.activeFocus
            // Letters by position, so they also work with the Russian layout
            const letter = e.modifiers & (Qt.ControlModifier | Qt.AltModifier) || typing ? 0 : e.nativeScanCode
            if (e.key === Qt.Key_Escape) { if (typing) keys.leaveSearch(); else root.visible = false }
            else if (e.key === Qt.Key_Down) { if (typing) keys.leaveSearch(); else list.incrementCurrentIndex() }
            else if (e.key === Qt.Key_Up) list.decrementCurrentIndex()
            else if (typing) return
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) root.activate(list.currentIndex)
            else if (e.key === Qt.Key_Backspace) root.back()
            else if (e.key === Qt.Key_Space) Spotify.toggle()
            else if (e.key === Qt.Key_Left) Spotify.seek(Spotify.position - 10000)
            else if (e.key === Qt.Key_Right) Spotify.seek(Spotify.position + 10000)
            else if (letter === 61) { search.forceActiveFocus(); search.selectAll() }   // /
            else if (letter === 59) Spotify.previous()                                  // ,
            else if (letter === 60) Spotify.next()                                      // .
            else if (letter === 39) Spotify.toggleShuffle()                             // S
            else if (letter === 27) Spotify.cycleRepeat()                               // R
            else if (letter === 41) Spotify.toggleLike()                                // F
            else if (letter === 24) {                                                   // Q
                const it = items.get(list.currentIndex)
                if (it?.kind === "track") Spotify.addToQueue(it.uri)
            }
            else return
            e.accepted = true
        }
        function leaveSearch() { list.forceActiveFocus() }

        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 14

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                // ---------- Left column ----------
                ColumnLayout {
                    Layout.preferredWidth: 230
                    Layout.maximumWidth: 230
                    Layout.fillHeight: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 6
                        implicitHeight: 40
                        radius: Theme.radiusInner
                        color: Theme.glassField
                        border.width: 1
                        border.color: search.activeFocus ? Theme.primary : Theme.glassBorder
                        Text {
                            id: searchIcon
                            anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter }
                            text: "search"
                            font.family: Theme.iconFont; font.pixelSize: 20
                            color: Theme.primary
                        }
                        TextInput {
                            id: search
                            anchors { left: searchIcon.right; right: parent.right; margins: 8; verticalCenter: parent.verticalCenter }
                            clip: true
                            font.family: Theme.font; font.pixelSize: 12
                            color: Theme.text
                            selectionColor: Theme.primary
                            selectedTextColor: Theme.onPrimary
                            onAccepted: { root.find(text); keys.leaveSearch() }
                            Text {
                                visible: !search.text
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Search"
                                font: search.font
                                color: Theme.textDim
                            }
                        }
                        TapHandler { onTapped: search.forceActiveFocus() }
                    }

                    SideRow {
                        Layout.fillWidth: true
                        title: "Liked Songs"; icon: "favorite"
                        active: root.view.kind === "liked"
                        onClicked: root.open({ kind: "liked", name: title, icon: icon })
                    }
                    SideRow {
                        Layout.fillWidth: true
                        title: "Queue"; icon: "playlist_play"
                        active: root.view.kind === "queue"
                        onClicked: root.open({ kind: "queue", name: title, icon: icon })
                    }
                    Rectangle { Layout.fillWidth: true; Layout.margins: 6; implicitHeight: 1; color: Theme.outlineVariant }

                    ListView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 4
                        boundsBehavior: Flickable.StopAtBounds
                        model: playlists
                        delegate: SideRow {
                            required property var model
                            title: model.name
                            image: model.image
                            active: root.view.uri === model.uri
                            onClicked: root.open({ kind: "playlist", uri: model.uri, name: model.name, image: model.large })
                        }
                    }
                }

                Rectangle { Layout.fillHeight: true; implicitWidth: 1; color: Theme.outlineVariant }

                // ---------- Main list ----------
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 14

                        ControlButton {
                            icon: "arrow_back"
                            visible: root.history.length > 0
                            onClicked: root.back()
                        }
                        Cover { size: 72; source: root.view.image ?? ""; icon: root.view.icon ?? "album" }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            Text {
                                Layout.fillWidth: true
                                text: root.view.name ?? ""
                                textFormat: Text.PlainText
                                font.family: Theme.font; font.pixelSize: 20; font.bold: true
                                color: Theme.text
                                elide: Text.ElideRight
                            }
                            Text {
                                visible: root.view.kind !== "search"
                                text: root.view.kind === "artist" ? root.total + " releases"
                                    : root.view.kind === "queue" ? "Next up" : root.total + " tracks"
                                font.family: Theme.font; font.pixelSize: 12
                                color: Theme.textDim
                            }
                            // What to search for
                            Row {
                                visible: root.view.kind === "search"
                                spacing: 6
                                Repeater {
                                    model: [["track", "Tracks"], ["album", "Albums"], ["artist", "Artists"], ["playlist", "Playlists"]]
                                    Rectangle {
                                        id: chip
                                        required property var modelData
                                        readonly property bool active: root.searchType === modelData[0]
                                        width: chipText.implicitWidth + 20; height: 26
                                        radius: 8
                                        color: active ? Theme.primary : Theme.glassField
                                        Text {
                                            id: chipText
                                            anchors.centerIn: parent
                                            text: chip.modelData[1]
                                            font.family: Theme.font; font.pixelSize: 11; font.bold: true
                                            color: chip.active ? Theme.onPrimary : Theme.textDim
                                        }
                                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                                        TapHandler { onTapped: { root.searchType = chip.modelData[0]; root.open(root.view, true) } }
                                    }
                                }
                            }
                        }
                        ControlButton {
                            icon: "play_arrow"
                            big: true
                            visible: root.playable
                            onClicked: root.playAll()
                        }
                    }

                    ListView {
                        id: list
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 2
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 120
                        model: items
                        onContentYChanged: if (contentHeight - contentY - height < 600) root.load()
                        onCurrentIndexChanged: if (currentIndex > count - 8) root.load()
                        delegate: TrackRow {
                            width: list.width
                            selected: ListView.isCurrentItem
                            onPicked: { list.currentIndex = index; list.forceActiveFocus() }
                            onActivated: root.activate(index)
                        }

                        Text {
                            anchors.centerIn: parent
                            width: parent.width - 40
                            visible: list.count === 0
                            horizontalAlignment: Text.AlignHCenter
                            wrapMode: Text.Wrap
                            text: Spotify.error ? "" : root.loading ? "Loading…"
                                : root.view.kind === "queue" ? "The queue fills when something plays here" : "Nothing here"
                            font.family: Theme.font; font.pixelSize: 13
                            color: Theme.textDim
                        }
                    }

                    // Problems, in one line
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: !Spotify.signedIn ? "Not signed in. Run: spotify-auth.py login CLIENT_ID"
                            : Spotify.error ? Spotify.error
                            : !Spotify.connected ? "Soloist is not running (systemctl --user status soloist)" : ""
                        textFormat: Text.PlainText
                        font.family: Theme.font; font.pixelSize: 12
                        color: Theme.error
                        elide: Text.ElideRight
                    }
                }
            }

            // ---------- Player ----------
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 76
                radius: Theme.radiusInner
                color: Theme.glassField

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 16 }
                    spacing: 16

                    RowLayout {
                        Layout.preferredWidth: 1
                        Layout.fillWidth: true
                        spacing: 12
                        Cover { size: 56; source: Spotify.track?.cover ?? "" }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: Spotify.track?.name ?? "Nothing is playing"
                                textFormat: Text.PlainText
                                font.family: Theme.font; font.pixelSize: 13; font.bold: true
                                color: Theme.text
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: Spotify.track?.artists ?? ""
                                textFormat: Text.PlainText
                                font.family: Theme.font; font.pixelSize: 11
                                color: Theme.textDim
                                elide: Text.ElideRight
                            }
                        }
                        ControlButton {
                            icon: Spotify.currentLiked ? "heart_check" : "favorite"
                            active: Spotify.currentLiked
                            enabled: !!Spotify.track
                            onClicked: Spotify.toggleLike()
                        }
                    }

                    ColumnLayout {
                        Layout.preferredWidth: 1.4
                        Layout.fillWidth: true
                        spacing: 0
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 6
                            ControlButton { icon: "shuffle"; active: Spotify.shuffle; onClicked: Spotify.toggleShuffle() }
                            ControlButton { icon: "skip_previous"; onClicked: Spotify.previous() }
                            ControlButton { icon: Spotify.playing ? "pause" : "play_arrow"; big: true; implicitHeight: 36; onClicked: Spotify.toggle() }
                            ControlButton { icon: "skip_next"; onClicked: Spotify.next() }
                            ControlButton {
                                icon: Spotify.repeat === "track" ? "repeat_one" : "repeat"
                                active: Spotify.repeat !== "off"
                                onClicked: Spotify.cycleRepeat()
                            }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            Text {
                                text: root.time(progress.shown * Spotify.duration)
                                font.family: Theme.font; font.pixelSize: 10
                                color: Theme.textDim
                            }
                            Slide {
                                id: progress
                                Layout.fillWidth: true
                                value: Spotify.duration ? Spotify.position / Spotify.duration : 0
                                onReleased: v => Spotify.seek(v * Spotify.duration)
                            }
                            Text {
                                text: root.time(Spotify.duration)
                                font.family: Theme.font; font.pixelSize: 10
                                color: Theme.textDim
                            }
                        }
                    }

                    RowLayout {
                        Layout.preferredWidth: 0.6
                        Layout.fillWidth: true
                        spacing: 8
                        Text {
                            text: Spotify.volume === 0 ? "volume_off" : Spotify.volume < 50 ? "volume_down" : "volume_up"
                            font.family: Theme.iconFont; font.pixelSize: 20
                            color: Theme.textDim
                        }
                        Slide {
                            Layout.fillWidth: true
                            value: Spotify.volume / 100
                            onMoved: v => Spotify.setVolume(v * 100)
                            WheelHandler { onWheel: e => Spotify.setVolume(Spotify.volume + (e.angleDelta.y > 0 ? 5 : -5)) }
                        }
                    }
                }
            }
        }
    }
    function time(ms) {
        const s = Math.floor(ms / 1000)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }
}
