// Toggle tile: icon, title and state; filled with the accent when active
import QtQuick
import QtQuick.Layouts
import "../bar"

Rectangle {
    id: tile
    property string icon
    property string title
    property string subtitle
    property bool active: false
    property bool clickable: true
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 56
    radius: Theme.radiusInner
    color: active ? Theme.primary : hover.hovered && clickable ? Theme.glassSelected : Theme.glassField
    Behavior on color { ColorAnimation { duration: Theme.anim } }
    scale: tap.pressed && clickable ? 0.96 : 1
    Behavior on scale { NumberAnimation { duration: 100 } }

    RowLayout {
        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
        spacing: 12
        Text {
            text: tile.icon
            font.family: Theme.iconFont; font.pixelSize: 22
            color: tile.active ? Theme.onPrimary : Theme.primary
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            Text {
                Layout.fillWidth: true
                text: tile.title
                font.family: Theme.font; font.pixelSize: 12; font.bold: true
                color: tile.active ? Theme.onPrimary : Theme.text
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                text: tile.subtitle
                font.family: Theme.font; font.pixelSize: 10
                color: tile.active ? Qt.alpha(Theme.onPrimary, 0.75) : Theme.textDim
                elide: Text.ElideRight
            }
        }
    }
    HoverHandler { id: hover; cursorShape: tile.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor }
    TapHandler { id: tap; onTapped: if (tile.clickable) tile.clicked() }
}
