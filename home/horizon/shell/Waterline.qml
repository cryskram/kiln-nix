import QtQuick
import QtQuick.Effects

// A picture whose horizon carries the time, mirrored in its water. Shared by the lock and login screens,
// so it uses nothing from the shell.
Item {
    id: root
    property url picture
    property var place: null
    property string time
    property string foot
    property real rise: 1
    property color night
    property color mirror
    property string font

    readonly property bool bright: place?.bright ?? false
    readonly property real line: height * (place?.line ?? 0.69)
    readonly property color ink: bright ? night : "#fff5ec"
    readonly property int big: Math.round(height * 0.34)

    component Digits: Text {
        text: root.time
        font.family: root.font
        font.pixelSize: root.big
        font.weight: 800
        font.variableAxes: ({ "opsz": 96 })
    }

    Image {
        anchors.fill: parent
        source: root.picture
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width * 1.25, 0)
        NumberAnimation on scale { from: 1.05; to: 1; duration: 900; easing.type: Easing.OutCubic }
    }
    Rectangle {
        anchors.fill: parent
        visible: !root.bright
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(root.night, root.place ? 0.2 : 0.45) }
            GradientStop { position: 0.66; color: Qt.alpha(root.night, root.place ? 0.1 : 0.4) }
            GradientStop { position: 1; color: Qt.alpha(root.night, 0.65) }
        }
    }

    Item {
        id: clock
        x: root.width * 0.057
        y: root.line - height
        width: face.width
        height: face.baselineOffset
        clip: true
        Digits { id: face; y: (1 - root.rise) * height; color: root.ink }
    }
    Item {
        visible: root.place !== null
        x: clock.x
        y: root.line + 5
        width: clock.width
        height: Math.min(root.big * 0.5, root.height - y)
        clip: true
        opacity: root.bright ? 0.28 : 0.34
        Item {
            width: parent.width
            height: clock.height
            transform: Scale { yScale: -0.62; origin.y: clock.height * 0.3827 }
            clip: true
            layer.enabled: true
            layer.effect: MultiEffect { blurEnabled: true; blur: 0.25; blurMax: 32 }
            Digits { y: face.y; color: root.bright ? root.night : root.mirror }
        }
    }

    Text {
        anchors { left: clock.left; leftMargin: 10; bottom: parent.bottom; bottomMargin: root.height * 0.075 }
        text: root.foot
        font.family: root.font
        font.pixelSize: 24
        font.weight: 500
        color: root.place?.darkGround ? "#fff5ec" : root.ink
        opacity: root.rise
    }
}
