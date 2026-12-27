pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The clock and the weather; wttr.in finds the place from the IP address.
Singleton {
    id: root

    readonly property date now: clock.date
    readonly property string time: Qt.formatDateTime(now, "HH:mm")
    property var report: null

    readonly property var current: report?.current_condition?.[0] ?? null
    readonly property var today: report?.weather?.[0] ?? null
    readonly property string temperature: current ? current.temp_C + "°" : ""
    readonly property string summary: current ? current.weatherDesc[0].value.trim() : ""
    readonly property string outlook: today ? summary + ", " + today.mintempC + "° to " + today.maxtempC + "°" : "Weather is not available"
    readonly property real sunrise: minutes(today?.astronomy?.[0]?.sunrise, 6 * 60 + 15)
    readonly property real sunset: minutes(today?.astronomy?.[0]?.sunset, 18 * 60 + 15)

    readonly property real minute: now.getHours() * 60 + now.getMinutes()
    readonly property bool day: minute >= sunrise && minute < sunset
    // 0 when the sun or moon rises, 1 when it sets.
    readonly property real arc: {
        if (day)
            return (minute - sunrise) / (sunset - sunrise);
        const night = 1440 - sunset + sunrise;
        return ((minute - sunset + 1440) % 1440) / night;
    }

    function minutes(text, fallback) {
        const m = /(\d+):(\d+) (AM|PM)/.exec(text ?? "");
        return m ? (m[1] % 12 + (m[3] === "PM" ? 12 : 0)) * 60 + Number(m[2]) : fallback;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Process {
        id: fetch
        command: ["curl", "-sf", "--max-time", "20", "https://wttr.in/?format=j1"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const next = JSON.parse(text);
                    if (next.current_condition)
                        root.report = next;
                } catch (e) {}
            }
        }
    }

    Timer {
        // Every half hour, or each minute until the first answer (the network may still be coming up).
        interval: root.report ? 1800000 : 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: fetch.running = true
    }
}
