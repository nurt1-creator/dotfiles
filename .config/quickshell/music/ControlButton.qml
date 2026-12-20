// Playback button of the music widget; "big" is the filled play/pause button
import QtQuick
import "../bar"

Rectangle {
    id: btn
    property string icon
    property bool big: false
    property bool active: false   // shuffle / repeat on
    signal clicked()

    implicitWidth: big ? 52 : 38
    implicitHeight: big ? 44 : 38
    radius: Theme.radiusInner
    opacity: enabled ? 1 : 0.35
    color: big ? (hover.hovered ? Qt.lighter(Theme.primary, 1.1) : Theme.primary)
         : hover.hovered ? Theme.glassSelected : "transparent"
    Behavior on color { ColorAnimation { duration: 150 } }
    scale: tap.pressed ? 0.92 : 1
    Behavior on scale { NumberAnimation { duration: 100 } }

    Text {
        anchors.centerIn: parent
        text: btn.icon
        font.family: Theme.iconFont
        font.pixelSize: btn.big ? 28 : 22
        color: btn.big ? Theme.onPrimary : btn.active || hover.hovered ? Theme.primary : Theme.text
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: if (btn.enabled) btn.clicked() }
}
