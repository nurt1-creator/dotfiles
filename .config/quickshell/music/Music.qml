// Music widget (Super + M): a glass card that slides out from under the bar.
// Works with any MPRIS player (browser, mpv, ...) and with the Spotify window's player.
// Keys: Space play/pause, ← → seek 10 s, , . previous/next, Tab next player, Esc close.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Widgets
import "../bar"
import "../spotify"

PanelWindow {
    id: root
    property bool open: false

    // ---------- Player selection ----------
    readonly property var players: Spotify.hasPlayer ? [Spotify.player, ...Mpris.players.values] : Mpris.players.values
    property string pinned: ""    // dbusName chosen with Tab / the arrows
    readonly property var player: {
        const list = players
        if (!list.length) return null
        return list.find(p => p.dbusName === pinned)
            ?? list.find(p => p.isPlaying)
            ?? list[0]
    }
    function cyclePlayer(step) {
        const list = players
        if (list.length < 2) return
        const i = list.indexOf(player)
        pinned = list[(i + step + list.length) % list.length].dbusName
    }

    function fmt(s) {
        if (!isFinite(s) || s < 0) return "0:00"
        s = Math.floor(s)
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, sec = s % 60
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(sec).padStart(2, "0")
    }
    function seekBy(sec) {
        if (player?.canSeek) seekTo(Math.max(0, Math.min(player.length, player.position + sec)))
    }
    function seekTo(sec) {
        if (player.seekTo) player.seekTo(sec)     // Spotify.player
        else player.position = sec
    }

    function toggle() { open = !open; if (open) { pinned = ""; card.forceActiveFocus() } }

    IpcHandler {
        target: "music"
        function toggle(): void { root.toggle() }
    }

    // MPRIS doesn't push the playhead position: ask for it while visible
    Timer {
        running: root.open && (root.player?.isPlaying ?? false)
        interval: 500; repeat: true
        onTriggered: root.player.positionChanged()
    }

    // ---------- Fullscreen overlay, card right under the bar ----------
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-music"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    visible: open || card.opacity > 0
    mask: Region { item: root.open ? catcher : null }

    MouseArea { id: catcher; anchors.fill: parent; onClicked: root.open = false }

    Rectangle {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.open ? Theme.marginTop + Theme.pillHeight + 8 : -height
        Behavior on y { NumberAnimation { duration: 320; easing.type: root.open ? Easing.OutBack : Easing.InCubic } }
        opacity: root.open ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 220 } }

        width: 440
        height: content.implicitHeight + 28
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder
        clip: true
        focus: root.open

        Keys.onPressed: e => {
            const p = root.player
            switch (e.key) {
            case Qt.Key_Escape: root.open = false; break
            case Qt.Key_Space: if (p?.canTogglePlaying) p.togglePlaying(); break
            case Qt.Key_Left: root.seekBy(-10); break
            case Qt.Key_Right: root.seekBy(10); break
            case Qt.Key_Comma: if (p?.canGoPrevious) p.previous(); break
            case Qt.Key_Period: if (p?.canGoNext) p.next(); break
            case Qt.Key_Tab: root.cyclePlayer(1); break
            default: return
            }
            e.accepted = true
        }

        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        // Faint cover behind the glass, tints the card with the album
        Image {
            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            opacity: 0.07
            asynchronous: true
        }

        ColumnLayout {
            id: content
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 14

            // ---------- Nothing playing ----------
            RowLayout {
                visible: !root.player
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 10; Layout.bottomMargin: 10
                spacing: 10
                Text {
                    text: "music_off"
                    font.family: Theme.iconFont; font.pixelSize: 22
                    color: Theme.textDim
                }
                Text {
                    text: "Nothing is playing"
                    font.family: Theme.font; font.pixelSize: 13; font.bold: true
                    color: Theme.textDim
                }
            }

            // ---------- Cover + track info ----------
            RowLayout {
                visible: !!root.player
                Layout.fillWidth: true
                spacing: 14

                ClippingRectangle {
                    id: cover
                    implicitWidth: 96; implicitHeight: 96
                    radius: Theme.radiusInner
                    color: Theme.glassField

                    Text {
                        anchors.centerIn: parent
                        visible: art.status !== Image.Ready
                        text: "music_note"
                        font.family: Theme.iconFont; font.pixelSize: 40
                        color: Theme.primary
                    }
                    Image {
                        id: art
                        anchors.fill: parent
                        source: root.player?.trackArtUrl ?? ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: status === Image.Ready ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    // Player name, with arrows when there are several
                    RowLayout {
                        spacing: 4
                        Layout.bottomMargin: 4
                        Rectangle {
                            implicitWidth: playerName.implicitWidth + 16
                            implicitHeight: 22
                            radius: 6
                            color: Theme.glassSelected
                            Text {
                                id: playerName
                                anchors.centerIn: parent
                                text: root.player?.identity ?? ""
                                font.family: Theme.font; font.pixelSize: 10; font.bold: true
                                color: Theme.primary
                            }
                        }
                        SmallButton { visible: root.players.length > 1; icon: "chevron_left"; onClicked: root.cyclePlayer(-1) }
                        SmallButton { visible: root.players.length > 1; icon: "chevron_right"; onClicked: root.cyclePlayer(1) }
                    }
                    Text {
                        Layout.fillWidth: true
                        text: root.player?.trackTitle || "Unknown track"
                        font.family: Theme.font; font.pixelSize: 15; font.bold: true
                        color: Theme.text
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.player?.trackArtist ?? ""
                        font.family: Theme.font; font.pixelSize: 12
                        color: Theme.textDim
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: root.player?.trackAlbum ?? ""
                        font.family: Theme.font; font.pixelSize: 11
                        color: Qt.alpha(Theme.textDim, 0.7)
                        elide: Text.ElideRight
                    }
                }
            }

            // ---------- Progress (click or drag to seek) ----------
            ColumnLayout {
                visible: !!root.player && (root.player?.lengthSupported ?? false) && root.player.length > 0
                Layout.fillWidth: true
                spacing: 6

                Item {
                    id: bar
                    Layout.fillWidth: true
                    implicitHeight: 14
                    readonly property real frac: drag.pressed ? drag.frac
                        : Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1))

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width; height: 4; radius: 2
                        color: Theme.glassField
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * bar.frac; height: 4; radius: 2
                        color: Theme.primary
                    }
                    Rectangle {
                        x: parent.width * bar.frac - width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: drag.containsMouse || drag.pressed ? 12 : 8
                        height: width; radius: width / 2
                        color: Theme.primary
                        Behavior on width { NumberAnimation { duration: 120 } }
                    }
                    MouseArea {
                        id: drag
                        anchors.fill: parent
                        enabled: root.player?.canSeek ?? false
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        property real frac: 0
                        function at(x) { return Math.max(0, Math.min(1, x / width)) }
                        onPressed: e => frac = at(e.x)
                        onPositionChanged: e => { if (pressed) frac = at(e.x) }
                        onReleased: root.seekTo(frac * root.player.length)
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.fmt(bar.frac * (root.player?.length ?? 0))
                        font.family: Theme.font; font.pixelSize: 10; font.bold: true
                        color: Theme.textDim
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.fmt(root.player?.length ?? 0)
                        font.family: Theme.font; font.pixelSize: 10; font.bold: true
                        color: Theme.textDim
                    }
                }
            }

            // ---------- Controls ----------
            RowLayout {
                visible: !!root.player
                Layout.alignment: Qt.AlignHCenter
                Layout.bottomMargin: 2
                spacing: 10

                ControlButton {
                    icon: "shuffle"
                    visible: root.player?.shuffleSupported ?? false
                    active: root.player?.shuffle ?? false
                    onClicked: root.player.toggleShuffle ? root.player.toggleShuffle() : root.player.shuffle = !root.player.shuffle
                }
                ControlButton { icon: "replay_10"; enabled: root.player?.canSeek ?? false; onClicked: root.seekBy(-10) }
                ControlButton { icon: "skip_previous"; enabled: root.player?.canGoPrevious ?? false; onClicked: root.player.previous() }
                ControlButton {
                    icon: root.player?.isPlaying ? "pause" : "play_arrow"
                    big: true
                    enabled: root.player?.canTogglePlaying ?? false
                    onClicked: root.player.togglePlaying()
                }
                ControlButton { icon: "skip_next"; enabled: root.player?.canGoNext ?? false; onClicked: root.player.next() }
                ControlButton { icon: "forward_10"; enabled: root.player?.canSeek ?? false; onClicked: root.seekBy(10) }
                ControlButton {
                    icon: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                    visible: root.player?.loopSupported ?? false
                    active: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
                    onClicked: if (root.player.cycleLoop) root.player.cycleLoop()
                        else root.player.loopState = root.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist
                        : root.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
                }
            }
        }
    }
}
