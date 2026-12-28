import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets

// A strip of wallpapers; the desktop behind it changes as you move.
FocusScope {
    id: root
    property list<Item> cards: [card]
    property var files: []

    focus: true
    Component.onCompleted: list.forceActiveFocus()
    Component.onDestruction: Ui.trial = ""

    // The first card is the living sky; any other card ends it.
    function keep() {
        const file = files[list.currentIndex];
        Ui.saved.living = file === "";
        if (file)
            Ui.saved.wallpaper = file;
        Ui.trial = "";
        Ui.close();
    }

    function show(file) {
        Ui.trial = file || Sky.picture;
    }

    Process {
        running: true
        command: ["find", "-L", Theme.wallpaperDir, "-type", "f", "-regextype", "posix-extended", "-iregex", ".*\\.(jpe?g|png)"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.files = [...(Sky.picture ? [""] : []), ...text.trim().split("\n").sort()];
                list.currentIndex = Ui.saved.living && Sky.picture ? 0 : Math.max(0, root.files.indexOf(Ui.saved.wallpaper));
                list.positionViewAtIndex(list.currentIndex, ListView.Center);
            }
        }
    }

    Glass {
        id: card
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
        height: 206
        MouseArea { anchors.fill: parent }

        ListView {
            id: list
            anchors { fill: parent; margins: 18 }
            orientation: ListView.Horizontal
            spacing: 12
            clip: true
            focus: true
            model: root.files
            highlightMoveDuration: Motion.slow
            preferredHighlightBegin: width / 2 - 133
            preferredHighlightEnd: width / 2 + 133
            highlightRangeMode: ListView.ApplyRange
            cacheBuffer: 1200
            Keys.onReturnPressed: root.keep()
            Keys.onEnterPressed: root.keep()
            onCurrentIndexChanged: if (activeFocus && root.files.length) pick.restart()

            delegate: ClippingRectangle {
                id: thumb
                required property string modelData
                required property int index
                width: 266
                height: 150
                radius: 18
                color: Theme.raised
                border.width: ListView.isCurrentItem ? 3 : 0
                scale: ListView.isCurrentItem ? 1 : 0.93
                Behavior on scale { Glide {} }
                border.color: Theme.sun
                Image { anchors.fill: parent; source: "file://" + (thumb.modelData || Sky.picture); sourceSize: Qt.size(400, 0); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Rectangle {
                    visible: thumb.modelData === ""
                    anchors.fill: parent
                    color: Qt.alpha(Theme.night, 0.45)
                    Column {
                        anchors.centerIn: parent
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "routine"; size: 34; color: Theme.glow }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Living sky"; size: 17; weight: 700 }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Follows the sun"; size: 13; color: Theme.soft }
                    }
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: { list.currentIndex = thumb.index; root.show(thumb.modelData); } onDoubleTapped: root.keep() }
            }
        }
        Label { anchors { right: parent.right; rightMargin: 24; bottom: parent.bottom; bottomMargin: 8 } text: "Enter to keep, Escape to go back"; size: 13; color: Theme.dim }
    }
    Timer { id: pick; interval: 250; onTriggered: root.show(root.files[list.currentIndex]) }
}
