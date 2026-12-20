// Volume row: mute button, slider (click, drag or scroll), percentage and a
// button that opens the device list
import QtQuick
import QtQuick.Layouts
import "../bar"

RowLayout {
    id: row
    property var node
    property var icons: []          // [muted, 0%, <50%, >=50%]
    property bool expanded: false
    signal expand()

    readonly property real vol: node?.audio?.volume ?? 0
    readonly property bool muted: node?.audio?.muted ?? false
    spacing: 8

    IconBtn {
        icon: row.muted ? row.icons[0] : row.vol < 0.01 ? row.icons[1] : row.vol < 0.5 ? row.icons[2] : row.icons[3]
        accent: !row.muted
        onClicked: if (row.node?.audio) row.node.audio.muted = !row.node.audio.muted
    }

    Item {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 32
        readonly property real frac: drag.pressed ? drag.frac : Math.min(1, row.vol)

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 8; radius: 4
            color: Theme.glassField
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(8, parent.width * slider.frac); height: 8; radius: 4
            color: row.muted ? Theme.outline : Theme.primary
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 120 } }
        }
        Rectangle {
            x: Math.max(0, Math.min(parent.width - width, parent.width * slider.frac - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: drag.containsMouse || drag.pressed ? 18 : 14
            height: width; radius: width / 2
            color: row.muted ? Theme.outline : Theme.primary
            border.width: 3
            border.color: Theme.surface
            Behavior on width { NumberAnimation { duration: 120 } }
        }
        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            property real frac: 0
            function set(x) {
                frac = Math.max(0, Math.min(1, x / width))
                if (row.node?.audio) row.node.audio.volume = frac
            }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
            onWheel: e => {
                if (!row.node?.audio) return
                const step = e.angleDelta.y > 0 ? 0.05 : -0.05
                row.node.audio.volume = Math.max(0, Math.min(1, Math.round((row.vol + step) * 20) / 20))
            }
        }
    }

    Text {
        Layout.preferredWidth: 38
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.frac * 100) + "%"
        font.family: Theme.font; font.pixelSize: 12; font.bold: true
        color: row.muted ? Theme.textDim : Theme.text
    }

    IconBtn {
        icon: "expand_more"
        rotation: row.expanded ? 180 : 0
        Behavior on rotation { NumberAnimation { duration: Theme.anim } }
        onClicked: row.expand()
    }
}
