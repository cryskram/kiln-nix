import QtQuick
import QtQuick.Controls as C
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking

// The card beside the day panel: notifications, or the details of a toggle.
Glass {
    id: root
    readonly property var titles: ({ notifications: "Notifications", wifi: "Wi-Fi", bluetooth: "Bluetooth", sound: "Sound", vpn: "VPN", usage: "AI usage" })
    readonly property string page: Ui.page in titles ? Ui.page : "notifications"

    width: 380
    height: Math.min(820, head.height + list.contentHeight + 40)
    clip: true
    MouseArea { anchors.fill: parent }

    Item {
        id: head
        x: 24
        width: parent.width - 48
        height: 62
        Label { text: root.titles[root.page]; size: 23; weight: 700; anchors.verticalCenter: parent.verticalCenter }
        Icon {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            text: root.page === "notifications" ? "clear_all" : "close"
            visible: root.page !== "notifications" || Notices.all.length > 0
            size: 23
            color: Theme.soft
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.page === "notifications" ? Notices.clear() : Ui.page = "notifications" }
        }
    }

    Flickable {
        id: list
        anchors { fill: parent; topMargin: head.height; leftMargin: 12; rightMargin: 12; bottomMargin: 16 }
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Loader {
            id: content
            width: parent.width
            sourceComponent: ({ notifications: notifications, wifi: wifi, bluetooth: bluetooth, sound: sound, vpn: vpn, usage: usage })[root.page]
        }
    }

    component Note: Label {
        leftPadding: 12
        bottomPadding: 8
        width: parent?.width ?? 0
        color: Theme.dim
        wrapMode: Text.Wrap
    }

    Component {
        id: notifications
        Column {
            spacing: 8
            Note { visible: Notices.all.length === 0; text: "Nothing new. Messages from apps will wait here." }
            Repeater {
                model: Notices.all
                Notice { required property var modelData; notice: modelData; width: parent.width; color: Theme.raised }
            }
        }
    }

    Component {
        id: wifi
        Column {
            id: networks
            property string asking: ""
            property string problem: ""
            Component.onCompleted: if (System.wifi) System.wifi.scannerEnabled = true
            Component.onDestruction: if (System.wifi) System.wifi.scannerEnabled = false

            Note { visible: !Networking.wifiEnabled; text: "Wi-Fi is off. Turn it on to see networks." }
            Note { visible: networks.problem !== ""; text: networks.problem; color: Theme.bad }
            Repeater {
                model: Networking.wifiEnabled ? (System.wifi?.networks.values ?? []).slice().filter(n => n.name).sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength).slice(0, 12) : []
                Column {
                    id: item
                    required property var modelData
                    readonly property bool open: modelData.security === WifiSecurityType.Open
                    width: networks.width
                    Entry {
                        width: parent.width
                        icon: item.modelData.signalStrength > 0.66 ? "wifi" : item.modelData.signalStrength > 0.33 ? "wifi_2_bar" : "wifi_1_bar"
                        title: item.modelData.name
                        detail: item.modelData.stateChanging ? "Connecting" : item.modelData.connected ? "Connected" : item.modelData.known ? "Saved" : ""
                        trail: item.open || item.modelData.known ? "" : "Password"
                        on: item.modelData.connected
                        onTapped: {
                            networks.problem = "";
                            if (item.modelData.connected)
                                item.modelData.disconnect();
                            else if (item.modelData.known || item.open)
                                item.modelData.connect();
                            else
                                networks.asking = networks.asking === item.modelData.name ? "" : item.modelData.name;
                        }
                    }
                    Field {
                        visible: networks.asking === item.modelData.name
                        width: parent.width
                        hint: "Password, then Enter"
                        secret: true
                        onVisibleChanged: if (visible) grab()
                        onAccepted: text => { item.modelData.connectWithPsk(text); networks.asking = ""; }
                    }
                    Connections {
                        target: item.modelData
                        function onConnectionFailed(reason) {
                            networks.problem = item.modelData.name + " did not connect. Check the password and try again.";
                            networks.asking = item.modelData.name;
                        }
                    }
                }
            }
        }
    }

    Component {
        id: bluetooth
        Column {
            readonly property var adapter: Bluetooth.defaultAdapter
            Component.onCompleted: if (adapter?.enabled) adapter.discovering = true
            Component.onDestruction: if (adapter?.discovering) adapter.discovering = false
            Note { visible: !(parent.adapter?.enabled ?? false); text: "Bluetooth is off. Turn it on to see devices." }
            Note { visible: (parent.adapter?.enabled ?? false) && devices.count === 0; text: "Looking for devices. Put yours in pairing mode." }
            Repeater {
                id: devices
                model: parent.adapter?.enabled ? parent.adapter.devices.values.filter(d => d.paired || d.name !== d.address.replace(/:/g, "-")).sort((a, b) => b.connected - a.connected || b.paired - a.paired) : []
                Entry {
                    required property var modelData
                    width: parent.width
                    icon: /head|audio/.test(modelData.icon) ? "headphones" : /phone/.test(modelData.icon) ? "smartphone" : /mouse/.test(modelData.icon) ? "mouse" : /keyboard/.test(modelData.icon) ? "keyboard" : "bluetooth"
                    title: modelData.name
                    detail: modelData.pairing ? "Pairing" : modelData.state === BluetoothDeviceState.Connecting ? "Connecting" : modelData.connected ? "Connected" : modelData.paired ? "Paired" : "New device"
                    trail: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                    on: modelData.connected
                    onTapped: modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair()
                }
            }
        }
    }

    Component {
        id: sound
        Column {
            spacing: 6
            Repeater {
                model: System.sinks
                Entry {
                    required property var modelData
                    width: parent.width
                    icon: /headphone|headset|bluez/i.test(modelData.name + modelData.description) ? "headphones" : /hdmi/i.test(modelData.name) ? "tv" : "speaker"
                    title: modelData.properties["device.profile.description"] || modelData.description || modelData.name
                    on: modelData === System.sink
                    onTapped: Quickshell.execDetached(["wpctl", "set-default", String(modelData.id)])
                }
            }
            Slider {
                width: parent.width
                icon: System.micMuted ? "mic_off" : "mic"
                tint: Theme.calm
                value: System.micMuted ? 0 : System.source?.audio?.volume ?? 0
                onMoved: v => { if (System.source?.audio) { System.source.audio.muted = false; System.source.audio.volume = v; } }
                onTapped: if (System.source?.audio) System.source.audio.muted = !System.micMuted
            }
        }
    }

    Component {
        id: vpn
        Column {
            id: tunnels
            property var states: []
            Process {
                id: status
                running: true
                command: ["vpn-status"]
                stdout: StdioCollector { onStreamFinished: tunnels.states = text.trim().split("\n").filter(l => l.includes(": ")).map(l => l.split(": ")) }
            }
            Timer { interval: 2500; running: true; repeat: true; onTriggered: status.running = true }
            Repeater {
                model: tunnels.states
                Entry {
                    required property var modelData
                    width: tunnels.width
                    icon: "vpn_key"
                    title: ({ wg0: "Company", proton: "Proton", tailscale: "Tailscale" })[modelData[0]] ?? modelData[0]
                    detail: modelData[1] === "up" ? "Connected" : "Off"
                    on: modelData[1] === "up"
                    onTapped: Ui.spawn(["vpn-toggle", modelData[0]])
                }
            }
        }
    }

    Component {
        id: usage
        Column {
            spacing: 12
            Note { visible: Usage.entries.length === 0; text: "No usage yet. Sign in to Claude or OpenCode in a terminal first." }
            Repeater {
                model: Usage.entries
                Column {
                    id: plan
                    required property var modelData
                    width: parent.width
                    leftPadding: 12
                    spacing: 8
                    Label { text: plan.modelData.plan || plan.modelData.display_name || plan.modelData.id; size: 17; weight: 700 }
                    Label { visible: !!plan.modelData.error; width: plan.width - 24; wrapMode: Text.Wrap; text: plan.modelData.error ?? ""; size: 13; color: Theme.bad }
                    Repeater {
                        model: (plan.modelData.sections ?? []).filter(s => s.type === "metric" && s.percent !== undefined)
                        Item {
                            id: meter
                            required property var modelData
                            width: plan.width - 24
                            height: 32
                            Label { text: meter.modelData.label; size: 14; color: Theme.soft }
                            Label { anchors.right: parent.right; text: Math.round(meter.modelData.percent) + "%"; size: 14 }
                            Rectangle {
                                y: 22
                                width: parent.width
                                height: 6
                                radius: 3
                                color: Theme.raised
                                Rectangle { height: 6; radius: 3; width: parent.width * Math.min(1, meter.modelData.percent / 100); color: meter.modelData.percent > 85 ? Theme.bad : Theme.accent }
                            }
                        }
                    }
                }
            }
        }
    }
}
