pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The countdown, the screen recorder and the colour picker.
Singleton {
    id: root

    property double ends: 0
    property int left: 0
    readonly property bool counting: ends > 0
    readonly property bool recording: recorder.running && file !== ""
    property double started: 0
    property int elapsed: 0
    property string file: ""

    function clock(seconds) {
        const h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60), s = seconds % 60;
        return (h ? h + ":" + String(m).padStart(2, "0") : m) + ":" + String(s).padStart(2, "0");
    }

    function count(minutes) {
        ends = Date.now() + minutes * 60000;
        left = minutes * 60;
    }

    function cancel() {
        ends = 0;
    }

    function capture() {
        Ui.close();
        shutter.restart();
    }

    function record() {
        if (recorder.running) {
            recorder.signal(2);
            return;
        }
        Ui.close();
        recorder.running = true;
    }

    function pick() {
        Ui.close();
        picker.running = true;
    }

    // Long enough for the panel to be gone from the picture.
    Timer { id: shutter; interval: 300; onTriggered: Niri.action("screenshot") }

    Timer {
        interval: 500
        running: root.counting || root.recording
        repeat: true
        onTriggered: {
            if (root.recording)
                root.elapsed = Math.round((Date.now() - root.started) / 1000);
            if (!root.counting)
                return;
            root.left = Math.max(0, Math.round((root.ends - Date.now()) / 1000));
            if (root.left === 0) {
                root.ends = 0;
                Quickshell.execDetached(["notify-send", "-a", "Timer", "-u", "critical", "-i", "alarm-clock", "Time is up"]);
            }
        }
    }

    Process {
        id: recorder
        command: ["sh", "-c", `sleep 0.3; area=$(slurp -o </dev/null) || exit 9
            dir=\${XDG_VIDEOS_DIR:-$HOME/Videos}; mkdir -p "$dir"; file="$dir/Recording $(date +'%Y-%m-%d %H-%M-%S').mp4"
            echo "$file"; exec wf-recorder -y --no-damage -g "$area" -f "$file" >/dev/null 2>&1`]
        stdout: SplitParser {
            onRead: line => {
                root.file = line;
                root.started = Date.now();
                root.elapsed = 0;
            }
        }
        onExited: code => {
            if (root.file !== "")
                Quickshell.execDetached(["notify-send", "-a", "Recorder", "-i", "video-x-generic", code === 0 ? "Recording saved" : "The recording stopped early", root.file.replace(/.*\/([^/]+\/[^/]+)$/, "$1")]);
            root.file = "";
        }
    }

    Process {
        id: picker
        command: ["sh", "-c", `sleep 0.3; colour=$(niri msg pick-color | grep -oiE '#[0-9a-f]{6}' | head -1)
            [ -n "$colour" ] && printf %s "$colour" | wl-copy && notify-send -a "Colour picker" -i color-select "$colour copied"`]
    }
}
