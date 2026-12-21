// Privacy indicator: appears in the bar while something records the
// microphone or captures the screen. Hover shows which apps.
//   microphone - PipeWire audio input streams (Stream/Input/Audio)
//   screen     - xdg-desktop-portal screencast nodes (OBS, Discord, browsers)
//                or a running wlroots recorder (wf-recorder, wl-screenrec, ...)
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Item {
    id: root

    readonly property var nodes: Pipewire.nodes.values
    // Audio input streams = apps listening to a microphone. The media class
    // needs the node properties, so all streams are tracked (they are few).
    readonly property var streams: nodes.filter(n => n.isStream)
    // Streams that capture an output (stream.capture.sink) record desktop sound,
    // not the microphone: screen recorders, visualizers.
    readonly property var micStreams: streams.filter(n => {
        const p = n.properties ?? {}
        return p["media.class"] === "Stream/Input/Audio" && String(p["stream.capture.sink"]) !== "true"
    })
    // Screencast streams created by xdg-desktop-portal-hyprland
    readonly property var screenNodes: nodes.filter(n => (n.type & PwNodeType.Video) && (n.name ?? "").startsWith("xdph"))
    property string recorder: ""      // name of a running wlroots recorder

    readonly property bool mic: micStreams.length > 0
    readonly property bool screen: screenNodes.length > 0 || recorder !== ""
    readonly property bool active: mic || screen

    PwObjectTracker { objects: root.streams }

    function appName(n) {
        const p = n.properties ?? {}
        return p["application.name"] || p["node.name"] || n.nickname || n.name || "Unknown"
    }
    readonly property string details: {
        const lines = []
        if (mic) lines.push("Microphone: " + [...new Set(micStreams.map(appName))].join(", "))
        if (screen) lines.push("Screen: " + (recorder || "shared via portal"))
        return lines.join("\n")
    }

    Process {
        id: rec
        command: ["sh", "-c", "pgrep -x -l 'wf-recorder|wl-screenrec|gpu-screen-reco|wl-recorder' | head -1 | cut -d' ' -f2"]
        stdout: StdioCollector { onStreamFinished: root.recorder = text.trim() }
    }
    Timer { interval: 3000; running: true; repeat: true; triggeredOnStart: true; onTriggered: rec.running = true }

    // Collapses to nothing when idle
    implicitWidth: active ? row.implicitWidth + Theme.pad * 2 : 0
    implicitHeight: 30
    clip: true
    Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: Theme.radiusInner
        color: Theme.error
        opacity: hover.hovered ? 0.22 : 0.14
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 4

        // Pulsing dot
        Rectangle {
            implicitWidth: 7; implicitHeight: 7; radius: 3.5
            color: Theme.error
            SequentialAnimation on opacity {
                running: root.active
                loops: Animation.Infinite
                NumberAnimation { to: 0.3; duration: 700; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
            }
        }
        Text {
            visible: root.mic
            text: "mic"
            font.family: Theme.iconFont; font.pixelSize: Theme.iconSize
            color: Theme.error
        }
        Text {
            visible: root.screen
            text: "screen_record"
            font.family: Theme.iconFont; font.pixelSize: Theme.iconSize
            color: Theme.error
        }
    }

    HoverHandler { id: hover }

    // Which apps, on hover
    PopupWindow {
        anchor.item: root
        anchor.rect.x: root.width / 2 - implicitWidth / 2
        anchor.rect.y: root.height + 14
        implicitWidth: tip.implicitWidth + 24
        implicitHeight: tip.implicitHeight + 16
        visible: hover.hovered && root.active
        color: "transparent"
        Rectangle {
            anchors.fill: parent
            radius: Theme.radiusInner
            color: Theme.glass
            border.width: 1
            border.color: Theme.glassBorder
            Text {
                id: tip
                anchors.centerIn: parent
                text: root.details
                font.family: Theme.font; font.pixelSize: 11; font.bold: true
                color: Theme.text
            }
        }
    }
}
