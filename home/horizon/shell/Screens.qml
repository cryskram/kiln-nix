import QtQuick

// The Screens page: how they sit together, then scale and resolution for each.
Column {
    id: root
    spacing: 12
    Component.onCompleted: Displays.refresh()

    component Chip: Rectangle {
        id: chip
        property string text
        property bool on
        signal tapped
        width: label.implicitWidth + 24
        height: 34
        radius: 12
        color: on ? Theme.sun : area.containsMouse ? Theme.hover : Theme.raised
        Behavior on color { ColorAnimation { duration: Motion.quick } }
        Label { id: label; anchors.centerIn: parent; text: chip.text; size: 14; weight: 600; color: chip.on ? Theme.night : Theme.text }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.tapped() }
    }

    Label {
        visible: Displays.other === null
        width: parent.width
        leftPadding: 12
        rightPadding: 12
        wrapMode: Text.Wrap
        color: Theme.dim
        text: "Connect a screen to extend or mirror to it. This page opens by itself when you do."
    }

    Grid {
        visible: Displays.other !== null
        columns: 3
        spacing: 8
        Repeater {
            // Each picture: the laptop's place and size, then the other screen's.
            model: [
                { id: "right", text: "Right", a: [14, 24, 28, 18], b: [46, 14, 44, 28] },
                { id: "left", text: "Left", a: [62, 24, 28, 18], b: [14, 14, 44, 28] },
                { id: "above", text: "Above", a: [38, 33, 28, 15], b: [30, 8, 44, 22] },
                { id: "mirror", text: "Mirror", a: [22, 20, 40, 25], b: [42, 11, 40, 25] },
                { id: "laptop", text: "Laptop only", a: [32, 15, 40, 27], b: null },
                { id: "external", text: "External only", a: null, b: [26, 10, 52, 33] }
            ]
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool on: Displays.layout === modelData.id
                width: (root.width - 16) / 3
                height: 86
                radius: 18
                color: on ? Theme.sun : area.containsMouse ? Theme.hover : Theme.raised
                scale: area.pressed ? 0.95 : 1
                Behavior on scale { Glide { duration: Motion.quick } }
                Behavior on color { ColorAnimation { duration: Motion.normal } }

                Item {
                    x: (parent.width - 104) / 2
                    y: 3
                    Repeater {
                        model: [tile.modelData.b, tile.modelData.a]
                        Rectangle {
                            required property var modelData
                            required property int index
                            visible: modelData !== null
                            x: modelData?.[0] ?? 0
                            y: modelData?.[1] ?? 0
                            width: modelData?.[2] ?? 0
                            height: modelData?.[3] ?? 0
                            radius: 4
                            color: Qt.alpha(tile.on ? Theme.night : index ? Theme.calm : Theme.text, index ? 0.9 : 0.45)
                        }
                    }
                }
                Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 9 } text: tile.modelData.text; size: 14; weight: 600; color: tile.on ? Theme.night : Theme.text }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Displays.arrange(tile.modelData.id) }
            }
        }
    }

    Repeater {
        model: Displays.all.filter(o => o.logical)
        Column {
            id: screen
            required property var modelData
            readonly property real scaling: modelData.logical.scale
            readonly property var steps: [1, 1.1, 1.25, 1.5, 1.75, 2]
            readonly property var current: modelData.modes[modelData.current_mode] ?? null
            width: root.width
            leftPadding: 12
            spacing: 8

            Item {
                width: parent.width - 24
                height: 36
                Label { width: parent.width - stepper.width - 10; anchors.verticalCenter: parent.verticalCenter; text: Displays.title(screen.modelData); size: 17; weight: 700 }
                Row {
                    id: stepper
                    anchors.right: parent.right
                    spacing: 6
                    Chip { text: "\u2212"; onTapped: Displays.resize(screen.modelData, "scale", screen.steps.filter(s => s < screen.scaling - 0.01).pop() ?? screen.scaling) }
                    Label { width: 48; anchors.verticalCenter: parent.verticalCenter; horizontalAlignment: Text.AlignHCenter; text: Math.round(screen.scaling * 100) + "%"; size: 15 }
                    Chip { text: "+"; onTapped: Displays.resize(screen.modelData, "scale", screen.steps.find(s => s > screen.scaling + 0.01) ?? screen.scaling) }
                }
            }
            Flow {
                width: parent.width - 24
                spacing: 6
                visible: modes.count > 1
                Repeater {
                    id: modes
                    model: Displays.modes(screen.modelData)
                    Chip {
                        required property var modelData
                        text: modelData.width + " \u00d7 " + modelData.height
                        on: screen.current?.width === modelData.width && screen.current?.height === modelData.height
                        onTapped: Displays.resize(screen.modelData, "mode", modelData.width + "x" + modelData.height + "@" + (modelData.refresh_rate / 1000).toFixed(3))
                    }
                }
            }
        }
    }
}
