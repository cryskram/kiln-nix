pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// VPN state from vpn-status; only read while the day panel is open.
Singleton {
    id: root

    readonly property var names: ({ wg0: "Company", proton: "Proton", tailscale: "Tailscale" })
    property var all: []
    readonly property var up: all.filter(t => t.up)

    Process {
        id: status
        command: ["vpn-status"]
        stdout: StdioCollector {
            onStreamFinished: root.all = text.trim().split("\n").filter(l => l.includes(": ")).map(l => {
                const [id, state] = l.split(": ");
                return { id, name: root.names[id] ?? id, up: state === "up" };
            })
        }
    }

    Timer {
        interval: 2500
        running: Ui.panel === "day"
        repeat: true
        triggeredOnStart: true
        onTriggered: status.running = true
    }
}
