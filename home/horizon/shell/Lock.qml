import QtQuick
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

            property real rise: 0
            Component.onCompleted: rise = 1
            Connections { target: root; function onLeavingChanged() { surface.rise = root.leaving ? 0 : 1; } }
            Behavior on rise { NumberAnimation { duration: root.leaving ? 260 : Motion.still ? 0 : 900; easing.type: root.leaving ? Easing.InCubic : Easing.OutCubic } }

            Waterline {
                id: scene
                anchors.fill: parent
                picture: "file://" + Ui.wallpaper
                place: Theme.horizons[Ui.wallpaper.split("/").pop()] ?? null
                time: Sky.time
                foot: Qt.formatDate(Sky.now, "dddd d MMMM") + (Sky.current ? ", " + Sky.temperature + " and " + Sky.summary.toLowerCase() : "")
                rise: surface.rise
                night: Theme.night
                mirror: Qt.tint(Theme.accent, Qt.alpha(Theme.sun, 0.45))
                font: Theme.font
            }
            PasswordBox {
                anchors { right: parent.right; rightMargin: surface.width * 0.057; bottom: parent.bottom; bottomMargin: surface.height * 0.06 }
                opacity: surface.rise
                count: root.entry.length
                busy: pam.active
                problem: root.problem
                bright: scene.bright
                night: Theme.night
                sun: Theme.sun
                dim: Theme.dim
                font: Theme.font
            }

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
