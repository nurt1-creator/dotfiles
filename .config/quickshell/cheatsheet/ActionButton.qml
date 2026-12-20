// Small icon button used in the keybind cheatsheet editor
import QtQuick
import "../bar"

Rectangle {
    id: ib
    property string icon
    signal clicked()
    implicitWidth: 24; implicitHeight: 24
    radius: 6
    opacity: enabled ? 1 : 0.35
    color: ibHover.hovered ? Theme.glassSelected : "transparent"
    Text {
        anchors.centerIn: parent
        text: ib.icon
        font.family: Theme.iconFont; font.pixelSize: 16
        color: ibHover.hovered ? Theme.primary : Theme.textDim
    }
    HoverHandler { id: ibHover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: if (ib.enabled) ib.clicked() }
}
