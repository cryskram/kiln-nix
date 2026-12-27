import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.UPower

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
        anchors { top: parent.top; right: parent.right; topMargin: 52; rightMargin: 10 }
        width: 430
        height: body.height + 26
        MouseArea { anchors.fill: parent }

        Horizon { id: sky; x: 1; y: 1; width: parent.width - 2; height: 236 }

        Column {
            id: body
            x: 24
            width: parent.width - 48
            spacing: 14
            topPadding: 226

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
                onTapped: System.sink.audio.muted = !System.muted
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
                    text: "VPN"
                    on: false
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

            Item {
                width: parent.width
                height: 34
                visible: System.hasBattery
                Icon { text: System.batteryIcon; height: 34; color: Theme.good }
                Label {
                    x: 28
                    anchors.verticalCenter: parent.verticalCenter
                    readonly property real rest: System.charging ? System.battery.timeToFull : System.battery.timeToEmpty
                    text: System.charge + "%" + (rest > 0 ? ", " + (rest >= 3600 ? Math.floor(rest / 3600) + " h " : "") + Math.round(rest % 3600 / 60) + " min " + (System.charging ? "to full" : "left") : "")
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
