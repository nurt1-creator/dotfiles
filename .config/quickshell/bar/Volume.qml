// Volume. Click: quick settings, right click: mute, middle click: pavucontrol,
// scroll: +/-5%.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Module {
    id: root
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property int vol: Math.round((sink?.audio?.volume ?? 0) * 100)
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/Scripts/volume.sh"

    PwObjectTracker { objects: [root.sink] }

    icon: muted ? "volume_off" : vol === 0 ? "volume_mute" : vol < 50 ? "volume_down" : "volume_up"
    iconColor: muted ? Theme.outline : Theme.primary
    text: muted ? "" : vol + "%"

    onClicked: Quickshell.execDetached(["qs", "ipc", "call", "quicksettings", "toggle"])
    onRightClicked: if (sink?.audio) sink.audio.muted = !sink.audio.muted
    onMiddleClicked: Quickshell.execDetached(["pavucontrol"])
    onScrolledUp: Quickshell.execDetached([script, "up"])
    onScrolledDown: Quickshell.execDetached([script, "down"])
}
