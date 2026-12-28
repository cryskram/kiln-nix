import QtQuick

// SDDM provides sddm, userModel, sessionModel and keyboard.
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: look.night

    property date now: new Date()
    property string problem: ""
    property bool busy: false
    readonly property int hour: now.getHours()
    readonly property string phase: hour >= 5 && hour < 8 ? "dawn" : hour >= 8 && hour < 17 ? "day" : hour >= 17 && hour < 19 ? "dusk" : "night"
    // Chosen once, so the picture does not change while someone types.
    property string file: ""
    readonly property string who: userModel.lastUser || look.user

    Look { id: look }

    Component.onCompleted: {
        const names = look.skies[phase] ?? [];
        const noon = new Date(now - 12 * 3600000);
        const day = Math.floor((noon - noon.getTimezoneOffset() * 60000) / 86400000);
        file = names.length ? names[day % names.length] : look.fallback;
        input.forceActiveFocus();
    }

    // Never leave the field disabled if no answer comes.
    Timer { interval: 15000; running: root.busy; onTriggered: { root.busy = false; input.text = ""; root.problem = "No answer. Try again."; input.forceActiveFocus(); } }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.now = new Date() }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false;
            input.text = "";
            root.problem = "That password is not right.";
            input.forceActiveFocus();
        }
        function onLoginSucceeded() { scene.rise = 0; }
    }

    Waterline {
        id: scene
        anchors.fill: parent
        picture: root.file ? Qt.resolvedUrl("pictures/" + root.file) : ""
        place: look.horizons[root.file] ?? null
        time: Qt.formatDateTime(root.now, "HH:mm")
        foot: Qt.formatDate(root.now, "dddd d MMMM") + ", " + root.who
        night: look.night
        mirror: Qt.tint(look.accent, Qt.alpha(look.sun, 0.45))
        font: look.font
        rise: 0
        Component.onCompleted: rise = 1
        Behavior on rise { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
    }

    PasswordBox {
        id: box
        anchors { right: parent.right; rightMargin: root.width * 0.057; bottom: parent.bottom; bottomMargin: root.height * 0.06 }
        opacity: scene.rise
        count: input.text.length
        busy: root.busy
        problem: root.problem || (keyboard.capsLock ? "Caps Lock is on" : "")
        bright: scene.bright
        night: look.night
        sun: look.sun
        dim: look.dim
        font: look.font
    }

    TextInput {
        id: input
        opacity: 0
        focus: true
        echoMode: TextInput.Password
        enabled: !root.busy
        onTextEdited: root.problem = ""
        onAccepted: {
            if (text === "")
                return;
            root.busy = true;
            sddm.login(root.who, text, sessionModel.lastIndex);
        }
        Keys.onEscapePressed: text = ""
    }
    MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }

    Row {
        anchors { right: parent.right; rightMargin: root.width * 0.057; top: parent.top; topMargin: root.height * 0.05 }
        spacing: 10
        opacity: scene.rise
        Repeater {
            model: [["bedtime", () => sddm.suspend()], ["restart_alt", () => sddm.reboot()], ["power_settings_new", () => sddm.powerOff()]]
            Rectangle {
                id: button
                required property var modelData
                width: 48
                height: 48
                radius: 24
                color: Qt.alpha(look.night, area.containsMouse ? 0.85 : 0.6)
                Text {
                    anchors.centerIn: parent
                    text: button.modelData[0]
                    color: area.containsMouse ? look.sun : look.text
                    font { family: "Material Symbols Rounded"; pixelSize: 23; weight: 500; variableAxes: ({ "FILL": 1 }) }
                    renderType: Text.NativeRendering
                }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: button.modelData[1]() }
            }
        }
    }
}
