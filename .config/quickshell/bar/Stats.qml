// Мониторинг системы: CPU, память, диск, температура. Один на весь бар.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property int cpu: 0
    property int temp: 0
    property real memGb: 0
    property real memTotalGb: 0
    property int memPct: 0
    property int diskPct: 0
    property string diskText: ""
    property string tempPath: ""

    // Есть ли что-то тревожное (подсвечиваем иконку мониторинга)
    readonly property bool warning: cpu >= 90 || memPct >= 90 || temp >= 80 || diskPct >= 90

    property var _prev: null

    FileView { id: stat; path: "/proc/stat" }
    FileView { id: mem;  path: "/proc/meminfo" }
    FileView { id: tempFile; path: root.tempPath }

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
            root.memTotalGb = m.MemTotal / 1048576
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

    // Диск раз в минуту: "<процент> <занято> <всего>"
    Process {
        id: df
        command: ["sh", "-c", "df -h --output=pcent,used,size / | tail -1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/)
                root.diskPct = parseInt(p[0]) || 0
                root.diskText = p[1] + " / " + p[2]
            }
        }
    }
    Timer { interval: 60000; running: true; repeat: true; triggeredOnStart: true; onTriggered: df.running = true }
}
