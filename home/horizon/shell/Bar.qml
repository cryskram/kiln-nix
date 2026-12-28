import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray

PanelWindow {
    id: bar
    readonly property string output: screen?.name ?? ""
    readonly property bool island: Ui.saved.island
    property var peek: null

    color: "transparent"
    implicitHeight: 370
    exclusiveZone: Ui.bar
    mask: Region { width: bar.width; height: 42 }
    BackgroundEffect.blurRegion: Region {
        PillRegion { pill: leftPill }
        PillRegion { pill: middlePill }
        PillRegion { pill: rightPill }
        Region { x: preview.x + 1; y: preview.y + 1; width: preview.opacity > 0.4 ? preview.width - 2 : 0; height: preview.opacity > 0.4 ? preview.height - 2 : 0; radius: 15 }
    }
    WlrLayershell.namespace: "horizon-bar"
    anchors { top: true; left: true; right: true }

    component PillRegion: Region {
        property Item pill
        x: pill.x + 1
        y: pill.y + 1
        width: pill.visible ? pill.width - 2 : 0
        height: pill.visible ? pill.height - 2 : 0
        radius: 10
    }

    component Pill: Glass {
        shadow: false
        property Item over
        property int inset: 13
        x: content.x + over.x - inset
        y: 6
        width: over.width + 2 * inset
        height: 36
        radius: 11
        visible: bar.island && over.width > 0
        Behavior on x { Glide {} }
        Behavior on width { Glide {} }
    }

    IdleInhibitor {
        window: bar
        enabled: Ui.awake
    }

    Snapshots { id: snapshots; screen: bar.screen; covered: preview.visible; }

    // No bar background, only shade falling from the top edge.
    Rectangle {
        width: parent.width
        height: 120
        opacity: bar.island ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: Motion.slow } }
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.night, 0.9) }
            GradientStop { position: 0.4; color: Qt.alpha(Theme.night, 0.5) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Pill { id: leftPill; over: left }
    Pill { id: middlePill; over: strip; inset: 6 }
    Pill { id: rightPill; over: right }

    Preview {
        id: preview
        peek: bar.peek
        room: bar.width
        picture: Ui.shots[bar.peek?.win.id] ?? ""
    }

    Item {
        id: content
        x: bar.island ? 25 : 20
        y: 7
        width: parent.width - 2 * x
        height: 34
        Behavior on x { Glide {} }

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
                        model: Niri.workspacesOn(bar.output).length
                        Rectangle {
                            required property int index
                            readonly property var modelData: Niri.workspacesOn(bar.output)[index] ?? {}
                            Behavior on width { Glide {} }
                            Behavior on color { ColorAnimation { duration: Motion.normal } }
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
            room: Math.max(200, bar.width - 2 * right.width - 160)
            x: (parent.width - width) / 2
            y: 5
            onPeeked: (win, at) => bar.peek = win ? { win, x: content.x + x + at } : null
            onOverChanged: if (over) snapshots.take()
        }

        Row {
            id: right
            anchors.right: parent.right
            height: parent.height
            spacing: 17
            move: Transition { Glide { properties: "x" } }

            BarItem {
                visible: Tools.recording
                icon: "stop_circle"
                tint: Theme.bad
                text: Tools.clock(Tools.elapsed)
                onTapped: Tools.record()
            }
            BarItem {
                visible: Tools.counting
                icon: "timer"
                tint: Theme.sun
                text: Tools.clock(Tools.left)
                onTapped: Ui.toggle("day", "timer")
                onMiddle: Tools.cancel()
            }
            BarItem {
                visible: Niri.shared.length > 0
                icon: "screen_share"
                tint: Theme.bad
                onTapped: Niri.shared.forEach(c => Niri.action("stop-cast", "--session-id", String(c.session_id)))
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
                visible: System.listening
                icon: "mic"
                tint: Theme.sun
                onTapped: Ui.toggle("day", "sound")
            }
            BarItem {
                visible: System.player?.isPlaying ?? false
                wave: System.charging
                icon: System.charging ? "" : "graphic_eq"
                tint: Theme.good
                text: System.player?.trackTitle ?? ""
                onTapped: Ui.toggle("day")
                onMiddle: System.player.togglePlaying()
                onScrolled: step => step < 0 ? System.player.next() : System.player.previous()
            }
            BarItem {
                visible: Usage.waiting.length > 0
                icon: "front_hand"
                tint: Theme.sun
                text: Usage.waiting.length > 1 ? String(Usage.waiting.length) : ""
                onTapped: Usage.waiting.length === 1 ? Usage.visit(Usage.waiting[0]) : Ui.toggle("day", "usage")
            }
            BarItem {
                visible: Usage.tightest !== null
                ring: (Usage.tightest?.percent ?? 0) / 100
                tint: Usage.tightest ? Usage.tint(Usage.tightest) : Theme.accent
                text: !Usage.tightest ? "" : Usage.tightest.percent >= 100 ? Usage.span(Usage.left(Usage.tightest)) : Math.round(Usage.tightest.percent) + "%"
                onTapped: Ui.toggle("day", "usage")
                onMiddle: Usage.refresh()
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
                size: bar.island ? 21 : 25
                weight: 700
                anchors.verticalCenter: parent.verticalCenter
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: Ui.toggle("day") }
            }
        }
    }
}
