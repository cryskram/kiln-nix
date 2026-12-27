import QtQuick

// A one-line text field.
Rectangle {
    id: root
    property string hint
    property bool secret
    property alias text: input.text
    signal accepted(string text)

    function grab() {
        input.text = "";
        input.forceActiveFocus();
    }

    function clear() {
        input.text = "";
    }

    implicitHeight: 48
    radius: 17
    color: Theme.raised
    border.width: input.activeFocus ? 2 : 0
    border.color: Theme.sun

    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 18; rightMargin: 18 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.text
        clip: true
        font.family: Theme.font
        font.pixelSize: 17
        echoMode: root.secret ? TextInput.Password : TextInput.Normal
        selectionColor: Theme.sun
        onAccepted: root.accepted(text)
    }
    Label { anchors.verticalCenter: parent.verticalCenter; x: 18; text: root.hint; color: Theme.dim; visible: input.text === "" }
}
