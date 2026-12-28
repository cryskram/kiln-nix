import QtQuick
import Quickshell
import Quickshell.Wayland

// Volume, microphone and brightness changes.
PanelWindow {
    id: win
    property string icon
    property real value
    property bool ready: false
    property bool shown: false
    property real progress: shown ? 1 : 0
    Behavior on progress { Glide { duration: win.shown ? Motion.slow : Motion.normal } }

    function show(name, level) {
        if (!ready || Ui.panel === "day")
            return;
        icon = name;
        value = level;
        shown = true;
        hide.restart();
    }

    screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
    visible: progress > 0
    color: "transparent"
    implicitWidth: 380
    implicitHeight: 150
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "horizon-osd"
    anchors { bottom: true }
    margins { bottom: 24 }
    BackgroundEffect.blurRegion: Region { x: card.x + 1; y: card.y + 1; width: win.progress > 0.4 ? card.width - 2 : 0; height: win.progress > 0.4 ? card.height - 2 : 0; radius: 31 }

    Connections {
        target: System
        function onVolumeChanged() { win.show(System.volumeIcon, System.volume); }
        function onMutedChanged() { win.show(System.volumeIcon, System.muted ? 0 : System.volume); }
        function onMicMutedChanged() { win.show(System.micMuted ? "mic_off" : "mic", System.micMuted ? 0 : 1); }
        function onBrightnessAsked() { win.show("light_mode", System.brightness); }
        // A new output reports its own level; that is not a change worth showing.
        function onSinkChanged() { win.ready = false; settle.restart(); }
        function onSourceChanged() { win.ready = false; settle.restart(); }
    }
    Timer { id: settle; interval: 1500; running: true; onTriggered: win.ready = true }
    Timer { id: hide; interval: 1400; onTriggered: win.shown = false }

    Glass {
        id: card
        x: 40
        width: 300
        height: 64
        y: 30 + 46 * (1 - win.progress)
        opacity: win.progress
        radius: 32
        Icon { x: 22; height: parent.height; text: win.icon; size: 25; color: Theme.sun }
        Rectangle {
            x: 64
            width: parent.width - 134
            height: 8
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.raised
            Rectangle { height: 8; radius: 4; color: Theme.sun; width: parent.width * Math.min(1, win.value); Behavior on width { Glide { duration: Motion.quick } } }
        }
        Label { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } text: Math.round(win.value * 100); size: 17; weight: 700 }
    }
}
