// Key "chip" in the keybind cheatsheet: a modifier, a key, a modifier toggle
// in the editor, or the pulsing "press a key" placeholder
import QtQuick
import "../bar"

Rectangle {
    id: chip
    property string label
    property bool accent: false
    property bool toggle: false   // modifier toggle in the editor
    property bool checked: false
    property bool waiting: false  // "press a key" placeholder
    signal clicked()

    readonly property bool lit: accent || (toggle && checked)
    implicitWidth: Math.max(26, chipText.implicitWidth + 14)
    implicitHeight: 24
    radius: 6
    color: toggle && checked ? Theme.primary : lit ? Theme.glassSelected : Qt.alpha(Theme.surface, 0.6)
    border.width: 1
    border.color: lit ? Theme.glassBorder : Theme.outlineVariant
    opacity: waiting ? pulse.value : 1
    Behavior on color { ColorAnimation { duration: 150 } }

    // Gentle pulse while waiting for a key
    QtObject { id: pulse; property real value: 1 }
    SequentialAnimation {
        running: chip.waiting
        loops: Animation.Infinite
        NumberAnimation { target: pulse; property: "value"; to: 0.45; duration: 600 }
        NumberAnimation { target: pulse; property: "value"; to: 1; duration: 600 }
    }

    Text {
        id: chipText
        anchors.centerIn: parent
        text: chip.label
        font.family: Theme.font; font.pixelSize: 11; font.bold: true
        color: chip.toggle && chip.checked ? Theme.onPrimary : chip.lit ? Theme.primary : Theme.textDim
    }
    HoverHandler { enabled: chip.toggle; cursorShape: Qt.PointingHandCursor }
    TapHandler { enabled: chip.toggle; onTapped: chip.clicked() }
}
