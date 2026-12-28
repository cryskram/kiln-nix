import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// Notification popups: they slide in from the edge, and out again.
PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
    visible: Notices.popups.length > 0 && Ui.panel !== "day" && !Ui.locked
    onVisibleChanged: if (!visible) Qt.callLater(Notices.settle)
    color: "transparent"
    implicitWidth: 440
    implicitHeight: 700
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "horizon-toast"
    anchors { top: true; right: true }
    margins { top: Ui.bar + 8; right: 0 }
    mask: Region { x: stack.x; width: win.width - stack.x; height: stack.height }
    BackgroundEffect.blurRegion: Region {
        CardRegion { index: 0 }
        CardRegion { index: 1 }
        CardRegion { index: 2 }
    }

    component CardRegion: Region {
        property int index
        readonly property Item card: slots.count > index ? slots.itemAt(index) : null
        x: card ? stack.x + card.x + card.slide + 1 : 0
        y: (card?.y ?? 0) + 1
        width: Math.max(0, (card?.width ?? 0) - 2)
        height: Math.max(0, (card?.height ?? 0) - 2)
        radius: 23
    }

    Column {
        id: stack
        x: 48
        spacing: 8
        move: Transition { Glide { properties: "y" } }

        Repeater {
            id: slots
            model: ScriptModel { values: Notices.popups }
            Glass {
                id: card
                required property var modelData
                readonly property bool going: Notices.leaving.includes(modelData)
                property real slide: 420

                width: 380
                height: body.implicitHeight
                radius: 24
                border.width: modelData?.urgency === NotificationUrgency.Critical ? 1.5 : 0
                border.color: Theme.bad
                transform: Translate { x: card.slide }
                Component.onCompleted: slide = 0
                onGoingChanged: if (going) slide = 420
                Behavior on slide {
                    NumberAnimation {
                        duration: card.going ? Motion.normal : Motion.slow
                        easing.type: card.going ? Motion.leave : Motion.enter
                        onRunningChanged: if (!running && card.going) Notices.drop(card.modelData)
                    }
                }

                RetainableLock { object: card.modelData; locked: true }
                Notice { id: body; width: parent.width; notice: card.modelData; popup: true; more: Notices.waiting(card.modelData) }
                HoverHandler { id: held }
                Timer {
                    running: !held.hovered && !card.going && card.modelData?.urgency !== NotificationUrgency.Critical
                    interval: 6000
                    onTriggered: Notices.hide(card.modelData)
                }
            }
        }
    }
}
