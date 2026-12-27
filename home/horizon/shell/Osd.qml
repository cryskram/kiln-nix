import QtQuick
import Quickshell
import Quickshell.Wayland

// Volume, microphone and brightness changes.
PanelWindow {
    id: win
    property string icon
    property real value
    property bool ready: false

    function show(name, level) {
        if (!ready || Ui.panel === "day")
            return;
        icon = name;
        value = level;
        Ui.level = { icon: name, value: level };
        hide.restart();
    }

    screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
    visible: Ui.level !== null && !Ui.saved.island
    color: "transparent"
    implicitWidth: 300
    implicitHeight: 64
    exclusionMode: ExclusionMode.Ignore
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "horizon-osd"
    anchors { bottom: true }
    margins { bottom: 70 }
    BackgroundEffect.blurRegion: Region { item: card; radius: 32 }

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
    Timer { id: hide; interval: 1400; onTriggered: Ui.level = null }

    Glass {
        id: card
        anchors.fill: parent
        radius: 32
        Icon { x: 22; height: parent.height; text: win.icon; size: 25; color: Theme.sun }
        Rectangle {
            x: 64
            width: parent.width - 134
            height: 8
            radius: 4
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.raised
            Rectangle { height: 8; radius: 4; color: Theme.sun; width: parent.width * Math.min(1, win.value); Behavior on width { NumberAnimation { duration: 100 } } }
        }
        Label { anchors { right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter } text: Math.round(win.value * 100); size: 17; weight: 700 }
    }
}
