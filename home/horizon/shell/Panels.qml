import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

// One full-screen, see-through window that holds whichever panel is open.
Scope {
    id: root
    readonly property string wanted: polkit.isActive ? "password" : Ui.panel

    PolkitAgent { id: polkit }

    // Follows the card's place in the layout, not the slide it opens with.
    component CardRegion: Region {
        property Item card
        x: card?.x ?? 0
        y: card?.y ?? 0
        width: card?.width ?? 0
        height: card?.height ?? 0
        radius: 30
    }

    LazyLoader {
        active: root.wanted !== "" && !Ui.locked

        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "horizon-panel"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            anchors { top: true; bottom: true; left: true; right: true }

            readonly property var cards: loader.item?.cards ?? []
            BackgroundEffect.blurRegion: Region {
                CardRegion { card: win.cards[0] ?? null }
                CardRegion { card: win.cards[1] ?? null }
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
                opacity: root.wanted === "day" ? 0 : 0.5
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
                    anchors.fill: parent
                    focus: true
                    transform: Translate { id: lift }
                    sourceComponent: ({ day: day, launcher: launcher, session: session, wallpaper: wallpaper, password: password })[root.wanted] ?? null
                    // Panels rise from below, the way the sun does.
                    onLoaded: rise.restart()
                    ParallelAnimation {
                        id: rise
                        NumberAnimation { target: lift; property: "y"; from: 22; to: 0; duration: 240; easing.type: Easing.OutCubic }
                        NumberAnimation { target: loader; property: "opacity"; from: 0; to: 1; duration: 160 }
                    }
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
