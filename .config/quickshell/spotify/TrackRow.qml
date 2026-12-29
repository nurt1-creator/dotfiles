// Row in the main list: a track, or an album / artist / playlist in search results
import QtQuick
import QtQuick.Layouts
import "../bar"
import "../music"

Rectangle {
    id: root
    required property int index
    required property var model
    property bool selected: false
    readonly property bool isTrack: model.kind === "track"
    readonly property bool current: isTrack && model.uri === Spotify.track?.uri
    signal picked()        // click
    signal activated()     // double click

    height: 54
    radius: Theme.radiusInner
    color: selected ? Theme.glassSelected : hover.hovered ? Qt.alpha(Theme.glassSelected, 0.1) : "transparent"

    function time(ms) {
        const s = Math.round(ms / 1000)
        return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0")
    }

    RowLayout {
        anchors { fill: parent; leftMargin: 8; rightMargin: 14 }
        spacing: 12

        Cover {
            size: 40
            source: root.model.image
            icon: ({ track: "music_note", album: "album", artist: "person", playlist: "queue_music" })[root.model.kind]
            Rectangle {
                anchors.fill: parent
                visible: root.current
                color: Qt.alpha(Theme.surface, 0.6)
                Text {
                    anchors.centerIn: parent
                    text: Spotify.playing ? "graphic_eq" : "pause"
                    font.family: Theme.iconFont; font.pixelSize: 22
                    color: Theme.primary
                }
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 3
            spacing: 2
            Text {
                Layout.fillWidth: true
                text: root.model.name
                textFormat: Text.PlainText
                font.family: Theme.font; font.pixelSize: 13; font.bold: true
                color: root.current ? Theme.primary : Theme.text
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.model.sub
                textFormat: Text.PlainText
                font.family: Theme.font; font.pixelSize: 11
                color: Theme.textDim
                elide: Text.ElideRight
            }
        }
        Text {
            Layout.fillWidth: true
            Layout.preferredWidth: 2
            visible: root.isTrack && root.width > 560
            text: root.model.album
            textFormat: Text.PlainText
            font.family: Theme.font; font.pixelSize: 11
            color: Theme.textDim
            elide: Text.ElideRight
        }
        SmallButton {
            visible: root.isTrack
            opacity: hover.hovered || root.selected ? 1 : 0
            icon: "playlist_add"
            onClicked: Spotify.addToQueue(root.model.uri)
        }
        Text {
            Layout.preferredWidth: 38
            horizontalAlignment: Text.AlignRight
            text: root.isTrack ? root.time(root.model.duration) : "›"
            font.family: Theme.font; font.pixelSize: 11
            color: Theme.textDim
        }
    }
    HoverHandler { id: hover }
    TapHandler {
        onTapped: root.picked()
        onDoubleTapped: root.activated()
    }
}
