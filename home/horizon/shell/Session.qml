import QtQuick
import Quickshell

FocusScope {
    id: root
    property list<Item> cards: [card]
    property int current: 0
    // A mouse that merely rests where the menu opens must not choose for the user.
    property bool moved: false
    property var rest: null
    HoverHandler {
        onPointChanged: {
            const at = point.position;
            if (!root.rest)
                root.rest = at;
            else if (Math.abs(at.x - root.rest.x) + Math.abs(at.y - root.rest.y) > 6)
                root.moved = true;
        }
    }
    readonly property var choices: [
        { icon: "lock", text: "Lock", run: ["horizon-lock"] },
        { icon: "bedtime", text: "Sleep", run: ["systemctl", "suspend"] },
        { icon: "logout", text: "Log out", run: ["niri", "msg", "action", "quit", "--skip-confirmation"] },
        { icon: "restart_alt", text: "Restart", run: ["systemctl", "reboot"] },
        { icon: "power_settings_new", text: "Shut down", run: ["systemctl", "poweroff"] }
    ]

    function choose(index) {
        Ui.close();
        Quickshell.execDetached(choices[index].run);
    }

    focus: true
    Component.onCompleted: forceActiveFocus()
    Keys.onLeftPressed: current = Math.max(0, current - 1)
    Keys.onRightPressed: current = Math.min(choices.length - 1, current + 1)
    Keys.onTabPressed: current = (current + 1) % choices.length
    Keys.onReturnPressed: choose(current)
    Keys.onEnterPressed: choose(current)

    Glass {
        id: card
        anchors.centerIn: parent
        width: row.width + 48
        height: 182
        MouseArea { anchors.fill: parent }
        Row {
            id: row
            anchors.centerIn: parent
            spacing: 6
            Repeater {
                model: root.choices
                Rectangle {
                    id: choice
                    required property var modelData
                    required property int index
                    readonly property bool lit: root.current === index
                    width: 124
                    height: 134
                    radius: 22
                    color: lit ? Theme.sun : "transparent"
                    scale: hit.pressed ? 0.94 : 1
                    Behavior on scale { Glide { duration: Motion.quick } }
                    Behavior on color { ColorAnimation { duration: Motion.normal } }
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 28; text: choice.modelData.icon; size: 42; color: choice.lit ? Theme.night : Theme.text }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; y: 88; text: choice.modelData.text; size: 17; weight: 600; color: choice.lit ? Theme.night : Theme.text }
                    HoverHandler { cursorShape: Qt.PointingHandCursor; readonly property bool chosen: hovered && root.moved; onChosenChanged: if (chosen) root.current = choice.index }
                    TapHandler { id: hit; onTapped: root.choose(choice.index) }
                }
            }
        }
    }
}
