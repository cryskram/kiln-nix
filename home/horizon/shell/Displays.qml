pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Connected screens and how they are arranged. Changes last until logout; niri's config is the default.
Singleton {
    id: root

    property var all: []
    property string pending: ""
    property int known: -1
    readonly property var laptop: all.find(o => /^(eDP|LVDS|DSI)/.test(o.name)) ?? null
    readonly property var others: all.filter(o => o !== laptop)
    readonly property var other: others[0] ?? null
    readonly property string layout: !other ? "laptop" : mirror.running ? "mirror" : !laptop?.logical ? "external" : !other.logical ? "laptop" : other.logical.y < 0 ? "above" : other.logical.x < 0 ? "left" : "right"

    function refresh() {
        read.running = true;
    }

    function title(output) {
        if (output.name === laptop?.name)
            return "Laptop";
        return output.make && output.make !== "Unknown" ? output.make.split(" ")[0] + " " + output.model : output.name;
    }

    // The best refresh rate of each resolution, largest first.
    function modes(output) {
        const best = {};
        for (const m of output.modes) {
            const size = m.width + "x" + m.height;
            if (!best[size] || m.refresh_rate > best[size].refresh_rate)
                best[size] = m;
        }
        return Object.values(best).sort((a, b) => b.width * b.height - a.width * a.height).slice(0, 4);
    }

    function set(output, ...change) {
        Quickshell.execDetached(["niri", "msg", "output", output.name, ...change.map(String)]);
        settle.restart();
    }

    // A new size moves the edges, so the screens are put side by side again.
    function resize(output, ...change) {
        set(output, ...change);
        if (["right", "left", "above"].includes(layout))
            pending = layout;
    }

    function arrange(layout) {
        if (!other || !laptop)
            return;
        mirror.running = false;
        const on = [laptop, other].filter(o => !o.logical && (layout !== "laptop" || o === laptop) && (layout !== "external" || o === other));
        for (const o of on)
            set(o, "on");
        pending = layout;
        settle.restart();
    }

    // Runs once the screens that were just turned on report their size.
    function place() {
        const layout = pending;
        pending = "";
        if (!other || !laptop)
            return;
        if (layout === "laptop" && laptop.logical)
            return set(other, "off");
        if (layout === "external" && other.logical)
            return set(laptop, "off");
        if (!laptop.logical || !other.logical)
            return;
        const x = layout === "left" ? -other.logical.width : layout === "above" ? 0 : laptop.logical.width;
        const y = layout === "above" ? -other.logical.height : 0;
        set(laptop, "position", "set", "--", 0, 0);
        set(other, "position", "set", "--", x, y);
        mirror.running = layout === "mirror";
    }

    function received(outputs) {
        all = Object.values(outputs).sort((a, b) => a.name.localeCompare(b.name));
        // Never leave the user without a lit screen, for instance when the cable is pulled.
        if (laptop && !laptop.logical && !others.some(o => o.logical))
            set(laptop, "on");
        if (!other)
            mirror.running = false;
        if (known >= 0 && others.length > known && !Ui.locked && Ui.panel === "")
            Ui.open("day", "screens");
        known = others.length;
        if (pending !== "")
            place();
    }

    Process {
        id: read
        running: true
        command: ["niri", "msg", "-j", "outputs"]
        stdout: StdioCollector { onStreamFinished: { try { root.received(JSON.parse(text)); } catch (e) {} } }
    }
    Process {
        id: mirror
        command: ["wl-mirror", "--fullscreen-output", root.other?.name ?? "", root.laptop?.name ?? ""]
    }
    Connections { target: Quickshell; function onScreensChanged() { settle.restart(); } }
    Timer { id: settle; interval: 450; onTriggered: read.running = true }
    Timer { interval: 2000; repeat: true; running: root.laptop !== null && !root.laptop.logical; onTriggered: read.running = true }
}
