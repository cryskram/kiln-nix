import QtQuick

// An icon with an optional short text in the bar.
Item {
    id: root
    property string icon
    property string text
    property color tint: Theme.text
    property int size: 19
    property int maxText: 160
    signal tapped
    signal middle
    signal scrolled(real step)

    implicitWidth: row.implicitWidth
    implicitHeight: 34

    Row {
        id: row
        spacing: 5
        anchors.verticalCenter: parent.verticalCenter
        opacity: hover.hovered ? 1 : 0.92
        Icon { visible: root.icon !== ""; text: root.icon; size: root.size; color: root.tint; anchors.verticalCenter: parent.verticalCenter }
        Label { visible: root.text !== ""; text: root.text; size: 14; width: Math.min(implicitWidth, root.maxText); anchors.verticalCenter: parent.verticalCenter }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: root.tapped() }
    TapHandler { acceptedButtons: Qt.MiddleButton; onTapped: root.middle() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => root.scrolled(event.angleDelta.y / 120)
    }
}
