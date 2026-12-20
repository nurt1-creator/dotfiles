// Tiny icon button (player switch arrows)
import QtQuick
import "../bar"

Rectangle {
    id: btn
    property string icon
    signal clicked()
    implicitWidth: 22; implicitHeight: 22
    radius: 6
    color: hover.hovered ? Theme.glassSelected : "transparent"
    Text {
        anchors.centerIn: parent
        text: btn.icon
        font.family: Theme.iconFont; font.pixelSize: 16
        color: hover.hovered ? Theme.primary : Theme.textDim
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: btn.clicked() }
}
