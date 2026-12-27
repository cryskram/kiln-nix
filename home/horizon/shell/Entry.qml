import QtQuick

// One line in a list: icon, title, detail.
Rectangle {
    id: root
    property string icon
    property string app
    property string title
    property string detail
    property string trail
    property bool on
    property bool lit
    property color iconTint: on ? Theme.sun : Theme.text
    default property alias extra: slot.data
    signal tapped

    implicitHeight: detail ? 60 : 48
    radius: 18
    color: lit ? Qt.alpha(Theme.sun, 0.16) : hover.hovered ? Qt.alpha(Theme.text, 0.07) : "transparent"

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.tapped() }
    Icon { visible: root.icon !== "" && root.app === ""; x: 14; width: 34; height: parent.height; text: root.icon; size: 23; color: root.iconTint }
    AppIcon { visible: root.app !== ""; x: 14; anchors.verticalCenter: parent.verticalCenter; implicitSize: 34; icon: root.app }
    Column {
        x: 62
        width: parent.width - x - 20 - Math.max(trailing.implicitWidth, slot.childrenRect.width)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Label { width: parent.width; text: root.title; size: 17; weight: root.lit || root.on ? 700 : 500 }
        Label { width: parent.width; text: root.detail; size: 13; color: Theme.dim; visible: text !== "" }
    }
    Label { id: trailing; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: root.trail; size: 13; color: Theme.dim }
    Item { id: slot; anchors { right: parent.right; rightMargin: 12 } width: childrenRect.width; height: parent.height }
}
