import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

Scope {
    id: root
    readonly property bool secure: lock.secure
    property string entry: ""
    property string problem: ""
    property bool leaving: false

    // The marker outlives a crash, so a restarted shell takes the lock back.
    readonly property string marker: Quickshell.env("XDG_RUNTIME_DIR") + "/horizon.locked"

    function engage() {
        if (leaving) {
            sink.stop();
            leaving = false;
        }
        if (lock.locked)
            return;
        Quickshell.execDetached(["touch", marker]);
        Ui.close();
        entry = "";
        problem = "";
        Ui.locked = true;
        lock.locked = true;
    }

    // The clock sinks below the horizon first; the timer unlocks whatever the picture does.
    function release() {
        leaving = true;
        sink.restart();
    }

    function open() {
        leaving = false;
        lock.locked = false;
        Ui.locked = false;
        entry = "";
        problem = "";
        Quickshell.execDetached(["rm", "-f", marker]);
    }

    Timer { id: sink; interval: Motion.still ? 1 : 300; onTriggered: root.open() }

    Process {
        running: true
        command: ["test", "-e", root.marker]
        onExited: code => { if (code === 0) root.engage(); }
    }

    PamContext {
        id: pam
        config: "horizon"
        onResponseRequiredChanged: if (responseRequired) respond(root.entry)
        onCompleted: result => {
            root.entry = "";
            if (result === PamResult.Success)
                root.release();
            else
                root.problem = result === PamResult.MaxTries ? "Too many tries. Wait a moment." : "That password is not right.";
        }
        onError: { root.entry = ""; root.problem = "The password check failed. Try again."; }
    }

    WlSessionLock {
        id: lock

        WlSessionLockSurface {
            id: surface
            color: Theme.night

            readonly property string file: Ui.saved.wallpaper.split("/").pop()
            readonly property var place: Theme.horizons[file] ?? null
            readonly property real line: height * (place?.line ?? 0.69)
            readonly property bool bright: place?.bright ?? false
            readonly property color ink: bright ? Theme.night : "#fff5ec"
            readonly property int big: Math.round(height * 0.34)
            property real rise: 0
            Component.onCompleted: rise = 1
            Connections { target: root; function onLeavingChanged() { surface.rise = root.leaving ? 0 : 1; } }
            Behavior on rise { NumberAnimation { duration: root.leaving ? 260 : Motion.still ? 0 : 900; easing.type: root.leaving ? Easing.InCubic : Easing.OutCubic } }

            Image {
                id: photo
                anchors.fill: parent
                source: "file://" + Ui.saved.wallpaper
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(surface.width * 1.25, 0)
                NumberAnimation on scale { from: 1.05; to: 1; duration: 900; easing.type: Easing.OutCubic }
            }
            Rectangle {
                anchors.fill: parent
                visible: !surface.bright
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(Theme.night, surface.place ? 0.2 : 0.45) }
                    GradientStop { position: 0.66; color: Qt.alpha(Theme.night, surface.place ? 0.1 : 0.4) }
                    GradientStop { position: 1; color: Qt.alpha(Theme.night, 0.65) }
                }
            }

            Item {
                id: clock
                x: surface.width * 0.057
                y: surface.line - height
                width: face.width
                height: face.baselineOffset
                clip: true
                Label {
                    id: face
                    y: (1 - surface.rise) * height
                    text: Sky.time
                    size: surface.big
                    weight: 800
                    color: surface.ink
                    elide: Text.ElideNone
                }
            }
            Item {
                visible: surface.place !== null
                x: clock.x
                y: surface.line + 5
                width: clock.width
                height: Math.min(surface.big * 0.5, surface.height - y)
                clip: true
                opacity: surface.bright ? 0.28 : 0.34
                Item {
                    width: parent.width
                    height: clock.height
                    transform: Scale { yScale: -0.62; origin.y: clock.height * 0.3827 }
                    clip: true
                    layer.enabled: true
                    layer.effect: MultiEffect { blurEnabled: true; blur: 0.25; blurMax: 32 }
                    Label { y: face.y; text: Sky.time; size: surface.big; weight: 800; elide: Text.ElideNone; color: surface.bright ? Theme.night : Qt.tint(Theme.accent, Qt.alpha(Theme.sun, 0.45)) }
                }
            }

            Label {
                anchors { left: clock.left; leftMargin: 10; bottom: parent.bottom; bottomMargin: surface.height * 0.075 }
                text: Qt.formatDate(Sky.now, "dddd d MMMM") + (Sky.current ? ", " + Sky.temperature + " and " + Sky.summary.toLowerCase() : "")
                size: 24
                color: surface.place?.darkGround ? "#fff5ec" : surface.ink
                opacity: surface.rise
            }

            Column {
                anchors { right: parent.right; rightMargin: surface.width * 0.057; bottom: parent.bottom; bottomMargin: surface.height * 0.06 }
                spacing: 10
                opacity: surface.rise
                Label { anchors.right: parent.right; text: root.problem; color: surface.bright ? "#8a1c3a" : Theme.sun; size: 16; weight: 600 }
                Rectangle {
                    id: box
                    width: 330
                    height: 58
                    radius: 29
                    color: Qt.alpha(Theme.night, 0.78)
                    border.width: 1
                    border.color: Qt.alpha(Theme.text, 0.15)
                    Icon { x: 22; height: parent.height; text: pam.active ? "hourglass_top" : "lock"; size: 23; color: Theme.sun }
                    Label { visible: root.entry === "" && !pam.active; x: 58; anchors.verticalCenter: parent.verticalCenter; text: "Type your password"; color: Theme.dim; size: 16 }
                    Row {
                        x: 60
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 9
                        Repeater { model: Math.min(root.entry.length, 13); Rectangle { width: 11; height: 11; radius: 6; color: "#fff5ec" } }
                    }
                    SequentialAnimation {
                        id: shake
                        loops: 2
                        NumberAnimation { target: slide; property: "x"; to: -9; duration: 50 }
                        NumberAnimation { target: slide; property: "x"; to: 9; duration: 80 }
                        NumberAnimation { target: slide; property: "x"; to: 0; duration: 50 }
                    }
                    transform: Translate { id: slide }
                }
            }
            Connections { target: root; function onProblemChanged() { if (root.problem !== "") shake.restart(); } }

            TextInput {
                id: input
                focus: true
                opacity: 0
                echoMode: TextInput.Password
                enabled: !pam.active && !root.leaving
                Component.onCompleted: forceActiveFocus()
                onEnabledChanged: if (enabled) { text = ""; forceActiveFocus(); }
                onTextEdited: { root.entry = text; root.problem = ""; }
                onAccepted: if (text !== "") pam.start()
                Keys.onEscapePressed: { text = ""; root.entry = ""; }
            }
            MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }
        }
    }
}
