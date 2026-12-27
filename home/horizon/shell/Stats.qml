pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Processor, memory, temperature and disk; only read while the day panel is open.
Singleton {
    id: root

    property real cpu: 0
    property real memory: 0
    property real memoryTotal: 0
    property int temperature: 0
    property int disk: 0
    property string diskFree: ""
    property string uptime: ""
    property var top: []
    property var history: []
    property var last: null

    Process {
        id: read
        command: ["sh", "-c", `head -1 /proc/stat
            awk '/^MemTotal|^MemAvailable/ {print $2}' /proc/meminfo | xargs
            for h in /sys/class/hwmon/hwmon*; do case $(cat "$h/name") in coretemp|k10temp) cat "$h/temp1_input"; break;; esac; done | grep . || echo 0
            df -Ph "$HOME" | awk 'NR == 2 {print $5, $4}'
            cut -d. -f1 /proc/uptime
            ps -eo rss=,comm= --sort=-rss | head -40`]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const ticks = lines[0].split(/\s+/).slice(1).map(Number);
                const idle = ticks[3] + ticks[4], all = ticks.slice(0, 8).reduce((a, b) => a + b, 0);
                if (root.last && all > root.last.all)
                    root.cpu = 1 - (idle - root.last.idle) / (all - root.last.all);
                const [total, free] = lines[1].split(" ").map(Number);
                root.memoryTotal = total;
                root.memory = 1 - free / total;
                root.temperature = Math.round(lines[2] / 1000);
                root.disk = parseInt(lines[3]);
                root.diskFree = lines[3].split(" ")[1];
                const up = Number(lines[4]);
                root.uptime = (up >= 86400 ? Math.floor(up / 86400) + " d " : "") + Math.floor(up % 86400 / 3600) + " h " + Math.floor(up % 3600 / 60) + " min";
                const sums = {};
                for (const line of lines.slice(5)) {
                    const m = /^\s*(\d+) (.*)$/.exec(line);
                    const name = m[2].replace(/^\./, "").replace(/-wr[a-z]*$/, "");
                    sums[name] = (sums[name] ?? 0) + Number(m[1]);
                }
                root.top = Object.entries(sums).sort((a, b) => b[1] - a[1]).slice(0, 5);
                if (root.last)
                    root.history = [...root.history, root.cpu].slice(-40);
                root.last = { idle, all };
            }
        }
    }

    Timer {
        interval: root.last ? 2000 : 400
        running: Ui.panel === "day"
        repeat: true
        triggeredOnStart: true
        onTriggered: read.running = true
    }
}
