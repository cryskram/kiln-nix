pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Networking

Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)
    readonly property var takers: Pipewire.nodes.values.filter(n => n.isStream && !n.isSink && n.audio)
    // Level meters, ours included, read what is playing and not the microphone.
    readonly property bool listening: takers.some(n => n.ready && n.properties["stream.monitor"] !== "true")
    readonly property string volumeIcon: muted || volume === 0 ? "volume_off" : volume < 0.4 ? "volume_down" : "volume_up"

    property real brightness: 0
    signal brightnessAsked

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery?.isLaptopBattery ?? false
    readonly property int charge: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: !UPower.onBattery
    readonly property string batteryIcon: charging ? "battery_charging_full" : charge > 94 ? "battery_full" : charge < 10 ? "battery_alert" : "battery_" + Math.min(6, Math.floor(charge / 14)) + "_bar"

    property int warned: 100
    onChargeChanged: warn()
    onChargingChanged: warn()

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: Networking.devices.values.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property var network: wifi?.networks.values.find(n => n.connected) ?? null
    readonly property string networkIcon: wired ? "lan" : !Networking.wifiEnabled ? "wifi_off" : !network ? "signal_wifi_bad" : network.signalStrength > 0.66 ? "wifi" : network.signalStrength > 0.33 ? "wifi_2_bar" : "wifi_1_bar"

    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values.find(p => p.trackTitle) ?? null

    function warn() {
        if (charging || !hasBattery || !battery.ready || charge < 1) {
            warned = 100;
            return;
        }
        const step = [5, 10, 20].find(s => charge <= s);
        if (!step || step >= warned)
            return;
        warned = step;
        Quickshell.execDetached(["notify-send", "-a", "Battery", "-i", "battery-caution", "-u", step < 20 ? "critical" : "normal", "Battery at " + charge + "%", step < 20 ? "Plug in soon, or the laptop will turn off." : "Consider plugging in."]);
    }

    function setVolume(value) {
        if (sink?.audio) {
            sink.audio.muted = false;
            sink.audio.volume = Math.max(0, Math.min(1, value));
        }
    }

    function toggleMute() {
        if (sink?.audio)
            sink.audio.muted = !muted;
    }

    function toggleMic() {
        if (source?.audio)
            source.audio.muted = !micMuted;
    }

    function setBrightness(value) {
        brightness = Math.max(0.01, Math.min(1, value));
        Quickshell.execDetached(["brightnessctl", "-q", "-c", "backlight", "set", Math.round(brightness * 100) + "%"]);
    }

    function readBrightness(show) {
        light.show = show;
        light.running = true;
    }

    // Recent loudness, newest first, while music plays. Not on battery: it redraws the bar all the time.
    property var levels: []
    PwNodePeakMonitor {
        id: ear
        node: root.sink
        enabled: root.charging && (root.player?.isPlaying ?? false) && !Ui.locked && !Motion.still
    }
    Timer {
        interval: 125
        repeat: true
        running: ear.enabled
        property var recent: []
        onTriggered: {
            recent = [ear.peak, ...recent].slice(0, 30);
            const low = Math.min(...recent), range = Math.max(0.06, Math.max(...recent) - low);
            root.levels = [ear.peak < 0.01 ? 0 : 0.2 + 0.8 * (ear.peak - low) / range, ...root.levels].slice(0, 4);
        }
        onRunningChanged: if (!running) root.levels = recent = []
    }

    PwObjectTracker {
        objects: [root.sink, root.source, ...root.sinks, ...root.streams, ...root.takers]
    }

    Process {
        id: light
        property bool show: false
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const percent = parseInt(text.split(",")[3]);
                if (percent >= 0)
                    root.brightness = percent / 100;
                if (light.show)
                    root.brightnessAsked();
            }
        }
    }

    Process {
        running: Ui.saved.warm
        command: ["wlsunset", "-t", "3900", "-T", "4000", "-l", "0", "-L", "0"]
    }
}
