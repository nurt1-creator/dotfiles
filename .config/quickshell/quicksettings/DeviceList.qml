// List of audio devices; the current one is highlighted, click to switch
import QtQuick
import QtQuick.Layouts
import "../bar"

Rectangle {
    id: list
    property var nodes: []
    property var current
    signal picked(var node)

    implicitHeight: col.implicitHeight + 12
    radius: Theme.radiusInner
    color: Theme.glassField

    ColumnLayout {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 6 }
        spacing: 2

        Repeater {
            model: list.nodes
            Rectangle {
                id: item
                required property var modelData
                readonly property bool isCurrent: modelData === list.current
                Layout.fillWidth: true
                implicitHeight: 34
                radius: 6
                color: isCurrent ? Theme.glassSelected : hover.hovered ? Qt.alpha(Theme.glassSelected, 0.5) : "transparent"

                RowLayout {
                    anchors { fill: parent; leftMargin: 10; rightMargin: 10 }
                    spacing: 10
                    Text {
                        text: item.isCurrent ? "radio_button_checked" : "radio_button_unchecked"
                        font.family: Theme.iconFont; font.pixelSize: 16
                        color: item.isCurrent ? Theme.primary : Theme.textDim
                    }
                    Text {
                        Layout.fillWidth: true
                        text: item.modelData.description || item.modelData.nickname || item.modelData.name
                        font.family: Theme.font; font.pixelSize: 11
                        font.bold: item.isCurrent
                        color: item.isCurrent ? Theme.text : Theme.textDim
                        elide: Text.ElideRight
                    }
                }
                HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: list.picked(item.modelData) }
            }
        }
    }
}
