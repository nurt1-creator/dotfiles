// Бар: три группы «островов», как в старом Waybar.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    margins { top: Theme.marginTop; left: Theme.marginSide; right: Theme.marginSide }
    exclusiveZone: Theme.barHeight + Theme.marginTop
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    // Слева: система + заголовок окна
    RowLayout {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        spacing: 10
        Island { SysStats {} }
        WindowTitle {}
    }

    // Центр: воркспейсы
    Workspaces { anchors.centerIn: parent }

    // Справа: язык, звук, сеть, уведомления, трей, часы, питание
    RowLayout {
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 10
        Island { Language {} }
        Island {
            Volume {}
            Network {}
            Notifications {}
            Tray { bar: bar }
            Clock {}
            Power {}
        }
    }
}
