import QtQuick
import Quickshell.Wayland

// niri cannot show a hidden window's contents, so this keeps a small picture of each window from
// when it last came to rest on screen, or the map was hovered. In memory only, never on disk.
Item {
    id: root
    property var screen
    property bool covered
    property var shots: ({})
    property var held: ({})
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
        if (clear && !grab.running) {
            view.captureFrame();
            grab.restart();
        }
    }

    width: screen?.width ?? 0
    height: screen?.height ?? 0
    onPlacesChanged: rest.restart()

    Timer { id: rest; interval: 900; onTriggered: root.take() }
    Timer {
        id: grab
        interval: 140
        onTriggered: {
            if (!view.hasContent || !root.clear)
                return;
            for (let i = 0; i < crops.count; i++) {
                const crop = crops.itemAt(i), info = root.tiles[i];
                crop?.grabToImage(result => {
                    root.held[info.id] = result;
                    const next = {};
                    for (const id in root.shots)
                        if (Niri.windows[id])
                            next[id] = root.shots[id];
                        else
                            delete root.held[id];
                    next[info.id] = String(result.url);
                    root.shots = next;
                }, Qt.size(560, Math.round(560 * info.h / info.w)));
            }
        }
    }

    ScreencopyView {
        id: view
        anchors.fill: parent
        captureSource: root.screen
        live: false
    }

    Repeater {
        id: crops
        model: root.tiles.length
        ShaderEffectSource {
            required property int index
            readonly property var info: root.tiles[index] ?? { x: 0, y: 0, w: 1, h: 1 }
            width: info.w
            height: info.h
            sourceItem: view
            sourceRect: Qt.rect(info.x, info.y, info.w, info.h)
        }
    }
}
