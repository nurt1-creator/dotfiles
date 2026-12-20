// Bell on the bar. Click: notification center, right click: do not disturb.
import QtQuick
import "../notifications"

Module {
    icon: Notifs.dnd ? "notifications_off" : Notifs.count > 0 ? "notifications_unread" : "notifications"
    iconColor: Notifs.dnd ? Theme.outline : Theme.primary
    text: Notifs.count > 0 ? String(Notifs.count) : ""

    onClicked: Notifs.toggleCenter()
    onRightClicked: Notifs.dnd = !Notifs.dnd
}
