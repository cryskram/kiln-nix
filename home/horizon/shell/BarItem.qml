import QtQuick

// An icon with an optional short text in the bar.
Item {
    id: root
    property string icon
    property string text
    property real ring: -1
    property bool wave: false
    property color tint: Theme.text
    property int size: 19
    property int maxText: 160
    signal tapped
    signal middle
    signal scrolled(real step)

    implicitWidth: row.implicitWidth
    implicitHeight: 34
    scale: press.pressed ? 0.9 : 1
    Behavior on scale { Glide { duration: Motion.quick } }
    onVisibleChanged: if (visible) appear.restart()
    NumberAnimation { id: appear; target: root; property: "opacity"; from: 0; to: 1; duration: Motion.slow }

    Row {
        id: row
        spacing: 5
        anchors.verticalCenter: parent.verticalCenter
        opacity: hover.hovered ? 1 : 0.88
        Behavior on opacity { NumberAnimation { duration: Motion.quick } }
        Wave { visible: root.wave; tint: root.tint; anchors.verticalCenter: parent.verticalCenter }
        Ring { visible: root.ring >= 0; width: 17; height: 17; thick: 3.5; value: Math.max(0, root.ring); tint: root.tint; anchors.verticalCenter: parent.verticalCenter }
        Icon { visible: root.icon !== ""; text: root.icon; size: root.size; color: root.tint; anchors.verticalCenter: parent.verticalCenter }
        Label { visible: root.text !== ""; text: root.text; size: 14; width: Math.min(implicitWidth, root.maxText); anchors.verticalCenter: parent.verticalCenter }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: press; onTapped: root.tapped() }
    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.middle() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.scrolled(event.angleDelta.y / 120)
    }
}
