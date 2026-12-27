import QtQuick

// A panel surface; the window that holds it asks niri to blur behind it.
Rectangle {
    radius: 30
    color: Theme.glass
    border.width: 1
    border.color: Qt.alpha(Theme.text, 0.13)
}
