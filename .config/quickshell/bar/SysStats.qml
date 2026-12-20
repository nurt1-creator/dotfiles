// CPU, температура, память, диск.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

RowLayout {
    id: root
    spacing: 0

    property int cpu: 0
    property int temp: 0
    property real memGb: 0
    property int memPct: 0
    property string disk: "–"
    property string tempPath: ""

    property var _prev: null

    function level(v, warn, crit) {
        return v >= crit ? Theme.error : v >= warn ? Theme.primary : Theme.text
    }

    Module { icon: "memory";            text: root.cpu + "%";  textColor: root.level(root.cpu, 70, 90) }
    Module { icon: "device_thermostat"; text: root.temp + "°C"; textColor: root.level(root.temp, 70, 80) }
    Module { icon: "memory_alt";        text: root.memGb.toFixed(1) + "Gb"; textColor: root.level(root.memPct, 75, 90) }
    Module { icon: "hard_drive";        text: root.disk
             onClicked: Quickshell.execDetached(["dolphin", Quickshell.env("HOME")]) }

    FileView { id: stat; path: "/proc/stat" }
    FileView { id: mem;  path: "/proc/meminfo" }
    FileView { id: tempFile; path: root.tempPath }

    // Каждую секунду: CPU, память, температура
    Timer {
        interval: 1000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: {
            stat.reload(); mem.reload(); if (root.tempPath) tempFile.reload()

            const f = stat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
            const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0)
            if (root._prev) {
                const dt = total - root._prev.total, di = idle - root._prev.idle
                if (dt > 0) root.cpu = Math.round(100 * (1 - di / dt))
            }
            root._prev = { total, idle }

            const m = {}
            for (const line of mem.text().split("\n")) {
                const p = line.split(/:\s+/); if (p.length > 1) m[p[0]] = parseInt(p[1])
            }
            const used = m.MemTotal - m.MemAvailable
            root.memGb = used / 1048576
            root.memPct = Math.round(100 * used / m.MemTotal)

            if (root.tempPath) root.temp = Math.round(parseInt(tempFile.text()) / 1000)
        }
    }

    // Датчик температуры процессора (k10temp у AMD, coretemp у Intel)
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case $(cat $h/name) in k10temp|coretemp|zenpower) echo $h/temp1_input; exit;; esac; done"]
        stdout: StdioCollector { onStreamFinished: root.tempPath = text.trim() }
    }

    // Диск раз в минуту
    Process {
        id: df
        command: ["df", "--output=pcent", "/"]
        stdout: StdioCollector { onStreamFinished: root.disk = text.trim().split("\n").pop().trim() }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }
}
