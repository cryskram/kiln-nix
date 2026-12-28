import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

// One full-screen, see-through window that holds whichever panel is open.
Scope {
    id: root
    readonly property string wanted: polkit.isActive ? "password" : Ui.panel
    property string shown: ""
    property bool ready: false
    property real progress: 0

    // How far away each panel starts, and the point it grows from.
    readonly property var move: ({
        day: { y: -22, scale: 0.96, from: Item.TopRight },
        launcher: { y: -10, scale: 0.95, from: Item.Top },
        wallpaper: { y: 90, scale: 1, from: Item.Bottom }
    })[shown] ?? { y: 0, scale: 0.92, from: Item.Center }
    readonly property real zoom: move.scale + (1 - move.scale) * progress
    readonly property real drop: move.y * (1 - progress)

    onWantedChanged: {
        if (wanted === "") {
            enter.stop();
            leave.restart();
            return;
        }
        leave.stop();
        if (shown !== wanted) {
            progress = 0;
            shown = wanted;
        }
        if (ready)
            enter.restart();
    }

    NumberAnimation { id: enter; target: root; property: "progress"; to: 1; duration: Motion.slow; easing.type: Motion.enter }
    NumberAnimation { id: leave; target: root; property: "progress"; to: 0; duration: Motion.quick; easing.type: Motion.leave; onFinished: root.shown = "" }

    PolkitAgent { id: polkit }

    LazyLoader {
        active: root.shown !== "" && !Ui.locked

        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "horizon-panel"
            WlrLayershell.keyboardFocus: root.wanted === "" ? WlrKeyboardFocus.None : WlrKeyboardFocus.Exclusive
            anchors { top: true; bottom: true; left: true; right: true }
            mask: root.wanted === "" ? nothing : null

            readonly property var cards: loader.item?.cards ?? []
            Region { id: nothing }
            BackgroundEffect.blurRegion: Region {
                CardRegion { card: win.cards[0] ?? null }
                CardRegion { card: win.cards[1] ?? null }
            }

            Component.onCompleted: { root.ready = true; if (root.wanted !== "") enter.restart(); }
            Component.onDestruction: root.ready = false

            component CardRegion: Region {
                property Item card
                readonly property bool on: card !== null && root.progress > 0.35
                x: on ? loader.originX + (card.x - loader.originX) * root.zoom + 1 : 0
                y: on ? loader.originY + (card.y - loader.originY) * root.zoom + root.drop + 1 : 0
                width: on ? card.width * root.zoom - 2 : 0
                height: on ? card.height * root.zoom - 2 : 0
                radius: 29
            }

            function dismiss() {
                if (root.wanted === "password")
                    polkit.flow.cancelAuthenticationRequest();
                else
                    Ui.close();
            }

            Rectangle {
                anchors.fill: parent
                color: Theme.night
                opacity: (root.shown === "day" ? 0 : 0.5) * root.progress
            }
            MouseArea {
                anchors.fill: parent
                onClicked: win.dismiss()
            }

            FocusScope {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: win.dismiss()

                Loader {
                    id: loader
                    readonly property real originX: root.move.from === Item.TopRight ? width : width / 2
                    readonly property real originY: root.move.from === Item.Center ? height / 2 : root.move.from === Item.Bottom ? height : 0
                    anchors.fill: parent
                    focus: true
                    opacity: Math.min(1, root.progress * 1.8)
                    transform: [
                        Scale { origin.x: loader.originX; origin.y: loader.originY; xScale: root.zoom; yScale: root.zoom },
                        Translate { y: root.drop }
                    ]
                    sourceComponent: ({ day: day, launcher: launcher, session: session, wallpaper: wallpaper, password: password })[root.shown] ?? null
                }
            }

            Component { id: day; Day {} }
            Component { id: launcher; Launcher {} }
            Component { id: session; Session {} }
            Component { id: wallpaper; Wallpapers {} }
            Component { id: password; Password { flow: polkit.flow } }
        }
    }
}
