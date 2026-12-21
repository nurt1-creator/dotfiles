// The bar: a single pill at the top center with the clock exactly in the middle.
// [ workspaces | clock | volume  notifications  monitor  tray ]
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    // The window is taller than the pill so the monitor popup fits inside it.
    // The input mask lets clicks pass through everywhere except the pill and the open popup.
    implicitHeight: 320
    exclusiveZone: Theme.marginTop + Theme.pillHeight
    color: "transparent"
    WlrLayershell.namespace: "quickshell-bar"

    IdleInhibitor { window: bar; enabled: StayAwake.enabled }

    mask: Region {
        item: pill
        Region { item: stats.visible ? stats : null }
    }

    // The monitor popup stays open while the cursor is on the button or on the popup
    property bool statsOpen: false
    Timer { id: closeTimer; interval: 250; onTriggered: bar.statsOpen = false }
    readonly property bool statsHover: monitor.hovered || stats.hovered
    onStatsHoverChanged: {
        if (statsHover) { closeTimer.stop(); statsOpen = true }
        else closeTimer.restart()
    }

    // Both sides get the same width, so the clock always sits in the exact center
    readonly property real sideWidth: Math.max(left.implicitWidth, right.implicitWidth)

    Rectangle {
        id: pill
        anchors { top: parent.top; topMargin: Theme.marginTop; horizontalCenter: parent.horizontalCenter }
        implicitWidth: row.implicitWidth + 16
        implicitHeight: Theme.pillHeight
        radius: Theme.radius
        color: Theme.glass
        border.width: 1
        border.color: Theme.glassBorder

        Behavior on color { ColorAnimation { duration: Theme.anim * 2 } }
        Behavior on border.color { ColorAnimation { duration: Theme.anim * 2 } }

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 2

            Item {
                implicitWidth: bar.sideWidth
                implicitHeight: left.implicitHeight
                Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
                Workspaces { id: left; anchors.centerIn: parent; targetWidth: right.implicitWidth }
            }

            Divider {}
            Clock {}
            Divider {}

            Item {
                implicitWidth: bar.sideWidth
                implicitHeight: right.implicitHeight
                Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
                RowLayout {
                    id: right
                    anchors.centerIn: parent
                    spacing: 2
                    Privacy {}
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
        }
    }

    StatsPanel {
        id: stats
        open: bar.statsOpen
        anchors { top: pill.bottom; topMargin: 8; horizontalCenter: pill.horizontalCenter }
    }
}
