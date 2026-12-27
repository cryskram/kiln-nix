import QtQuick

Rectangle {
    id: root
    property string icon
    property color tint
    property real value
    signal moved(real value)
    signal tapped

    implicitHeight: 48
    radius: 17
    color: Theme.raised

    Rectangle {
        width: Math.max(48, root.width * Math.min(1, root.value))
        height: parent.height
        radius: parent.radius
        color: root.tint
        Behavior on width { enabled: !area.pressed; NumberAnimation { duration: 120 } }
    }
    Icon { x: 15; height: parent.height; text: root.icon; size: 23; color: Theme.night }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        property bool onIcon: false
        onPressed: event => { onIcon = event.x < 46; if (!onIcon) root.moved(event.x / width); }
        onPositionChanged: event => { if (!onIcon) root.moved(Math.max(0, Math.min(1, event.x / width))); }
        onClicked: if (onIcon) root.tapped()
        onWheel: event => root.moved(Math.max(0, Math.min(1, root.value + event.angleDelta.y / 2400)))
    }
}
