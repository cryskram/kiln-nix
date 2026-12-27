import QtQuick

// Round when off, square when on. The chevron opens the page with the details.
Rectangle {
    id: root
    property string icon
    property string text
    property bool on
    property string page
    signal tapped

    readonly property color ink: on ? Theme.night : Theme.text

    width: 186
    height: 50
    radius: on ? 16 : 25
    color: on ? Theme.calm : hover.hovered ? Theme.hover : Theme.raised
    scale: press.pressed ? 0.96 : 1
    Behavior on scale { Glide { duration: Motion.quick } }
    Behavior on radius { Glide {} }
    Behavior on color { ColorAnimation { duration: Motion.normal } }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; onTapped: root.tapped() }
    Icon { x: 16; height: parent.height; text: root.icon; size: 21; color: root.ink }
    Label { x: 46; width: parent.width - x - (root.page ? 34 : 14); anchors.verticalCenter: parent.verticalCenter; text: root.text; weight: 600; color: root.ink }
    Icon {
        visible: root.page !== ""
        anchors.right: parent.right
        width: 36
        height: parent.height
        text: "chevron_left"
        color: root.ink
        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Ui.page = root.page }
    }
}
