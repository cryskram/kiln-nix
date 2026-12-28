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

    readonly property var hours: (report?.weather ?? []).slice(0, 2).reduce((all, d, i) => all.concat(d.hourly.map(h => ({
        at: i * 1440 + Number(h.time) / 100 * 60, temp: h.tempC, rain: Number(h.chanceofrain), icon: icon(h.weatherCode, Number(h.time) / 100 * 60) }))), []).filter(h => h.at > minute - 90).slice(0, 7)
    readonly property var days: (report?.weather ?? []).map(d => ({ date: new Date(d.date + "T12:00"), low: d.mintempC, high: d.maxtempC, rain: Math.max(...d.hourly.map(h => Number(h.chanceofrain))), icon: icon(d.hourly[4].weatherCode, 720) }))

    function icon(code, at) {
        const c = Number(code), light = at >= sunrise && at < sunset;
        return c === 113 ? light ? "clear_day" : "clear_night"
            : c === 116 ? light ? "partly_cloudy_day" : "partly_cloudy_night"
            : c === 119 || c === 122 ? "cloud"
            : [143, 248, 260].includes(c) ? "foggy"
            : [200, 386, 389, 392, 395].includes(c) ? "thunderstorm"
            : [179, 182, 185, 227, 230, 317, 320, 323, 326, 329, 332, 335, 338, 350, 362, 365, 368, 371, 374, 377].includes(c) ? "weather_snowy" : "rainy";
    }

    readonly property string phase: minute > sunrise - 50 && minute < sunrise + 80 ? "dawn" : minute > sunset - 90 && minute < sunset + 45 ? "dusk" : day ? "day" : "night"
    // One picture for each part of the day, and other ones tomorrow. A night keeps its picture past midnight.
    readonly property string picture: {
        const names = Theme.skies[phase] ?? [];
        const noon = new Date(now - 12 * 3600000);
        const days = Math.floor((noon - noon.getTimezoneOffset() * 60000) / 86400000);
        return names.length ? Theme.wallpaperDir + "/" + names[days % names.length] : "";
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
        interval: root.report ? 1800000 : 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: fetch.running = true
    }
}
