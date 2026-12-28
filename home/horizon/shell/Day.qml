import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower
import Quickshell.Widgets

FocusScope {
    id: root
    property list<Item> cards: [card, side]
    readonly property var bluetooth: Bluetooth.defaultAdapter
    readonly property var headset: bluetooth?.devices.values.find(d => d.connected) ?? null

    Side {
        id: side
        anchors { top: card.top; right: card.left; rightMargin: 10 }
    }

    Glass {
        id: card
        anchors { top: parent.top; right: parent.right; topMargin: Ui.bar + 8; rightMargin: 10 }
        width: 430
        height: Math.min(body.height + 22, root.height - 64)
        MouseArea { anchors.fill: parent }

        ClippingRectangle {
            anchors { fill: parent; margins: 1 }
            radius: 29
            color: "transparent"

            Flickable {
                anchors.fill: parent
                contentHeight: body.height + 20
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height

                Horizon {
                    width: parent.width
                    height: 214
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: Ui.page = "weather" }
                }

                Column {
                    id: body
                    x: 23
                    width: parent.width - 46
                    spacing: 13
                    topPadding: 204

                    Item {
                        width: parent.width
                        height: 30
                        Label { text: Qt.formatDate(Sky.now, "dddd d MMMM"); size: 23; weight: 700 }
                        Icon {
                            anchors.right: parent.right
                            text: "power_settings_new"
                            size: 23
                            color: Theme.soft
                            height: 30
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: Ui.open("session") }
                        }
                    }
                    Calendar { width: parent.width }

                    Slider {
                        width: parent.width
                        icon: System.volumeIcon
                        tint: Theme.sun
                        value: System.muted ? 0 : System.volume
                        onMoved: v => System.setVolume(v)
                        onTapped: System.toggleMute()
                    }
                    Slider {
                        width: parent.width
                        icon: "light_mode"
                        tint: Theme.glow
                        value: System.brightness
                        onMoved: v => System.setBrightness(v)
                    }

                    Grid {
                        columns: 2
                        spacing: 10
                        Toggle {
                            icon: System.networkIcon
                            text: System.wired ? "Wired" : !Networking.wifiEnabled ? "Wi-Fi off" : System.network?.name ?? "Not connected"
                            on: Networking.wifiEnabled
                            page: "wifi"
                            onTapped: Networking.wifiEnabled = !Networking.wifiEnabled
                        }
                        Toggle {
                            icon: root.headset ? "bluetooth_connected" : "bluetooth"
                            text: root.headset ? root.headset.name + (root.headset.batteryAvailable ? ", " + Math.round(root.headset.battery * 100) + "%" : "") : "Bluetooth"
                            on: root.bluetooth?.enabled ?? false
                            page: "bluetooth"
                            onTapped: if (root.bluetooth) root.bluetooth.enabled = !root.bluetooth.enabled
                        }
                        Toggle {
                            icon: "vpn_key"
                            text: Tunnels.up.length ? Tunnels.up.map(t => t.name).join(", ") : "VPN off"
                            on: Tunnels.up.length > 0
                            page: "vpn"
                            onTapped: Ui.page = "vpn"
                        }
                        Toggle {
                            icon: "do_not_disturb_on"
                            text: "Do not disturb"
                            on: Ui.saved.quiet
                            onTapped: Ui.saved.quiet = !Ui.saved.quiet
                        }
                        Toggle {
                            icon: "nightlight"
                            text: "Night light"
                            on: Ui.saved.warm
                            onTapped: Ui.saved.warm = !Ui.saved.warm
                        }
                        Toggle {
                            icon: "coffee"
                            text: "Stay awake"
                            on: Ui.awake
                            onTapped: Ui.awake = !Ui.awake
                        }
                    }

                    Row {
                        spacing: 6
                        Repeater {
                            model: [
                                { icon: "screenshot_region", tip: "Capture", run: () => Tools.capture() },
                                { icon: Tools.recording ? "stop_circle" : "videocam", tip: Tools.recording ? "Stop" : "Record", on: Tools.recording, run: () => Tools.record() },
                                { icon: "colorize", tip: "Colour", run: () => Tools.pick() },
                                { icon: "desktop_windows", tip: "Screens", on: Displays.other !== null && Displays.layout !== "laptop", run: () => Ui.page = "screens" },
                                { icon: "timer", tip: Tools.counting ? Tools.clock(Tools.left) : "Timer", on: Tools.counting, run: () => Ui.page = "timer" },
                                { icon: System.micMuted ? "mic_off" : "mic", tip: System.micMuted ? "Mic off" : "Mic on", on: System.micMuted, run: () => System.toggleMic() }
                            ]
                            Rectangle {
                                id: tool
                                required property var modelData
                                width: (body.width - 30) / 6
                                height: 54
                                radius: 17
                                color: modelData.on ? Theme.sun : aim.hovered ? Theme.hover : Theme.raised
                                Icon { anchors.horizontalCenter: parent.horizontalCenter; y: 8; text: tool.modelData.icon; size: 21; color: tool.modelData.on ? Theme.night : Theme.text }
                                Label { anchors.horizontalCenter: parent.horizontalCenter; y: 32; text: tool.modelData.tip; size: 12; color: tool.modelData.on ? Theme.night : Theme.soft }
                                scale: poke.pressed ? 0.93 : 1
                                Behavior on scale { Glide { duration: Motion.quick } }
                                Behavior on color { ColorAnimation { duration: Motion.normal } }
                                HoverHandler { id: aim; cursorShape: Qt.PointingHandCursor }
                                TapHandler { id: poke; onTapped: tool.modelData.run() }
                            }
                        }
                    }

                    Item {
                        width: parent.width
                        height: 38
                        Row {
                            Repeater {
                                model: [["Processor", Stats.cpu, Math.round(Stats.cpu * 100) + "%", Theme.good], ["Memory", Stats.memory, Math.round(Stats.memory * 100) + "%", Theme.accent], ["Heat", Stats.temperature / 100, Stats.temperature + "°", Theme.sun]]
                                Item {
                                    id: gauge
                                    required property var modelData
                                    width: body.width / 3
                                    height: 38
                                    Label { text: gauge.modelData[0]; size: 13; color: Theme.dim }
                                    Label { x: parent.width - width - 16; text: gauge.modelData[2]; size: 14; weight: 600 }
                                    Rectangle {
                                        y: 24
                                        width: parent.width - 16
                                        height: 6
                                        radius: 3
                                        color: Theme.raised
                                        Rectangle { height: 6; radius: 3; width: parent.width * Math.max(0, Math.min(1, gauge.modelData[1])); color: gauge.modelData[1] > 0.88 ? Theme.bad : gauge.modelData[3]; Behavior on width { Glide { duration: Motion.slow } } }
                                    }
                                }
                            }
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Ui.page = "system" }
                    }

                    Item {
                        width: parent.width
                        height: 34
                        visible: System.hasBattery
                        Icon { text: System.batteryIcon; height: 34; color: !System.charging && System.charge < 15 ? Theme.bad : Theme.good }
                        Label {
                            x: 28
                            anchors.verticalCenter: parent.verticalCenter
                            readonly property real rest: System.charging ? System.battery.timeToFull : System.battery.timeToEmpty
                            text: System.charging && System.charge > 98 ? "Full" : System.charge + "%" + (rest > 0 ? ", " + (rest >= 3600 ? Math.floor(rest / 3600) + " h " : "") + Math.round(rest % 3600 / 60) + " min " + (System.charging ? "to full" : "left") : "")
                            color: Theme.soft
                        }
                        Row {
                            anchors.right: parent.right
                            spacing: 4
                            Repeater {
                                model: [{ icon: "eco", profile: PowerProfile.PowerSaver }, { icon: "balance", profile: PowerProfile.Balanced }, { icon: "bolt", profile: PowerProfile.Performance }]
                                Rectangle {
                                    id: mode
                                    required property var modelData
                                    readonly property bool on: PowerProfiles.profile === modelData.profile
                                    width: 42
                                    height: 34
                                    radius: on ? 12 : 17
                                    visible: modelData.profile !== PowerProfile.Performance || PowerProfiles.hasPerformanceProfile
                                    color: on ? Theme.good : Theme.raised
                                    Icon { anchors.centerIn: parent; text: mode.modelData.icon; size: 19; color: mode.on ? Theme.night : Theme.text }
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: PowerProfiles.profile = mode.modelData.profile }
                                }
                            }
                        }
                    }

                    Music { width: parent.width; visible: System.player !== null }
                }
            }
        }
    }
}
