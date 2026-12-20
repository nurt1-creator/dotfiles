// System tray. Left click: open the app, right click: its menu.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray

RowLayout {
    id: root
    required property var bar
    spacing: 6
    visible: SystemTray.items.values.length > 0
    Layout.leftMargin: Theme.pad / 2
    Layout.rightMargin: Theme.pad / 2

    Repeater {
        model: SystemTray.items

        IconImage {
            id: icon
            required property SystemTrayItem modelData
            source: modelData.icon
            implicitSize: 16

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: m => {
                    const item = icon.modelData
                    if (m.button === Qt.MiddleButton) item.secondaryActivate()
                    else if (m.button === Qt.RightButton || item.onlyMenu) {
                        if (item.hasMenu) {
                            const p = icon.mapToItem(null, 0, icon.height + 8)
                            item.display(root.bar, p.x, p.y)
                        }
                    } else item.activate()
                }
            }
        }
    }
}
