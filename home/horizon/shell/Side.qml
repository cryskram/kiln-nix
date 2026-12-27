import QtQuick
import QtQuick.Controls as C
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking

// The card beside the day panel: notifications, or the details of a toggle.
Glass {
    id: root
    readonly property var titles: ({ notifications: "Notifications", wifi: "Wi-Fi", bluetooth: "Bluetooth", sound: "Sound", vpn: "VPN", usage: "AI usage", weather: "Weather", system: "System", timer: "Timer", screens: "Screens" })
    readonly property string page: Ui.page in titles ? Ui.page : "notifications"
    property var opened: []
    property bool settled: false

    width: 380
    height: Math.min(820, head.height + list.contentHeight + 40)
    Behavior on height { enabled: root.settled; Glide {} }
    onPageChanged: turn.restart()
    Timer { running: true; interval: 120; onTriggered: root.settled = true }
    ParallelAnimation {
        id: turn
        NumberAnimation { target: list; property: "opacity"; from: 0; to: 1; duration: Motion.normal }
        NumberAnimation { target: slip; property: "x"; from: 24; to: 0; duration: Motion.slow; easing.type: Motion.enter }
    }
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
        transform: Translate { id: slip }
        anchors { fill: parent; topMargin: head.height; leftMargin: 12; rightMargin: 12; bottomMargin: 16 }
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Loader {
            id: content
            width: parent.width
            sourceComponent: ({ notifications: notifications, wifi: wifi, bluetooth: bluetooth, sound: sound, vpn: vpn, usage: usage, weather: weather, system: system, timer: timer, screens: screens })[root.page]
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
                model: Notices.groups.length
                Column {
                    id: group
                    required property int index
                    readonly property var info: Notices.groups[index] ?? null
                    readonly property int extra: (info?.items.length ?? 1) - 1
                    readonly property bool open: root.opened.includes(info?.app)
                    width: parent.width
                    spacing: open ? 6 : 0

                    Repeater {
                        model: group.open ? group.info.items : (group.info?.items ?? []).slice(0, 1)
                        Notice { required property var modelData; notice: modelData; width: group.width; color: Theme.raised }
                    }
                    // The edges of the messages underneath.
                    Repeater {
                        model: group.open ? 0 : Math.min(2, group.extra)
                        Rectangle {
                            required property int index
                            anchors.horizontalCenter: parent?.horizontalCenter
                            width: group.width - 28 * (index + 1)
                            height: 6
                            bottomLeftRadius: 10
                            bottomRightRadius: 10
                            color: Qt.alpha(Theme.raised, 0.24 - index * 0.1)
                        }
                    }
                    Rectangle {
                        visible: group.extra > 0
                        width: parent.width
                        height: 34
                        radius: 14
                        color: fold.containsMouse ? Qt.alpha(Theme.text, 0.07) : "transparent"
                        Label { x: 16; anchors.verticalCenter: parent.verticalCenter; text: group.open ? "Show less" : group.extra + " more"; size: 13; weight: 600; color: Theme.sun }
                        Icon { anchors { right: parent.right; rightMargin: 14 } height: parent.height; text: group.open ? "expand_less" : "expand_more"; color: Theme.sun }
                        MouseArea {
                            id: fold
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.opened = group.open ? root.opened.filter(a => a !== group.info.app) : [...root.opened, group.info.app]
                        }
                    }
                }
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
            Note { visible: System.streams.length > 0; topPadding: 8; bottomPadding: 0; text: "Playing now" }
            Repeater {
                model: System.streams
                Item {
                    id: stream
                    required property var modelData
                    width: parent.width
                    height: 66
                    Label { x: 12; width: parent.width - 24; text: stream.modelData.properties["application.name"] || stream.modelData.description || stream.modelData.name; size: 14; color: Theme.soft }
                    Slider {
                        y: 22
                        width: parent.width
                        height: 38
                        icon: stream.modelData.audio.muted ? "volume_off" : "volume_up"
                        tint: Theme.accent
                        value: stream.modelData.audio.muted ? 0 : stream.modelData.audio.volume
                        onMoved: v => { stream.modelData.audio.muted = false; stream.modelData.audio.volume = v; }
                        onTapped: stream.modelData.audio.muted = !stream.modelData.audio.muted
                    }
                }
            }
        }
    }

    Component {
        id: vpn
        Column {
            Repeater {
                model: Tunnels.all
                Entry {
                    required property var modelData
                    width: parent.width
                    icon: "vpn_key"
                    title: modelData.name
                    detail: modelData.up ? "Connected" : "Off"
                    on: modelData.up
                    onTapped: Ui.spawn(["vpn-toggle", modelData.id])
                }
            }
        }
    }

    Component {
        id: weather
        Column {
            spacing: 10
            Note { visible: Sky.hours.length === 0; text: "Weather is not available. It is tried again every minute." }
            Row {
                Repeater {
                    model: Sky.hours
                    Column {
                        required property var modelData
                        width: (root.width - 24) / 7
                        spacing: 4
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: String(Math.floor(modelData.at / 60) % 24).padStart(2, "0"); size: 13; color: Theme.dim }
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; size: 25; color: /clear|partly/.test(modelData.icon) ? Theme.glow : Theme.calm }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.temp + "°"; size: 16; weight: 700 }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain >= 20 ? modelData.rain + "%" : ""; size: 12; color: Theme.calm }
                    }
                }
            }
            Repeater {
                model: Sky.days
                Entry {
                    required property var modelData
                    required property int index
                    width: parent.width
                    icon: modelData.icon
                    title: index === 0 ? "Today" : index === 1 ? "Tomorrow" : Qt.formatDate(modelData.date, "dddd")
                    trail: (modelData.rain >= 20 ? "rain " + modelData.rain + "%   " : "") + modelData.low + "° to " + modelData.high + "°"
                }
            }
        }
    }

    Component {
        id: system
        Column {
            spacing: 6
            Canvas {
                id: graph
                x: 12
                width: parent.width - 24
                height: 76
                readonly property var points: Stats.history
                onPointsChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d");
                    c.reset();
                    if (points.length < 2)
                        return;
                    const at = i => [i * width / (points.length - 1), height - 3 - points[i] * (height - 8)];
                    c.beginPath();
                    c.moveTo(at(0)[0], height);
                    points.forEach((p, i) => c.lineTo(...at(i)));
                    c.lineTo(width, height);
                    c.fillStyle = Qt.alpha(Theme.good, 0.22);
                    c.fill();
                    c.beginPath();
                    points.forEach((p, i) => i ? c.lineTo(...at(i)) : c.moveTo(...at(i)));
                    c.lineWidth = 2;
                    c.strokeStyle = Theme.good;
                    c.stroke();
                }
            }
            Repeater {
                model: [["Processor", Math.round(Stats.cpu * 100) + "%, " + Stats.temperature + "°"], ["Memory", (Stats.memory * Stats.memoryTotal / 1048576).toFixed(1) + " of " + (Stats.memoryTotal / 1048576).toFixed(1) + " GB"], ["Disk", Stats.disk + "% used, " + Stats.diskFree + " free"], ["Running for", Stats.uptime]]
                Item {
                    required property var modelData
                    width: parent.width
                    height: 26
                    Label { x: 12; text: modelData[0]; color: Theme.soft }
                    Label { anchors { right: parent.right; rightMargin: 12 } text: modelData[1]; weight: 600 }
                }
            }
            Note { topPadding: 10; bottomPadding: 0; text: "Most memory" }
            Repeater {
                model: Stats.top
                Item {
                    required property var modelData
                    width: parent.width
                    height: 24
                    Label { x: 12; width: parent.width - 110; text: modelData[0]; size: 14 }
                    Label { anchors { right: parent.right; rightMargin: 12 } text: modelData[1] > 1048576 ? (modelData[1] / 1048576).toFixed(1) + " GB" : Math.round(modelData[1] / 1024) + " MB"; size: 14; color: Theme.dim }
                }
            }
            Entry { width: parent.width; icon: "monitoring"; title: "Open btop"; onTapped: { Ui.close(); Ui.spawn(["ghostty", "-e", "btop"]); } }
        }
    }

    Component { id: screens; Screens {} }

    Component {
        id: timer
        Column {
            spacing: 10
            Label { x: 12; visible: Tools.counting; text: Tools.clock(Tools.left); size: 46; weight: 700; color: Theme.sun }
            Entry { visible: Tools.counting; width: parent.width; icon: "timer_off"; title: "Stop the timer"; onTapped: Tools.cancel() }
            Grid {
                columns: 3
                spacing: 8
                Repeater {
                    model: [5, 10, 15, 25, 45, 60]
                    Rectangle {
                        id: preset
                        required property int modelData
                        width: (root.width - 40) / 3
                        height: 56
                        radius: 17
                        color: over.hovered ? Theme.hover : Theme.raised
                        Label { anchors.centerIn: parent; text: preset.modelData + " min"; size: 16; weight: 600 }
                        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Tools.count(preset.modelData) }
                    }
                }
            }
            Field {
                width: parent.width
                hint: "Minutes, then Enter"
                onAccepted: text => { const m = parseFloat(text); if (m > 0 && m <= 1440) { Tools.count(m); clear(); } }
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
