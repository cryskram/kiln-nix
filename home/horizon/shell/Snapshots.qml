import QtQuick
import Quickshell
import Quickshell.Io

// niri cannot show a hidden window's contents, so this keeps a small picture of each window from when
// it last came to rest on screen, or the map was hovered. They live in the runtime folder, which is
// memory, not disk. grim takes them, because Quickshell's own capture crashes the shell (quickshell#1094).
Item {
    id: root
    property var screen
    property bool covered
    property var shots: ({})
    property int count: 0
    readonly property string folder: Quickshell.env("XDG_RUNTIME_DIR") + "/horizon-shots"
    readonly property string output: screen?.name ?? ""
    readonly property bool clear: !covered && !Ui.locked && Ui.panel === "" && !Niri.overview && Notices.popups.length === 0

    readonly property var tiles: {
        const strip = Niri.strips[Niri.activeOn(output)?.id];
        if (!strip || !screen)
            return [];
        const found = [];
        for (const column of strip.columns) {
            const x = column.x - strip.view;
            if (x < 0 || x + column.width > screen.width)
                continue;
            const tall = column.tiles.reduce((sum, t) => sum + t.layout.tile_size[1], 0) > screen.height;
            const shown = tall ? column.tiles.filter(t => t.id === Niri.activeOn(output).active_window_id) : column.tiles;
            let y = Ui.bar + Theme.gap;
            for (const t of shown) {
                const [w, h] = t.layout.tile_size;
                found.push({ id: t.id, x, y, w, h });
                y += h + Theme.gap;
            }
        }
        return found;
    }

    // Titles change all the time; only a change of place is worth a new picture.
    readonly property string places: tiles.map(t => [t.id, t.x, t.y, t.w, t.h].map(Math.round).join()).join(" ")

    function take() {
        if (!clear || grab.running || tiles.length === 0)
            return;
        count++;
        grab.wanted = tiles.map(t => t.id);
        grab.command = ["sh", "-c", `dir=$1 n=$2; shift 2; umask 077; mkdir -p "$dir"
            while [ $# -gt 0 ]; do
                (grim -s 0.4 -t jpeg -q 85 -g "$2" "$dir/$1-$n.jpg" && find "$dir" -name "$1-*.jpg" ! -name "$1-$n.jpg" -delete) &
                shift 2
            done; wait`, "sh", folder, String(count),
            ...tiles.reduce((all, t) => all.concat(String(t.id), Math.round(screen.x + t.x) + "," + Math.round(screen.y + t.y) + " " + Math.round(t.w) + "x" + Math.round(t.h)), [])];
        grab.running = true;
    }

    onPlacesChanged: rest.restart()

    Timer { id: rest; interval: 900; onTriggered: root.take() }

    Process {
        id: grab
        property var wanted: []
        onExited: code => {
            const next = {};
            for (const id in root.shots)
                if (Niri.windows[id])
                    next[id] = root.shots[id];
                else
                    Quickshell.execDetached(["sh", "-c", 'rm -f "$1/$2-"*.jpg', "sh", root.folder, id]);
            for (const id of wanted)
                next[id] = "file://" + root.folder + "/" + id + "-" + root.count + ".jpg";
            root.shots = next;
        }
    }
}
