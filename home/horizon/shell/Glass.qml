import QtQuick
import QtQuick.Effects

// A panel surface; the window that holds it asks niri to blur behind it.
Rectangle {
    id: root
    property bool shadow: true

    radius: 30
    color: Theme.glass

    // Lifts the panel off windows as dark as itself.
    RectangularShadow {
        anchors.fill: parent
        z: -1
        visible: root.shadow
        radius: root.radius
        blur: 34
        offset.y: 6
        color: Qt.alpha(Theme.night, 0.6)
    }
}
