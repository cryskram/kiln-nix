import QtQuick

// This week; click the header row to see the whole month, scroll to change it.
Item {
    id: root
    property bool month: false
    property int shift: 0
    readonly property date shown: new Date(Sky.now.getFullYear(), Sky.now.getMonth() + shift, shift === 0 ? Sky.now.getDate() : 1)
    readonly property date first: {
        const d = new Date(shown);
        if (month)
            d.setDate(1);
        d.setDate(d.getDate() - (d.getDay() + 6) % 7);
        return d;
    }

    implicitHeight: 24 + 38 * (month ? 6 : 1)
    Behavior on implicitHeight { Glide { duration: Motion.slow } }
    clip: true

    Grid {
        id: grid
        columns: 7
        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            Label {
                required property string modelData
                width: root.width / 7
                height: 24
                text: modelData
                size: 13
                color: Theme.dim
                horizontalAlignment: Text.AlignHCenter
            }
        }
        Repeater {
            model: root.month ? 42 : 7
            Item {
                id: cell
                required property int index
                readonly property date day: new Date(root.first.getFullYear(), root.first.getMonth(), root.first.getDate() + index)
                readonly property bool today: day.toDateString() === Sky.now.toDateString()
                width: root.width / 7
                height: 38
                Rectangle { anchors.centerIn: parent; width: 36; height: 36; radius: 18; color: Theme.sun; visible: cell.today }
                Label {
                    anchors.centerIn: parent
                    text: cell.day.getDate()
                    size: 17
                    weight: cell.today ? 700 : 500
                    color: cell.today ? Theme.night : cell.day.getMonth() === root.shown.getMonth() ? Theme.text : Theme.dim
                }
            }
        }
    }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: { root.month = !root.month; root.shift = 0; } }
    WheelHandler { onWheel: event => { if (root.month) root.shift += event.angleDelta.y > 0 ? -1 : 1; } }
    Label {
        visible: root.shift !== 0
        text: Qt.formatDate(root.shown, "MMMM yyyy")
        size: 12
        color: Theme.sun
        anchors.horizontalCenter: parent.horizontalCenter
        y: 5
    }
}
