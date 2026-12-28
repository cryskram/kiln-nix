import QtQuick
import QtQuick.Shapes

// A gauge: the arc is how much is used, the notch is how much of the time has passed.
Item {
    id: root
    property real value
    property real passed: -1
    property color tint
    property real thick: 9
    property real shown: value
    Behavior on shown { Glide { duration: Motion.slow * 2 } }

    readonly property real r: (width - thick) / 2

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.raised
            strokeWidth: root.thick
            fillColor: "transparent"
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: root.shown > 0.004 ? root.tint : "transparent"
            strokeWidth: root.thick
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: root.width / 2; centerY: root.height / 2; radiusX: root.r; radiusY: root.r; startAngle: -90; sweepAngle: 359.9 * Math.min(1, root.shown) }
        }
    }
    Item {
        visible: root.passed >= 0
        anchors.fill: parent
        rotation: 360 * root.passed
        Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -2; width: 3; height: root.thick + 4; radius: 2; color: Theme.text }
    }
}
