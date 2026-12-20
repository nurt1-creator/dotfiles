// Notification daemon (replaces swaync). Keeps the history, the popup queue and
// the do-not-disturb state; the bar, popups and notification center read from here.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

Singleton {
    id: root

    property bool dnd: false
    property bool centerOpen: false
    readonly property int count: history.count
    readonly property int maxPopups: 4

    // Models hold only notification ids; the objects live in `byId`
    property var byId: ({})
    property var times: ({})   // nid -> Date the notification arrived
    property ListModel popups: ListModel {}
    property ListModel history: ListModel {}

    // Bumped whenever a notification is updated in place (notify-send -r)
    signal updated(int nid)

    function get(nid) { return byId[nid] ?? null }

    function indexIn(model, nid) {
        for (let i = 0; i < model.count; i++) if (model.get(i).nid === nid) return i
        return -1
    }

    function showPopup(n) {
        if (dnd && n.urgency !== NotificationUrgency.Critical) return
        if (centerOpen) return
        const i = indexIn(popups, n.id)
        if (i >= 0) { updated(n.id); return }
        popups.insert(0, { nid: n.id })
        while (popups.count > maxPopups) popups.remove(popups.count - 1)
    }

    // A notification was updated in place: bump it and pop it up again
    function refresh(nid) {
        const n = get(nid); if (!n) return
        times[nid] = new Date()
        const h = indexIn(history, nid)
        if (h > 0) history.move(h, 0, 1)
        showPopup(n)
    }

    function hidePopup(nid) {
        const i = indexIn(popups, nid)
        if (i >= 0) popups.remove(i)
    }

    function forget(nid) {
        hidePopup(nid)
        const i = indexIn(history, nid)
        if (i >= 0) history.remove(i)
        delete byId[nid]
        delete times[nid]
    }

    function dismiss(nid) { const n = get(nid); if (n) n.dismiss(); else forget(nid) }
    function clearAll() {
        for (const nid of Object.keys(byId)) { const n = byId[nid]; if (n) n.dismiss() }
        popups.clear(); history.clear(); byId = {}; times = {}
    }
    function clearPopups() { popups.clear() }
    function toggleCenter() { centerOpen = !centerOpen; if (centerOpen) popups.clear() }

    // Default action of a notification (click on the card)
    function activate(nid) {
        const n = get(nid); if (!n) return
        const a = n.actions.find(a => a.identifier === "default")
        if (a) a.invoke()
        if (!n.resident) n.dismiss()
        centerOpen = false
    }

    NotificationServer {
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true
            const nid = n.id

            // "x-canonical-private-synchronous": a new notification replaces the
            // previous one with the same tag (volume, layout, countdowns)
            const tag = n.hints?.["x-canonical-private-synchronous"]
            if (tag) {
                for (const k of Object.keys(root.byId)) {
                    const old = root.byId[k]
                    if (old && old !== n && old.hints?.["x-canonical-private-synchronous"] === tag) old.dismiss()
                }
            }
            root.times[nid] = new Date()
            root.byId[nid] = n
            if (!n.transient && root.indexIn(root.history, nid) < 0) root.history.insert(0, { nid })
            root.showPopup(n)
            n.closed.connect(() => root.forget(nid))

            // Apps can replace a notification in place (notify-send -r, volume, layout,
            // players). Quickshell then only updates the object, so show it again.
            const refresh = () => root.refresh(nid)
            n.summaryChanged.connect(refresh)
            n.bodyChanged.connect(refresh)
            n.hintsChanged.connect(refresh)
        }
    }

    // qs ipc call notifications toggle | clear | clearPopups | dnd
    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggleCenter() }
        function clear(): void { root.clearAll() }
        function clearPopups(): void { root.clearPopups() }
        function dnd(): void { root.dnd = !root.dnd }
    }
}
