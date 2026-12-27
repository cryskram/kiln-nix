import QtQuick

// The administrator password prompt (polkit).
FocusScope {
    id: root
    property var flow
    property list<Item> cards: [card]

    Glass {
        id: card
        anchors.centerIn: parent
        width: 440
        height: column.height + 56
        MouseArea { anchors.fill: parent }
        Column {
            id: column
            x: 30
            y: 28
            width: parent.width - 60
            spacing: 14
            Icon { text: "shield_lock"; size: 40; color: Theme.sun }
            Label { width: parent.width; text: "Password needed"; size: 25; weight: 700 }
            Label { width: parent.width; text: root.flow?.message ?? ""; wrapMode: Text.Wrap; color: Theme.soft }
            Label { width: parent.width; visible: text !== ""; text: root.flow?.supplementaryMessage || (root.flow?.failed ? "That password is not right. Try again." : ""); wrapMode: Text.Wrap; color: Theme.bad }
            Field {
                id: field
                width: parent.width
                hint: "Your password"
                secret: !(root.flow?.responseVisible ?? false)
                enabled: root.flow?.isResponseRequired ?? false
                onEnabledChanged: if (enabled) grab()
                Component.onCompleted: grab()
                onAccepted: text => { root.flow.submit(text); field.text = ""; }
            }
        }
    }
}
