import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    readonly property string output: screen?.name ?? ""

    color: "transparent"
    implicitHeight: 120
    exclusiveZone: 48
    mask: Region { width: bar.width; height: 48 }
    WlrLayershell.namespace: "horizon-bar"
    anchors { top: true; left: true; right: true }

    IdleInhibitor {
        window: bar
        enabled: Ui.awake
    }

    // No bar background, only shade falling from the top edge.
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.night, 0.9) }
            GradientStop { position: 0.4; color: Qt.alpha(Theme.night, 0.5) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Item {
        x: 20
        y: 8
        width: parent.width - 40
        height: 34

        Row {
            id: left
            height: parent.height
            spacing: 14

            // Workspaces are stacked vertically in niri, so they are here too.
            Item {
                width: 18
                height: parent.height
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Repeater {
                        model: Niri.workspacesOn(bar.output)
                        Rectangle {
                            required property var modelData
                            width: modelData.is_active ? 18 : modelData.active_window_id === null ? 5 : 10
                            height: Math.min(4, 30 / Math.max(1, Niri.workspacesOn(bar.output).length) - 2)
                            radius: 2
                            color: modelData.is_urgent ? Theme.bad : modelData.is_active ? Theme.sun : Qt.alpha(Theme.text, 0.45)
                        }
                    }
                }
                TapHandler { onTapped: Niri.action("toggle-overview") }
                WheelHandler { onWheel: event => Niri.action(event.angleDelta.y > 0 ? "focus-workspace-up" : "focus-workspace-down") }
            }

            Label {
                readonly property var active: Niri.activeOn(bar.output)
                text: active?.name ?? String(active?.idx ?? "")
                size: 17
                weight: 700
                anchors.verticalCenter: parent.verticalCenter
            }
            Label {
                readonly property var win: Niri.windows[Niri.activeOn(bar.output)?.active_window_id]
                text: win?.title ?? ""
                color: Theme.soft
                width: Math.min(implicitWidth, Math.max(0, bar.width / 2 - 100 - strip.implicitWidth / 2 - 40))
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Strip {
            id: strip
            output: bar.output
            room: Math.max(200, bar.width - 2 * right.width - 140)
            anchors.horizontalCenter: parent.horizontalCenter
            y: 5
        }

        Row {
            id: right
            anchors.right: parent.right
            height: parent.height
            spacing: 17

            BarItem {
                visible: Niri.casts.some(c => c.is_active)
                icon: "screen_share"
                tint: Theme.bad
                onTapped: Niri.casts.forEach(c => Niri.action("stop-cast", "--session-id", String(c.session_id)))
            }
            Row {
                visible: SystemTray.items.values.length > 0
                height: parent.height
                spacing: 10
                Repeater {
                    model: SystemTray.items
                    AppIcon {
                        id: tray
                        required property var modelData
                        icon: modelData.icon
                        implicitSize: 17
                        anchors.verticalCenter: parent.verticalCenter
                        QsMenuAnchor { id: trayMenu; menu: tray.modelData.menu; anchor.item: tray; anchor.edges: Edges.Bottom; anchor.gravity: Edges.Bottom }
                        TapHandler { onTapped: tray.modelData.onlyMenu ? trayMenu.open() : tray.modelData.activate() }
                        TapHandler { acceptedButtons: Qt.RightButton; onTapped: trayMenu.open() }
                    }
                }
            }
            BarItem {
                visible: System.player?.isPlaying ?? false
                icon: "graphic_eq"
                tint: Theme.good
                text: System.player?.trackTitle ?? ""
                onTapped: Ui.toggle("day")
                onMiddle: System.player.togglePlaying()
                onScrolled: step => step < 0 ? System.player.next() : System.player.previous()
            }
            BarItem {
                visible: Usage.highest >= 0
                icon: "auto_awesome"
                size: 17
                tint: Usage.highest > 85 ? Theme.bad : Theme.accent
                text: Usage.highest + "%"
                onTapped: Ui.toggle("day", "usage")
            }
            BarItem {
                visible: Notices.all.length > 0 || Ui.saved.quiet
                icon: Ui.saved.quiet ? "notifications_off" : "notifications"
                text: Notices.all.length > 0 ? String(Notices.all.length) : ""
                onTapped: Ui.toggle("day", "notifications")
                onMiddle: Notices.clear()
            }
            BarItem {
                icon: System.networkIcon
                onTapped: Ui.toggle("day", "wifi")
            }
            BarItem {
                icon: System.volumeIcon
                size: 20
                onTapped: Ui.toggle("day", "sound")
                onMiddle: System.sink.audio.muted = !System.muted
                onScrolled: step => System.setVolume(System.volume + step * 0.05)
            }
            BarItem {
                visible: System.hasBattery
                icon: System.batteryIcon
                tint: !System.charging && System.charge < 15 ? Theme.bad : Theme.text
                text: String(System.charge)
                onTapped: Ui.toggle("day")
            }
            Label {
                text: Sky.time
                size: 25
                weight: 700
                anchors.verticalCenter: parent.verticalCenter
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Ui.toggle("day") }
            }
        }
    }
}
