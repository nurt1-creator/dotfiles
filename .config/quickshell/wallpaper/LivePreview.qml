// Muted looping preview of a live wallpaper. In its own file, so that
// QtMultimedia is loaded only while the Live tab is open.
import QtQuick
import QtMultimedia

VideoOutput {
    id: out
    property string url: ""
    fillMode: VideoOutput.PreserveAspectCrop
    opacity: url && player.position > 0 ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 180 } }

    MediaPlayer {
        id: player
        source: out.url
        loops: MediaPlayer.Infinite
        videoOutput: out
        onSourceChanged: if (out.url) play()
    }
}
