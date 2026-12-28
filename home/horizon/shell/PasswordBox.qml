import QtQuick

// The password field of the lock and login screens: dots only, and it shakes when the answer is no.
Column {
    id: root
    property int count
    property bool busy
    property string problem
    property bool bright
    property color night
    property color sun
    property color dim
    property string font

    spacing: 10
    onProblemChanged: if (problem !== "") shake.restart()

    Text { anchors.right: parent.right; text: root.problem; color: root.bright ? "#8a1c3a" : root.sun; font { family: root.font; pixelSize: 16; weight: 600 } }
    Rectangle {
        width: 330
        height: 58
        radius: 29
        color: Qt.alpha(root.night, 0.78)
        transform: Translate { id: slide }
        Text {
            x: 22
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: root.busy ? "hourglass_top" : "lock"
            color: root.sun
            font { family: "Material Symbols Rounded"; pixelSize: 23; weight: 500; variableAxes: ({ "FILL": 1 }) }
            renderType: Text.NativeRendering
        }
        Text { visible: root.count === 0 && !root.busy; x: 58; anchors.verticalCenter: parent.verticalCenter; text: "Type your password"; color: root.dim; font { family: root.font; pixelSize: 16; weight: 500 } }
        Row {
            x: 60
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            Repeater {
                model: Math.min(root.count, 13)
                Rectangle {
                    width: 11
                    height: 11
                    radius: 6
                    color: "#fff5ec"
                    NumberAnimation on scale { from: 0; to: 1; duration: 120; easing.type: Easing.OutBack }
                }
            }
        }
    }
    SequentialAnimation {
        id: shake
        loops: 2
        NumberAnimation { target: slide; property: "x"; to: -9; duration: 50 }
        NumberAnimation { target: slide; property: "x"; to: 9; duration: 80 }
        NumberAnimation { target: slide; property: "x"; to: 0; duration: 50 }
    }
}
