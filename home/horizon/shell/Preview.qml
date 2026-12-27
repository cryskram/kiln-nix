import QtQuick
import Quickshell.Widgets

// The card under the window map; it glides from window to window.
Glass {
    id: root
    property var peek
    property real room
    property string picture
    // Kept while the card fades out.
    property var last: null
    onPeekChanged: if (peek) last = peek

    readonly property var size: last?.win.layout.tile_size ?? [16, 9]

    width: 296
    height: frame.height + 62
    x: Math.max(10, Math.min(room - width - 10, (last?.x ?? 0) - width / 2))
    y: Ui.bar + 8 - 8 * (1 - opacity)
    radius: 16
    opacity: peek ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Motion.normal } }
    Behavior on x { enabled: root.opacity > 0.5; Glide {} }
    Behavior on height { enabled: root.opacity > 0.5; Glide {} }

    ClippingRectangle {
        id: frame
        x: 8
        y: 8
        width: parent.width - 16
        height: Math.max(90, Math.min(200, width * root.size[1] / root.size[0]))
        radius: 10
        color: Theme.raised
        AppIcon { anchors.centerIn: parent; implicitSize: 52; app: root.last?.win.app_id ?? ""; visible: root.picture === "" }
        Image { anchors.fill: parent; source: root.picture; fillMode: Image.PreserveAspectCrop; verticalAlignment: Image.AlignTop; cache: false }
    }
    AppIcon { x: 14; anchors { bottom: parent.bottom; bottomMargin: 13 } implicitSize: 26; app: root.last?.win.app_id ?? "" }
    Label { x: 50; width: parent.width - 64; anchors { bottom: parent.bottom; bottomMargin: 17 } text: root.last?.win.title ?? ""; size: 14; weight: 600 }
}
