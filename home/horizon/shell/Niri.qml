pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var windows: ({})
    property var workspaces: []
    property var focusedId: null
    property bool overview: false
    property var casts: []
    readonly property var shared: casts.filter(c => c.is_active && c.kind === "PipeWire")
    property var strips: ({})
    property var views: ({})

    readonly property var focused: windows[focusedId] ?? null
    readonly property string output: workspaces.find(w => w.is_focused)?.output ?? ""

    function action(...args) {
        Quickshell.execDetached(["niri", "msg", "action", ...args]);
    }

    function focusWindow(id) {
        action("focus-window", "--id", String(id));
    }

    function workspacesOn(output) {
        return workspaces.filter(w => w.output === output).sort((a, b) => a.idx - b.idx);
    }

    function activeOn(output) {
        return workspaces.find(w => w.output === output && w.is_active) ?? null;
    }

    // niri does not report how far a workspace is scrolled. It scrolls just enough to show the
    // focused column, so following the focus gives the same answer (except after center-column).
    function arrange() {
        const result = {};
        for (const ws of workspaces) {
            const columns = {};
            for (const w of Object.values(windows)) {
                const at = w.layout.pos_in_scrolling_layout;
                if (w.workspace_id !== ws.id || !at)
                    continue;
                (columns[at[0]] = columns[at[0]] ?? []).push(w);
            }
            let x = 0;
            const strip = Object.keys(columns).map(Number).sort((a, b) => a - b).map(i => {
                const tiles = columns[i].sort((a, b) => a.layout.pos_in_scrolling_layout[1] - b.layout.pos_in_scrolling_layout[1]);
                const width = Math.max(...tiles.map(t => t.layout.tile_size[0]));
                const column = { x, width, tiles, active: tiles.some(t => t.id === ws.active_window_id) };
                x += width + Theme.gap;
                return column;
            });
            const screen = Quickshell.screens.find(s => s.name === ws.output);
            const span = screen?.width ?? 1920;
            const at = strip.find(c => c.active);
            let view = views[ws.id] ?? -Theme.gap;
            if (at) {
                if (at.width + 2 * Theme.gap >= span)
                    view = at.x - Math.max(0, (span - at.width) / 2);
                else
                    view = Math.min(Math.max(view, at.x + at.width + Theme.gap - span), at.x - Theme.gap);
            }
            views[ws.id] = view;
            result[ws.id] = { columns: strip, view, span, total: Math.max(0, x - Theme.gap) };
        }
        strips = result;
    }

    function handle(event) {
        const [kind, data] = Object.entries(event)[0];
        const patch = (id, change) => {
            if (windows[id])
                windows = Object.assign({}, windows, { [id]: Object.assign({}, windows[id], change) });
        };
        switch (kind) {
        case "WorkspacesChanged":
            workspaces = data.workspaces;
            break;
        case "WorkspaceActivated": {
            const output = workspaces.find(w => w.id === data.id)?.output;
            workspaces = workspaces.map(w => Object.assign({}, w, {
                is_active: w.output === output ? w.id === data.id : w.is_active,
                is_focused: data.focused ? w.id === data.id : w.is_focused
            }));
            break;
        }
        case "WorkspaceActiveWindowChanged":
            workspaces = workspaces.map(w => w.id === data.workspace_id ? Object.assign({}, w, { active_window_id: data.active_window_id }) : w);
            break;
        case "WorkspaceUrgencyChanged":
            workspaces = workspaces.map(w => w.id === data.id ? Object.assign({}, w, { is_urgent: data.urgent }) : w);
            break;
        case "WindowsChanged":
            windows = data.windows.reduce((all, w) => { all[w.id] = w; return all; }, {});
            focusedId = data.windows.find(w => w.is_focused)?.id ?? null;
            break;
        case "WindowOpenedOrChanged":
            windows = Object.assign({}, windows, { [data.window.id]: data.window });
            if (data.window.is_focused)
                focusedId = data.window.id;
            break;
        case "WindowClosed": {
            const rest = Object.assign({}, windows);
            delete rest[data.id];
            windows = rest;
            break;
        }
        case "WindowFocusChanged":
            focusedId = data.id;
            break;
        case "WindowFocusTimestampChanged":
            patch(data.id, { focus_timestamp: data.focus_timestamp });
            break;
        case "WindowUrgencyChanged":
            patch(data.id, { is_urgent: data.urgent });
            break;
        case "WindowLayoutsChanged": {
            const next = Object.assign({}, windows);
            for (const [id, layout] of data.changes)
                if (next[id])
                    next[id] = Object.assign({}, next[id], { layout });
            windows = next;
            break;
        }
        case "OverviewOpenedOrClosed":
            overview = data.is_open;
            break;
        case "CastsChanged":
            casts = data.casts;
            break;
        case "CastStartedOrChanged":
            casts = [...casts.filter(c => c.stream_id !== data.cast.stream_id), data.cast];
            break;
        case "CastStopped":
            casts = casts.filter(c => c.stream_id !== data.stream_id);
            break;
        }
        Qt.callLater(arrange);
    }

    Socket {
        id: socket
        path: Quickshell.env("NIRI_SOCKET") ?? ""
        connected: path !== ""
        onConnectedChanged: {
            if (connected) {
                write('"EventStream"\n');
                flush();
            }
        }
        parser: SplitParser {
            onRead: line => {
                const event = JSON.parse(line);
                if (!("Ok" in event) && !("Err" in event))
                    root.handle(event);
            }
        }
    }
}
