import QtQuick
import Quickshell.Widgets

Item {
    id: root
    readonly property var player: System.player
    implicitHeight: 74

    ClippingRectangle {
        id: cover
        width: 74
        height: 74
        radius: 16
        color: Theme.raised
        Icon { anchors.centerIn: parent; text: "music_note"; size: 30; color: Theme.dim }
        Image { anchors.fill: parent; source: root.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(160, 160) }
    }
    Column {
        x: 90
        width: parent.width - x - controls.width - 10
        spacing: 2
        Label { width: parent.width; text: root.player?.trackTitle || "Nothing playing"; size: 18; weight: 700 }
        Label { width: parent.width; text: root.player?.trackArtist ?? ""; size: 14; color: Theme.dim }
        Item {
            width: parent.width
            height: 20
            visible: root.player?.lengthSupported ?? false
            Rectangle {
                y: 11
                width: parent.width
                height: 5
                radius: 3
                color: Theme.raised
                Rectangle { height: 5; radius: 3; color: Theme.text; width: parent.width * Math.min(1, (root.player?.position ?? 0) / Math.max(1, root.player?.length ?? 1)) }
            }
            TapHandler { onTapped: event => { if (root.player.canSeek) root.player.position = event.position.x / parent.width * root.player.length; } }
        }
    }
    Row {
        id: controls
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: ["skip_previous", root.player?.isPlaying ? "pause" : "play_arrow", "skip_next"]
            Icon {
                required property string modelData
                required property int index
                width: 32
                height: 36
                text: modelData
                size: index === 1 ? 33 : 27
                color: index === 1 ? Theme.sun : Theme.text
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: [() => root.player.previous(), () => root.player.togglePlaying(), () => root.player.next()][parent.index]() }
            }
        }
    }
    Timer { interval: 1000; repeat: true; running: root.visible && (root.player?.isPlaying ?? false); onTriggered: root.player.positionChanged() }
}
