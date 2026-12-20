// Night light state. hyprsunset (started in autostart) only applies colors;
// this singleton decides when: manual toggle from quick settings, plus an
// optional schedule (by default warm from 20:00 to 07:00, adjustable in quick
// settings). Settings are kept in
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
    property int startMin: 20 * 60          // schedule, minutes after midnight
    property int endMin: 7 * 60
    readonly property string scheduleText: fmt(startMin) + "–" + fmt(endMin)

    function fmt(m) { return String(Math.floor(m / 60)).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0") }
    function isNight() {
        const d = new Date(), m = d.getHours() * 60 + d.getMinutes()
        if (startMin === endMin) return false
        return startMin > endMin ? (m >= startMin || m < endMin)   // over midnight
                                 : (m >= startMin && m < endMin)
    }
    // Move the start or end time by `step` minutes (wraps around midnight)
    function shift(which, step) {
        const v = ((which === "start" ? startMin : endMin) + step + 1440) % 1440
        if (which === "start") startMin = v; else endMin = v
        if (auto) { enabled = isNight(); apply() }
        lastNight = isNight()
        save()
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

    // Schedule: switch only when crossing the start / end time, so a manual toggle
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
    function save() { file.setText(JSON.stringify({ temperature: temperature, auto: auto, start: startMin, end: endMin }) + "\n") }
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
                if (s.start !== undefined) root.startMin = s.start
                if (s.end !== undefined) root.endMin = s.end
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
