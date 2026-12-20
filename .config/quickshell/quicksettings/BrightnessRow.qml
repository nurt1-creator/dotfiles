// External monitor brightness: slider (click, drag or scroll) and percentage.
// Hidden when no monitor answers over DDC/CI.
import QtQuick
import QtQuick.Layouts
import "../bar"

RowLayout {
    id: row
    visible: Brightness.available
    spacing: 8

    IconBtn { icon: "brightness_6"; accent: true }

    Item {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 32
        readonly property real frac: drag.pressed ? drag.frac : Brightness.value / 100

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 8; radius: 4
            color: Theme.glassField
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(8, parent.width * slider.frac); height: 8; radius: 4
            color: Theme.primary
            Behavior on width { enabled: !drag.pressed; NumberAnimation { duration: 120 } }
        }
        Rectangle {
            x: Math.max(0, Math.min(parent.width - width, parent.width * slider.frac - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: drag.containsMouse || drag.pressed ? 18 : 14
            height: width; radius: width / 2
            color: Theme.primary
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
                Brightness.set(frac * 100)
            }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
            onWheel: e => Brightness.set(Brightness.value + (e.angleDelta.y > 0 ? 5 : -5))
        }
    }

    Text {
        Layout.preferredWidth: 38
        horizontalAlignment: Text.AlignRight
        text: Math.round(slider.frac * 100) + "%"
        font.family: Theme.font; font.pixelSize: 12; font.bold: true
        color: Theme.text
    }

    // Same width as the expand button on the volume rows, so sliders line up
    Item { implicitWidth: 32; implicitHeight: 32 }
}
