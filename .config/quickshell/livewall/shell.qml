// Live wallpaper player: a muted looping video above the still wallpaper.
// A separate Quickshell process, so a video problem can never take the bar down.
// Started and stopped by ~/.config/hypr/Scripts/set-wall.sh (video path in LIVE_WALL).
import QtQuick
import QtMultimedia
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

ShellRoot {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.namespace: "quickshell-livewall"
            mask: Region {}          // clicks pass through
            color: "transparent"

            // Nobody sees the wallpaper: stop decoding
            readonly property bool covered: Hyprland.monitorFor(screen)?.activeWorkspace?.hasFullscreen ?? false
            readonly property bool playing: !covered && !idle.isIdle
            onPlayingChanged: playing ? player.play() : player.pause()

            IdleMonitor { id: idle; timeout: 900 }   // same as the screen lock in hypridle.conf

            MediaPlayer {
                id: player
                source: "file://" + Quickshell.env("LIVE_WALL")
                loops: MediaPlayer.Infinite
                videoOutput: output
                onErrorOccurred: (error, text) => { console.warn("live wallpaper:", text); Qt.quit() }
                Component.onCompleted: play()
            }

            VideoOutput {
                id: output
                anchors.fill: parent
                fillMode: VideoOutput.PreserveAspectCrop
                opacity: 0
                Behavior on opacity { NumberAnimation { duration: 600 } }
            }
            // Wait for the transition of the still wallpaper, then fade in
            Timer { running: true; interval: 1700; onTriggered: output.opacity = 1 }
        }
    }
}
