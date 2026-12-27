import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

PanelWindow {
    id: win
    screen: Quickshell.screens.find(s => s.name === Ui.screen) ?? Quickshell.screens[0]
    visible: Notices.popups.length > 0 && Ui.panel !== "day" && !Ui.locked
    color: "transparent"
    implicitWidth: 400
    implicitHeight: Math.max(1, stack.height + 12)
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "horizon-toast"
    anchors { top: true; right: true }
    margins { top: 54; right: 0 }
    BackgroundEffect.blurRegion: Region {
        Region { item: slots.itemAt(0); radius: 24 }
        Region { item: slots.count > 1 ? slots.itemAt(1) : null; radius: 24 }
        Region { item: slots.count > 2 ? slots.itemAt(2) : null; radius: 24 }
        Region { item: slots.count > 3 ? slots.itemAt(3) : null; radius: 24 }
    }

    Column {
        id: stack
        x: 10
        spacing: 8
        Repeater {
            id: slots
            model: ScriptModel { values: Notices.popups }
            Glass {
                id: card
                required property var modelData
                width: 380
                height: body.implicitHeight
                radius: 24
                border.color: modelData?.urgency === NotificationUrgency.Critical ? Theme.bad : Qt.alpha(Theme.text, 0.13)
                Notice { id: body; width: parent.width; notice: card.modelData; popup: true }
                HoverHandler { id: held }
                Timer {
                    running: !held.hovered && card.modelData?.urgency !== NotificationUrgency.Critical
                    interval: 6000
                    onTriggered: Notices.hide(card.modelData)
                }
            }
        }
    }
}
