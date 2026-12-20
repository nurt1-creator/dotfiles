// Popup notifications: centered right under the bar. New ones slide out from
// under the bar as if detaching from it; hovering a popup keeps it open.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import "../bar"

PanelWindow {
    id: root
    anchors.top: true              // only top: the compositor centers it horizontally
    // Takes no space itself and is placed below the bar's exclusive zone
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    implicitWidth: 440
    implicitHeight: 640
    color: "transparent"
    WlrLayershell.namespace: "quickshell-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    visible: Notifs.popups.count > 0 || list.count > 0

    // Clicks pass through everywhere except the cards
    mask: Region { item: list }

    ListView {
        id: list
        anchors { top: parent.top; topMargin: 8; horizontalCenter: parent.horizontalCenter }
        width: 420
        height: contentHeight
        spacing: 8
        interactive: false
        model: Notifs.popups

        add: Transition {
            ParallelAnimation {
                NumberAnimation { property: "y"; from: -90; duration: 380; easing.type: Easing.OutBack; easing.overshoot: 1.1 }
                NumberAnimation { property: "opacity"; from: 0; to: 1; duration: 220 }
                NumberAnimation { property: "scale"; from: 0.92; to: 1; duration: 380; easing.type: Easing.OutCubic }
            }
        }
        remove: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; to: 0; duration: 200 }
                NumberAnimation { property: "scale"; to: 0.94; duration: 200 }
            }
        }
        // Also finish opacity/scale here: if a new popup arrives while another is
        // still sliding in, its add animation is interrupted and would stay half-faded
        displaced: Transition {
            NumberAnimation { properties: "y"; duration: 300; easing.type: Easing.OutCubic }
            NumberAnimation { property: "opacity"; to: 1; duration: 200 }
            NumberAnimation { property: "scale"; to: 1; duration: 200 }
        }

        delegate: NotificationCard {
            id: card
            required property int index
            width: 420

            // Auto-hide (the notification stays in the center's history)
            readonly property int timeout: {
                if (!n) return 5000
                if (critical) return 0
                if (n.expireTimeout > 0) return n.expireTimeout   // already in milliseconds
                return n.urgency === NotificationUrgency.Low ? 3000 : 5000
            }
            // Hovering extends the popup, but only up to 6 times: after the screen is
            // locked the hover state can get stuck, and the popup must still go away
            property int extensions: 0
            Timer {
                id: hideTimer
                interval: card.timeout
                running: card.timeout > 0
                onTriggered: {
                    if (card.hovered && card.extensions < 6) { card.extensions++; restart() }
                    else Notifs.hidePopup(card.nid)
                }
            }
            Connections {
                target: Notifs
                function onUpdated(id) { if (id === card.nid) { card.extensions = 0; hideTimer.restart() } }
            }
        }
    }
}
