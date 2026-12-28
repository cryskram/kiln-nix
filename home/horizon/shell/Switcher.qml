import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets

// Alt+Tab: windows by last use. niri sends each Tab; letting go of Alt picks.
PanelWindow {
    id: root
    property var list: []
    property int current: 0
    property bool open: false
    property real progress: 0

    function step(by) {
        if (Ui.locked)
            return;
        if (!open) {
            const when = w => (w.focus_timestamp?.secs ?? 0) + (w.focus_timestamp?.nanos ?? 0) / 1e9;
            list = Object.values(Niri.windows).sort((a, b) => (b.id === Niri.focusedId) - (a.id === Niri.focusedId) || when(b) - when(a));
            if (list.length === 0)
                return;
            Ui.close();
            current = 0;
            open = true;
            visible = true;
            held.running = true;
            show.restart();
        }
        current = (current + by + list.length) % list.length;
    }

    function finish(pick) {
        if (!open)
            return;
        open = false;
        show.stop();
        hide.restart();
        if (pick && Niri.windows[list[current]?.id])
            Niri.focusWindow(list[current].id);
    }

    // A quick tap lets go of Alt before this window can hear it, so ask the keyboard once.
    Process {
        id: held
        command: ["horizon-alt-held"]
        onExited: code => { if (code === 1) root.finish(true); }
    }

    SequentialAnimation {
        id: show
        PauseAnimation { duration: 90 }
        NumberAnimation { target: root; property: "progress"; to: 1; duration: Motion.normal; easing.type: Motion.enter }
    }
    NumberAnimation { id: hide; target: root; property: "progress"; to: 0; duration: Motion.quick; easing.type: Motion.leave; onFinished: if (!root.open) root.visible = false }

    visible: false
    screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "horizon-switcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    anchors { top: true; bottom: true; left: true; right: true }
    BackgroundEffect.blurRegion: Region {
        x: card.x + 1
        y: card.y + 1
        width: root.progress > 0.35 ? card.width - 2 : 0
        height: root.progress > 0.35 ? card.height - 2 : 0
        radius: 29
    }

    Rectangle { anchors.fill: parent; color: Theme.night; opacity: 0.4 * root.progress }
    MouseArea { anchors.fill: parent; onClicked: root.finish(false) }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onReleased: event => { if (event.key === Qt.Key_Alt || event.key === Qt.Key_Meta) root.finish(true); }
        Keys.onPressed: event => {
            const by = ({ [Qt.Key_Right]: 1, [Qt.Key_Down]: 1, [Qt.Key_Tab]: 1, [Qt.Key_Left]: -1, [Qt.Key_Up]: -1, [Qt.Key_Backtab]: -1 })[event.key];
            if (by)
                root.step(by);
            else if (event.key === Qt.Key_Escape)
                root.finish(false);
            else if (event.key === Qt.Key_Return)
                root.finish(true);
        }

        Glass {
            id: card
            anchors.centerIn: parent
            width: Math.min(root.width - 80, strip.contentWidth + 36)
            height: 250
            opacity: root.progress

            ListView {
                id: strip
                anchors { fill: parent; leftMargin: 18; rightMargin: 18; topMargin: 18; bottomMargin: 18 }
                orientation: ListView.Horizontal
                spacing: 6
                clip: true
                interactive: false
                model: root.list
                currentIndex: root.current
                highlightMoveDuration: Motion.normal
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: width / 2 - 120
                preferredHighlightEnd: width / 2 + 120
                highlight: Rectangle { radius: 20; color: Theme.sun }

                delegate: Item {
                    id: slot
                    required property var modelData
                    required property int index
                    readonly property bool lit: index === root.current
                    readonly property string picture: Ui.shots[modelData.id] ?? ""
                    width: 240
                    height: strip.height

                    ClippingRectangle {
                        x: 8
                        y: 8
                        width: parent.width - 16
                        height: parent.height - 56
                        radius: 14
                        color: Theme.raised
                        AppIcon { anchors.centerIn: parent; implicitSize: 60; app: slot.modelData.app_id ?? ""; visible: slot.picture === "" }
                        Image { anchors.fill: parent; source: slot.picture; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop; cache: false; asynchronous: true }
                    }
                    AppIcon { x: 14; anchors { bottom: parent.bottom; bottomMargin: 12 } implicitSize: 24; app: slot.modelData.app_id ?? "" }
                    Label { x: 46; width: parent.width - 58; anchors { bottom: parent.bottom; bottomMargin: 15 } text: slot.modelData.title ?? ""; size: 14; weight: 600; color: slot.lit ? Theme.night : Theme.text }
                    TapHandler { onTapped: { root.current = slot.index; root.finish(true); } }
                }
            }
        }
    }
}
