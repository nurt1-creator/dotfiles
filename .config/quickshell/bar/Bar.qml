// Бар: один островок по центру сверху.
// [ рабочие столы | часы | громкость  уведомления  мониторинг  трей ]
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    // Окно выше островка, чтобы в нём помещалась панель мониторинга.
    // Клики проходят насквозь везде, кроме островка и открытой панели (mask).
    implicitHeight: 320
    exclusiveZone: Theme.marginTop + Theme.pillHeight
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    mask: Region {
        item: pill
        Region { item: stats.visible ? stats : null }
    }

    // Панель мониторинга открыта, пока курсор на кнопке или на самой панели
    property bool statsOpen: false
    Timer { id: closeTimer; interval: 250; onTriggered: bar.statsOpen = false }
    readonly property bool statsHover: monitor.hovered || stats.hovered
    onStatsHoverChanged: {
        if (statsHover) { closeTimer.stop(); statsOpen = true }
        else closeTimer.restart()
    }

    Rectangle {
        id: pill
        anchors { top: parent.top; topMargin: Theme.marginTop; horizontalCenter: parent.horizontalCenter }
        implicitWidth: row.implicitWidth + 16
        implicitHeight: Theme.pillHeight
        radius: height / 2
        color: Theme.surface
        border.width: 1
        border.color: Theme.outlineVariant

        Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Theme.anim * 2 } }
        Behavior on border.color { ColorAnimation { duration: Theme.anim * 2 } }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 2

            Workspaces {}
            Divider {}
            Clock {}
            Divider {}
            Volume {}
            Notifications {}
            Module {
                id: monitor
                icon: "monitoring"
                iconColor: Stats.warning ? Theme.error : Theme.primary
            }
            Tray { bar: bar }
        }
    }

    StatsPanel {
        id: stats
        open: bar.statsOpen
        anchors { top: pill.bottom; topMargin: 8; horizontalCenter: pill.horizontalCenter }
    }
}
