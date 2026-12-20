// swaync notifications. Click: notification center, right click: do not disturb.
import QtQuick
import Quickshell
import Quickshell.Io

Module {
    id: root
    property string swState: "none"   // none / notification / dnd-none / dnd-notification ...
    property int count: 0
    readonly property bool dnd: swState.startsWith("dnd")

    icon: dnd ? "notifications_off" : count > 0 ? "notifications_unread" : "notifications"
    iconColor: dnd ? Theme.outline : Theme.primary
    text: count > 0 ? String(count) : ""

    onClicked: Quickshell.execDetached(["swaync-client", "-t", "-sw"])
    onRightClicked: Quickshell.execDetached(["swaync-client", "-d", "-sw"])

    // swaync-client -swb prints a JSON line on every change
    Process {
        id: watch
        running: true
        command: ["swaync-client", "-swb"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const j = JSON.parse(line)
                    root.swState = j.alt ?? "none"
                    root.count = parseInt(j.text) || 0
                } catch (e) {}
            }
        }
        // reconnect if swaync restarts
        onExited: restart.start()
    }
    Timer { id: restart; interval: 2000; onTriggered: watch.running = true }
}
