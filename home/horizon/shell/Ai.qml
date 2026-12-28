import QtQuick

// The AI page: who is waiting, then each plan's limits.
Column {
    id: root
    spacing: 14

    Column {
        visible: Usage.waiting.length + Usage.working.length > 0
        width: parent.width
        spacing: 4
        Repeater {
            model: [...Usage.waiting, ...Usage.working]
            Entry {
                required property var modelData
                readonly property bool asks: modelData.status === "waiting"
                width: root.width
                icon: asks ? "front_hand" : "progress_activity"
                title: modelData.name || modelData.folder || "Claude Code"
                detail: (asks ? "Waiting for you" : "Working") + (modelData.name && modelData.folder ? " in " + modelData.folder : "")
                lit: asks
                iconTint: asks ? Theme.sun : Theme.soft
                onTapped: Usage.visit(modelData)
            }
        }
    }

    Label {
        visible: Usage.entries.length === 0
        width: parent.width
        leftPadding: 12
        rightPadding: 12
        wrapMode: Text.Wrap
        color: Theme.dim
        text: Usage.busy ? "Asking for your usage" : "No usage yet. Sign in to Claude or OpenCode in a terminal first."
    }

    Repeater {
        model: Usage.entries
        Rectangle {
            id: plan
            required property var modelData
            readonly property var windows: Usage.windows(modelData)
            readonly property var worst: windows.slice().sort((a, b) => Usage.strain(b) - Usage.strain(a))[0] ?? null
            width: root.width
            height: body.height + 32
            radius: 22
            color: Theme.raised

            Column {
                id: body
                x: 16
                y: 16
                width: parent.width - 32
                spacing: 14

                Item {
                    width: parent.width
                    height: title.height
                    Label { id: title; text: plan.modelData.display_name || plan.modelData.id; size: 18; weight: 700 }
                    Label { anchors { right: parent.right; baseline: title.baseline } text: (plan.modelData.plan ?? "").replace(plan.modelData.display_name + " ", ""); size: 13; color: Theme.dim }
                }

                Label { visible: !!plan.modelData.error; width: parent.width; wrapMode: Text.Wrap; text: Usage.trouble(plan.modelData); size: 14; color: Theme.sun }
                Label { visible: !!plan.modelData.incident; width: parent.width; wrapMode: Text.Wrap; text: "The provider reports a problem with its service right now."; size: 14; color: Theme.sun }

                Row {
                    visible: plan.windows.length > 0
                    Repeater {
                        model: plan.windows.slice(0, 2)
                        Column {
                            id: gauge
                            required property var modelData
                            width: body.width / 2
                            spacing: 8
                            Ring {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: 96
                                height: 96
                                value: gauge.modelData.percent / 100
                                passed: gauge.modelData.window_secs ? 1 - Usage.left(gauge.modelData) / gauge.modelData.window_secs : -1
                                tint: Usage.tint(gauge.modelData)
                                Label { anchors.centerIn: parent; text: Math.round(gauge.modelData.percent) + "%"; size: 23; weight: 700 }
                            }
                            Column {
                                width: parent.width
                                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Usage.name(gauge.modelData); size: 15; weight: 600 }
                                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: !!gauge.modelData.reset_at; text: "resets in " + Usage.span(Usage.left(gauge.modelData)); size: 13; color: Theme.dim }
                            }
                        }
                    }
                }

                Repeater {
                    model: plan.windows.slice(2)
                    Item {
                        id: meter
                        required property var modelData
                        width: body.width
                        height: 30
                        Label { width: parent.width - 60; text: Usage.name(meter.modelData); size: 14; color: Theme.soft }
                        Label { anchors.right: parent.right; text: Math.round(meter.modelData.percent) + "%"; size: 14; weight: 600 }
                        Rectangle {
                            y: 23
                            width: parent.width
                            height: 6
                            radius: 3
                            color: Theme.raised
                            Rectangle { height: 6; radius: 3; width: parent.width * Math.min(1, meter.modelData.percent / 100); color: Usage.tint(meter.modelData) }
                        }
                    }
                }

                Row {
                    visible: plan.worst !== null
                    width: parent.width
                    spacing: 8
                    readonly property bool tight: plan.worst !== null && Usage.tint(plan.worst) !== Theme.accent
                    Icon { text: parent.tight ? "speed" : "check_circle"; size: 19; color: plan.worst ? Usage.tint(plan.worst) : Theme.text }
                    Label { width: parent.width - 27; wrapMode: Text.Wrap; text: plan.worst ? Usage.name(plan.worst) + ": " + Usage.verdict(plan.worst) : ""; size: 14; color: Theme.soft }
                }
            }
        }
    }

    Item {
        visible: Usage.entries.length > 0
        width: parent.width
        height: 24
        readonly property var taken: Usage.entries.map(e => e.fetched_at).filter(t => t).sort()[0]
        Label { x: 12; anchors.verticalCenter: parent.verticalCenter; text: Usage.busy ? "Updating" : parent.taken ? "Updated " + (Sky.now - new Date(parent.taken) < 60000 ? "just now" : Usage.span((Sky.now - new Date(parent.taken)) / 1000) + " ago") : ""; size: 13; color: Theme.dim }
        Icon {
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            text: "refresh"
            color: Theme.soft
            MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: Usage.refresh() }
        }
    }
}
