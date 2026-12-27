pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// AI plan usage, from ai-usagebar.
Singleton {
    id: root

    property var entries: []
    readonly property var metrics: entries.reduce((all, e) => all.concat((e.sections ?? []).filter(s => s.type === "metric" && s.percent !== undefined)), [])
    readonly property int highest: metrics.length ? Math.round(Math.max(...metrics.map(m => m.percent))) : -1

    Process {
        id: fetch
        command: ["ai-usagebar", "usage", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.entries = JSON.parse(text).entries ?? [];
                } catch (e) {}
            }
        }
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: fetch.running = true
    }
}
