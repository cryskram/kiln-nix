pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// AI plan usage from ai-usagebar, and what the running Claude Code sessions are doing.
Singleton {
    id: root

    property var entries: []
    property var sessions: []
    property bool busy: fetch.running
    readonly property var waiting: sessions.filter(s => s.status === "waiting")
    readonly property var working: sessions.filter(s => s.status === "busy")

    // The limit that will bite first, over all plans.
    readonly property var tightest: entries.reduce((all, e) => all.concat(windows(e)), []).sort((a, b) => strain(b) - strain(a))[0] ?? null

    function windows(entry) {
        return entry.error ? [] : (entry.sections ?? []).filter(s => s.type === "metric" && s.headline === "percent" && !s.group && !s.model_pool);
    }

    function strain(m) {
        return Math.max(m.percent, Math.min(99, m.projected_percent ?? 0));
    }

    function tint(m) {
        return m.percent >= 90 ? Theme.bad : (m.projected_percent ?? 0) >= 100 || m.percent >= 75 ? Theme.sun : Theme.accent;
    }

    function name(m) {
        return ({ "Session (5h)": "5 hours", "Weekly (7d)": "This week" })[m.label] ?? m.label;
    }

    function left(m) {
        return m.reset_at ? Math.max(0, (new Date(m.reset_at) - Sky.now) / 1000) : 0;
    }

    function span(seconds) {
        const m = Math.round(seconds / 60);
        return m >= 1440 ? Math.floor(m / 1440) + " d " + Math.floor(m % 1440 / 60) + " h" : m >= 60 ? Math.floor(m / 60) + " h " + m % 60 + " min" : m + " min";
    }

    function verdict(m) {
        const rest = left(m);
        if (m.percent >= 100)
            return "used up, back in " + span(rest) + ".";
        const gone = (m.window_secs ?? 0) - rest;
        const until = m.percent > 0 && gone > 0 ? (100 - m.percent) * gone / m.percent : Infinity;
        if ((m.projected_percent ?? 0) >= 100 && until < rest)
            return "at this pace it runs out in " + span(until) + ", " + span(rest - until) + " before the reset.";
        return m.projected_percent !== undefined ? "on pace for " + m.projected_percent + "% by the reset." : "plenty left for now.";
    }

    function trouble(entry) {
        const text = entry.error ?? "";
        const login = String(entry.id).startsWith("anthropic") ? "claude" : String(entry.id).startsWith("opencode") ? "opencode auth login" : "";
        return login && /credential|auth|token|401|403|No such file|login/i.test(text) ? "Signed out. Run “" + login + "” in a terminal." : text.split("\n")[0];
    }

    function refresh() {
        fetch.running = true;
    }

    // Opens the window that holds a session: one of its parent processes owns it.
    function visit(session) {
        find.session = session;
        find.command = ["sh", "-c", 'p=$1; while [ "${p:-1}" -gt 1 ]; do echo "$p"; p=$(sed "s/.*) . //; s/ .*//" "/proc/$p/stat"); done', "sh", String(session.pid)];
        find.running = true;
    }

    Process {
        id: find
        property var session
        stdout: StdioCollector {
            onStreamFinished: {
                const parents = text.trim().split("\n").map(Number);
                const found = Object.values(Niri.windows).filter(w => parents.includes(w.pid));
                const best = found.find(w => w.title?.includes(find.session.name)) ?? found.find(w => w.title?.includes(find.session.folder)) ?? found[0];
                if (best) {
                    Ui.close();
                    Niri.focusWindow(best.id);
                }
            }
        }
    }

    Process {
        id: fetch
        command: ["ai-usagebar", "usage", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.entries = JSON.parse(text).entries ?? [];
                } catch (e) {}
            }
        }
    }

    Process {
        id: scan
        command: ["sh", "-c", `cd "$HOME/.claude/sessions" 2>/dev/null || exit 0
            for f in [0-9]*.json; do
                pid=\${f%.json}
                [ -r "/proc/$pid/stat" ] && jq -c --arg start "$(sed 's/.*) //' "/proc/$pid/stat" | cut -d' ' -f20)" \\
                    'select(.kind == "interactive" and (.procStart // $start | tostring) == $start) | {pid, status, name: (.name // ""), folder: (.cwd // "" | split("/") | last)}' "$f" 2>/dev/null
            done; true`]
        stdout: StdioCollector {
            onStreamFinished: {
                const next = text.trim() === "" ? [] : text.trim().split("\n").map(l => JSON.parse(l));
                if (JSON.stringify(next) !== JSON.stringify(root.sessions))
                    root.sessions = next;
            }
        }
    }

    Timer { interval: 300000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { interval: 5000; running: !Ui.locked; repeat: true; triggeredOnStart: true; onTriggered: scan.running = true }
}
