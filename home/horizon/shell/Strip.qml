import QtQuick
import Quickshell

// The workspace's columns to scale.
Item {
    id: root

    property string output
    property real room: 700
    signal peeked(var win, real at)
    property var over: null
    onOverChanged: over ? wait.restart() : (wait.stop(), away.restart())
    onColumnsChanged: if (over && !columns.some(c => c.tiles.some(t => t.id === over.win.id))) over = null
    Timer { id: wait; interval: 320; onTriggered: if (root.over) root.peeked(root.over.win, root.over.at) }
    Timer { id: away; interval: 90; onTriggered: if (!root.over) root.peeked(null, 0) }

    readonly property var strip: Niri.strips[Niri.activeOn(output)?.id] ?? null
    readonly property var columns: strip?.columns ?? []
    readonly property real k: strip ? Math.min(1 / 13, room / Math.max(1, strip.total)) : 1 / 13
    readonly property int land: 25

    function tint(app) {
        let hash = 7;
        for (const c of app ?? "")
            hash = (hash * 31 + c.charCodeAt(0)) % 9973;
        return Theme.hues[hash % Theme.hues.length];
    }

    implicitWidth: strip ? strip.total * k : 0
    implicitHeight: land
    visible: columns.length > 0

    Repeater {
        model: ScriptModel { values: root.columns.map(c => c.tiles[0].id) }

        Item {
            id: column
            required property var modelData
            readonly property var info: root.columns.find(c => c.tiles[0].id === modelData) ?? null
            property real born: 0
            Component.onCompleted: born = 1
            Behavior on born { Glide { duration: Motion.slow } }
            opacity: born
            scale: 0.6 + 0.4 * born

            x: (info?.x ?? 0) * root.k
            width: Math.max(4, (info?.width ?? 0) * root.k - 1)
            height: root.implicitHeight
            Behavior on x { Glide { duration: Motion.slow } }
            Behavior on width { Glide { duration: Motion.slow } }

            Repeater {
                model: column.info?.tiles.length ?? 0

                Rectangle {
                    id: tile
                    required property int index
                    readonly property var win: column.info?.tiles[index] ?? null
                    readonly property int count: column.info?.tiles.length ?? 1
                    readonly property color hue: root.tint(win?.app_id)
                    readonly property bool lit: win !== null && win.id === Niri.activeOn(root.output)?.active_window_id

                    width: column.width
                    height: root.land / count - (count > 1 ? 1 : 0)
                    y: index * root.land / count
                    topLeftRadius: index === 0 ? 7 : 2
                    topRightRadius: topLeftRadius
                    bottomLeftRadius: index === count - 1 ? 7 : 2
                    bottomRightRadius: bottomLeftRadius
                    color: win?.is_urgent ? Theme.bad : Qt.alpha(hue, lit ? 1 : hover.hovered ? 0.55 : 0.3)
                    Behavior on color { ColorAnimation { duration: Motion.normal } }

                    AppIcon {
                        anchors.centerIn: parent
                        implicitSize: Math.min(17, tile.height - 1)
                        visible: tile.width > implicitSize + 4 && tile.height > 9
                        app: tile.win?.app_id ?? ""
                        opacity: tile.lit ? 1 : 0.85
                    }
                    HoverHandler {
                        id: hover
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: {
                            if (hovered)
                                root.over = { win: tile.win, at: column.x + column.width / 2 };
                            else if (root.over?.win.id === tile.win?.id)
                                root.over = null;
                        }
                    }
                    TapHandler { onTapped: Niri.focusWindow(tile.win.id) }
                    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: Niri.action("close-window", "--id", String(tile.win.id)) }
                }
            }
        }
    }

    // What is on screen right now.
    Rectangle {
        readonly property real from: Math.max(0, (root.strip?.view ?? 0) * root.k)
        readonly property real to: Math.min(root.width, ((root.strip?.view ?? 0) + (root.strip?.span ?? 0)) * root.k)
        visible: (root.strip?.total ?? 0) > (root.strip?.span ?? 0)
        x: from - 4
        y: -4
        width: to - from + 7
        height: root.land + 7
        radius: 10
        color: "transparent"
        border.width: 1.5
        border.color: Qt.alpha(Theme.text, 0.9)
        Behavior on x { Glide { duration: Motion.slow } }
        Behavior on width { Glide { duration: Motion.slow } }
    }
}
