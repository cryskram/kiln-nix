import QtQuick

// Bars that move with what is playing, newest in the middle.
Row {
    id: root
    property color tint
    property int bars: 5
    spacing: 2
    height: 16
    Repeater {
        model: root.bars
        Rectangle {
            required property int index
            readonly property int age: Math.abs(index - Math.floor(root.bars / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            radius: 1.5
            height: 3 + (root.height - 3) * Math.min(1, (System.levels[age] ?? 0) * (1 - age * 0.12))
            color: root.tint
        }
    }
}
