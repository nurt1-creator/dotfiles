// Night light settings, shown while it is on: warmth slider + schedule toggle
import QtQuick
import QtQuick.Layouts
import "../bar"

RowLayout {
    id: row
    spacing: 8

    IconBtn { icon: "thermostat"; accent: true }

    Item {
        id: slider
        Layout.fillWidth: true
        implicitHeight: 32
        // Left = mild (5500 K), right = warm (2500 K)
        readonly property real frac: drag.pressed ? drag.frac : (5500 - NightLight.temperature) / 3000

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; height: 8; radius: 4
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: Qt.alpha("#ffd9a8", 0.35) }
                GradientStop { position: 1; color: Qt.alpha("#ff8a3d", 0.75) }
            }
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
                NightLight.setTemperature(5500 - frac * 3000)
            }
            onPressed: e => set(e.x)
            onPositionChanged: e => { if (pressed) set(e.x) }
        }
    }

    Text {
        Layout.preferredWidth: 52
        horizontalAlignment: Text.AlignRight
        text: NightLight.temperature + " K"
        font.family: Theme.font; font.pixelSize: 12; font.bold: true
        color: Theme.text
    }

    // Schedule on/off
    Rectangle {
        implicitWidth: autoRow.implicitWidth + 16
        implicitHeight: 28
        radius: 6
        color: NightLight.auto ? Theme.glassSelected : hover.hovered ? Theme.glassField : "transparent"
        border.width: 1
        border.color: NightLight.auto ? Theme.glassBorder : Theme.outlineVariant
        RowLayout {
            id: autoRow
            anchors.centerIn: parent
            spacing: 4
            Text {
                text: "schedule"
                font.family: Theme.iconFont; font.pixelSize: 14
                color: NightLight.auto ? Theme.primary : Theme.textDim
            }
            Text {
                text: "Auto"
                font.family: Theme.font; font.pixelSize: 11; font.bold: true
                color: NightLight.auto ? Theme.primary : Theme.textDim
            }
        }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: NightLight.setAuto(!NightLight.auto) }
    }
}
