// External monitor brightness over DDC/CI (see ddc-brightness.sh). Reads the
// value once at startup and whenever quick settings opens; writes are
// throttled, because a DDC command takes ~100 ms.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool available: false
    property int value: 0                   // 0..100
    property int pending: -1                // newest value not sent yet

    readonly property string script: Quickshell.shellDir + "/quicksettings/ddc-brightness.sh"

    function refresh() { if (!getter.running && !setter.running) getter.running = true }

    function set(v) {
        value = Math.max(0, Math.min(100, Math.round(v)))
        pending = value
        if (!setter.running) flush()
    }
    function flush() {
        if (pending < 0) return
        setter.command = [script, "set", String(pending)]
        pending = -1
        setter.running = true
    }

    Component.onCompleted: refresh()

    Process {
        id: getter
        command: [root.script, "get"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(" ")
                root.available = p.length === 2
                if (root.available && root.pending < 0) root.value = Math.round(+p[0] * 100 / (+p[1] || 100))
            }
        }
    }
    // Sends the newest value when the previous command is done
    Process { id: setter; onExited: root.flush() }
}
