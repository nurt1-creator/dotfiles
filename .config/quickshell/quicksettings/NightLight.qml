// Night light state. hyprsunset (started in autostart) only applies colors;
// this singleton decides when: manual toggle from quick settings, plus an
// optional schedule (warm from 20:00 to 07:00). Settings are kept in
// ~/.local/state/quickshell/nightlight.json.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool enabled: false
    property int temperature: 4000          // K, 2500 (warm) .. 5500 (mild)
    property bool auto: true                // follow the schedule
    readonly property int startHour: 20
    readonly property int endHour: 7
    readonly property string scheduleText: pad(startHour) + ":00–" + pad(endHour) + ":00"

    function pad(h) { return String(h).padStart(2, "0") }
    function isNight() {
        const h = new Date().getHours()
        return h >= startHour || h < endHour
    }

    function toggle() { enabled = !enabled; apply() }
    function setTemperature(t) { temperature = Math.round(t / 100) * 100; if (enabled) apply(); save() }
    function setAuto(a) {
        auto = a
        if (auto) { enabled = isNight(); apply() }
        save()
    }

    function apply() {
        cmd.command = enabled
            ? ["hyprctl", "hyprsunset", "temperature", String(temperature)]
            : ["hyprctl", "hyprsunset", "identity"]
        cmd.running = true
    }
    Process {
        id: cmd
        // hyprsunset may not be up yet right after login: try again
        stdout: StdioCollector { onStreamFinished: if (text.trim() !== "ok") retry.restart() }
    }
    Timer { id: retry; interval: 2000; onTriggered: root.apply() }

    // Schedule: switch only when crossing 20:00 / 07:00, so a manual toggle
    // stays until the next switch
    property bool lastNight: isNight()
    Timer {
        interval: 30000; running: true; repeat: true
        onTriggered: {
            const night = root.isNight()
            if (root.auto && night !== root.lastNight) { root.enabled = night; root.apply() }
            root.lastNight = night
        }
    }

    // ---------- Saved settings ----------
    function save() { file.setText(JSON.stringify({ temperature: temperature, auto: auto }) + "\n") }
    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.local/state/quickshell/nightlight.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(text())
                if (s.temperature) root.temperature = s.temperature
                if (s.auto !== undefined) root.auto = s.auto
            } catch (e) {}
            root.start()
        }
        onLoadFailed: root.start()
    }
    function start() {
        enabled = auto && isNight()
        lastNight = isNight()
        apply()
    }

    IpcHandler {
        target: "nightlight"
        function toggle(): void { root.toggle() }
    }
}
