import QtQuick
import QtQuick.Effects
import Quickshell.Widgets

// What is playing, on a card lit by its cover.
Item {
    id: root
    readonly property var player: System.player
    readonly property string art: player?.trackArtUrl ?? ""
    implicitHeight: 98

    ClippingRectangle {
        anchors.fill: parent
        radius: 22
        color: Theme.raised
        Image { id: glow; anchors.fill: parent; source: root.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(64, 64); visible: false }
        MultiEffect {
            anchors.fill: parent
            source: glow
            blurEnabled: true
            blur: 1
            blurMax: 48
            saturation: 0.35
            opacity: glow.status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Motion.slow * 2 } }
        }
        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.night, root.art ? 0.52 : 0) }
    }

    Item {
        anchors { fill: parent; margins: 12 }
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
            Label { width: parent.width; text: root.player?.trackArtist ?? ""; size: 14; color: Theme.soft }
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
}
