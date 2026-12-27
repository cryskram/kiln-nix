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
    property bool compact
    property color iconTint: on ? Theme.sun : Theme.text
    default property alias extra: slot.data
    signal tapped

    implicitHeight: detail ? 60 : 48
    radius: compact ? 14 : 18
    color: lit && !compact ? Qt.alpha(Theme.sun, 0.16) : hover.hovered && !lit ? Qt.alpha(Theme.text, 0.07) : "transparent"

    Behavior on color { ColorAnimation { duration: Motion.quick } }

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.tapped() }
    Icon { visible: root.icon !== "" && root.app === ""; x: 14; width: root.compact ? 26 : 34; height: parent.height; text: root.icon; size: root.compact ? 20 : 23; color: root.iconTint }
    AppIcon { visible: root.app !== ""; x: 14; anchors.verticalCenter: parent.verticalCenter; implicitSize: root.compact ? 26 : 34; icon: root.app }
    Column {
        x: root.compact ? 52 : 62
        width: parent.width - x - 20 - Math.max(trailing.implicitWidth, slot.childrenRect.width)
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        Label { width: parent.width; text: root.title; size: root.compact ? 14 : 17; weight: root.lit || root.on ? 700 : 500 }
        Label { width: parent.width; text: root.detail; size: root.compact ? 12 : 13; color: Theme.dim; visible: text !== "" }
    }
    Label { id: trailing; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } text: root.trail; size: 13; color: Theme.dim }
    Item { id: slot; anchors { right: parent.right; rightMargin: 12 } width: childrenRect.width; height: parent.height }
}
