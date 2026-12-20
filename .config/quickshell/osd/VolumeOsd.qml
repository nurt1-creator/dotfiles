// Volume OSD: a glass pill under the bar whose outline is the volume meter.
// An accent line runs along the rounded border clockwise from the top center;
// a full loop is 100%. Shows on any change of the default output (keys, bar,
// pavucontrol, ...), never as a notification.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pipewire
import "../bar"

PanelWindow {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    property bool shown: false
    property bool ready: false     // skip the first values at startup

    // Animated fill used by the outline (0..1)
    property real fill: muted ? 0 : Math.min(1, volume)
    Behavior on fill { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
    onFillChanged: meter.requestPaint()

    PwObjectTracker { objects: [root.sink] }

    function poke() {
        if (!ready) return
        shown = true
        hideTimer.restart()
    }
    onVolumeChanged: poke()
    onMutedChanged: poke()
    Timer { interval: 1500; running: true; onTriggered: root.ready = true }
    Timer { id: hideTimer; interval: 1400; onTriggered: root.shown = false }

    // ---------- Window: right under the bar, takes no space, no input ----------
    anchors.top: true
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    implicitWidth: 360
    implicitHeight: 90
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-osd"
    mask: Region {}
    visible: shown || pill.y > -pill.height

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.shown ? 8 : -height - 4
        Behavior on y { NumberAnimation { duration: 320; easing.type: root.shown ? Easing.OutBack : Easing.InCubic } }
        opacity: root.shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }

        implicitWidth: 240
        implicitHeight: 60
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder

        // The outline meter
        Canvas {
            id: meter
            anchors.fill: parent
            antialiasing: true
            renderStrategy: Canvas.Cooperative
            readonly property color stroke: root.muted ? Theme.outline : Theme.primary
            onStrokeChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const lw = 2.5, i = lw / 2
                const w = width - lw, h = height - lw
                const r = Math.min(Theme.radius - i, h / 2)
                const straightX = w - 2 * r, straightY = h - 2 * r, arc = Math.PI * r / 2
                // Perimeter split into segments, starting at the top center going clockwise
                const segs = [
                    { len: straightX / 2, draw: (t) => ctx.lineTo(i + r + straightX / 2 + straightX / 2 * t, i) },
                    { len: arc, draw: (t) => ctx.arc(i + w - r, i + r, r, -Math.PI / 2, -Math.PI / 2 + Math.PI / 2 * t) },
                    { len: straightY, draw: (t) => ctx.lineTo(i + w, i + r + straightY * t) },
                    { len: arc, draw: (t) => ctx.arc(i + w - r, i + h - r, r, 0, Math.PI / 2 * t) },
                    { len: straightX, draw: (t) => ctx.lineTo(i + w - r - straightX * t, i + h) },
                    { len: arc, draw: (t) => ctx.arc(i + r, i + h - r, r, Math.PI / 2, Math.PI / 2 + Math.PI / 2 * t) },
                    { len: straightY, draw: (t) => ctx.lineTo(i, i + h - r - straightY * t) },
                    { len: arc, draw: (t) => ctx.arc(i + r, i + r, r, Math.PI, Math.PI + Math.PI / 2 * t) },
                    { len: straightX / 2, draw: (t) => ctx.lineTo(i + r + straightX / 2 * t, i) },
                ]
                const total = segs.reduce((a, s) => a + s.len, 0)
                let left = total * root.fill
                if (left <= 0) return

                ctx.strokeStyle = stroke
                ctx.lineWidth = lw
                ctx.lineCap = "round"
                ctx.beginPath()
                ctx.moveTo(i + r + straightX / 2, i)
                for (const s of segs) {
                    if (left <= 0) break
                    const t = Math.min(1, left / s.len)
                    s.draw(t)
                    left -= s.len
                }
                ctx.stroke()
            }
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: 12

            Text {
                text: root.muted ? "volume_off" : root.volume < 0.01 ? "volume_mute"
                    : root.volume < 0.5 ? "volume_down" : "volume_up"
                font.family: Theme.iconFont; font.pixelSize: 26
                color: root.muted ? Theme.outline : Theme.primary
                Behavior on color { ColorAnimation { duration: Theme.anim } }
            }
            ColumnLayout {
                spacing: 0
                Text {
                    text: root.muted ? "Muted" : Math.round(root.volume * 100) + "%"
                    font.family: Theme.font; font.pixelSize: 18; font.bold: true
                    color: root.muted ? Theme.textDim : Theme.text
                }
                Text {
                    Layout.maximumWidth: 150
                    text: root.sink?.description || root.sink?.nickname || "Output"
                    font.family: Theme.font; font.pixelSize: 10
                    color: Theme.textDim
                    elide: Text.ElideRight
                }
            }
        }
    }
}
