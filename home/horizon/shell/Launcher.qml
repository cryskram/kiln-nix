import QtQuick
import Quickshell
import Quickshell.Io

// Type to find. A first character picks another kind of thing: = ; : >
FocusScope {
    id: root
    property list<Item> cards: [card]
    property var clips: []
    property var emoji: []
    property var choices: []
    property var menu: Ui.menu
    readonly property string mode: menu ? "menu" : ({ "=": "sum", ";": "clip", ":": "emoji", ">": "run" })[input.text[0]] ?? "find"
    readonly property string query: (mode === "find" || mode === "menu" ? input.text : input.text.slice(1)).trim()
    readonly property var results: ({ menu: listMenu, sum: listSum, clip: listClips, emoji: listEmoji, run: listRun, find: listFind })[mode]()

    function score(text, words) {
        const t = (text ?? "").toLowerCase();
        const q = words.toLowerCase();
        if (!q)
            return 1;
        if (t.startsWith(q))
            return 100 - Math.min(20, t.length - q.length);
        if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q)))
            return 70;
        if (t.includes(q))
            return 45;
        let at = -1;
        for (const c of q) {
            at = t.indexOf(c, at + 1);
            if (at < 0)
                return 0;
        }
        return 12;
    }

    function rank(items, keep) {
        return items.filter(i => i.score > 0).sort((a, b) => b.score - a.score).slice(0, keep);
    }

    function start(app) {
        const count = Object.assign({}, Ui.saved.launches);
        count[app.id] = (count[app.id] ?? 0) + 1;
        Ui.saved.launches = count;
        Ui.spawn(app.runInTerminal ? ["ghostty", "-e", ...app.command] : [...app.command]);
    }

    function listFind() {
        const windows = query === "" ? [] : Object.values(Niri.windows).map(w => ({
            app: DesktopEntries.heuristicLookup(w.app_id)?.icon ?? w.app_id,
            title: w.title ?? w.app_id,
            detail: "Open window",
            score: Math.max(score(w.title, query), score(w.app_id, query)) > 40 ? Math.max(score(w.title, query), score(w.app_id, query)) + 6 : 0,
            run: () => Niri.focusWindow(w.id)
        }));
        const apps = DesktopEntries.applications.values.filter(a => !a.noDisplay).map(a => {
            const match = Math.max(score(a.name, query), 0.8 * score(a.genericName, query), ...(query.length > 2 ? a.keywords.map(k => 0.6 * score(k, query)) : [0]));
            return {
                app: a.icon,
                title: a.name,
                detail: a.comment || a.genericName,
                score: match > 0 ? match + Math.min(15, 3 * Math.log2(1 + (Ui.saved.launches[a.id] ?? 0))) : 0,
                run: () => start(a)
            };
        });
        const actions = query === "" ? [] : [
            ["lock", "Lock", "Lock the screen", () => Quickshell.execDetached(["horizon-lock"])],
            ["wallpaper", "Wallpaper", "Choose another wallpaper", () => Qt.callLater(() => Ui.open("wallpaper"))],
            ["power_settings_new", "Power", "Log out, sleep, restart or shut down", () => Qt.callLater(() => Ui.open("session"))],
            ["toolbar", "Bar style", "With or without a glass background", () => Ui.saved.island = !Ui.saved.island],
            ["animation", "Animations", Ui.saved.still ? "Turn movement on" : "Turn movement off", () => Ui.saved.still = !Ui.saved.still],
            ["desktop_windows", "Screens", "Extend, mirror or scale", () => Qt.callLater(() => Ui.open("day", "screens"))],
            ["videocam", Tools.recording ? "Stop recording" : "Record screen", "Drag an area, or click for the whole screen", () => Qt.callLater(Tools.record)],
            ["colorize", "Pick a colour", "Copy a colour from the screen", () => Qt.callLater(Tools.pick)],
            ["content_paste", "Clipboard", "Things you copied", () => Qt.callLater(() => { Ui.query = ";"; Ui.open("launcher"); })]
        ].map(([icon, title, detail, run]) => ({ icon, title, detail, run, score: score(title, query) > 40 ? score(title, query) - 5 : 0 }));
        return rank([...windows, ...apps, ...actions], 40);
    }

    function listSum() {
        const text = query.replace(/\^/g, "**").replace(/,/g, "");
        if (!text)
            return [];
        // Only digits and operators reach the evaluator.
        if (!/^[\d\s.+\-*/%()]+$/.test(text))
            return [];
        try {
            const value = Function("return (" + text + ")")();
            if (!Number.isFinite(value))
                return [];
            const shown = String(Number(value.toPrecision(12)));
            return [{ icon: "calculate", title: shown, detail: "Copy the result", run: () => Quickshell.execDetached(["wl-copy", "--", shown]) }];
        } catch (e) {
            return [];
        }
    }

    function listClips() {
        return clips.filter(c => c.text.toLowerCase().includes(query.toLowerCase())).slice(0, 60).map(c => ({
            icon: c.text.startsWith("[[ binary data") ? "image" : "content_paste",
            title: c.text.startsWith("[[ binary data") ? "Image, " + c.text.replace(/^\[\[ binary data |\]\]$/g, "").trim() : c.text,
            run: () => Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist decode | wl-copy', "sh", c.line]),
            forget: () => { Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" | cliphist delete', "sh", c.line]); root.clips = root.clips.filter(o => o !== c); }
        }));
    }

    function listEmoji() {
        const words = query.toLowerCase().split(/\s+/);
        return emoji.filter(e => words.every(w => e.name.includes(w))).slice(0, 60).map(e => ({
            glyph: e.glyph,
            title: e.name,
            run: () => Quickshell.execDetached(["wl-copy", "--", e.glyph])
        }));
    }

    function listRun() {
        return query === "" ? [] : [
            { icon: "play_arrow", title: query, detail: "Run", run: () => Ui.spawn(["sh", "-c", query]) },
            { icon: "terminal", title: query, detail: "Run in a terminal", run: () => Ui.spawn(["ghostty", "--wait-after-command=true", "-e", "sh", "-c", query]) }
        ];
    }

    function listMenu() {
        return rank(choices.map((c, i) => ({ icon: "chevron_right", title: c, score: score(c, query) - i / 1000, run: () => Ui.answer(c) })), 60);
    }

    function choose() {
        const item = results[list.currentIndex];
        if (!item)
            return;
        item.run();
        Ui.close();
    }

    Component.onCompleted: { menu = Ui.menu; input.text = Ui.query; Ui.query = ""; input.forceActiveFocus(); }
    onResultsChanged: list.currentIndex = 0
    Connections { target: Ui; function onMenuChanged() { if (Ui.menu) root.menu = Ui.menu; } function onQueryChanged() { if (Ui.query !== "") { input.text = Ui.query; Ui.query = ""; } } }

    Process {
        running: root.mode === "clip"
        command: ["cliphist", "list"]
        stdout: StdioCollector { onStreamFinished: root.clips = text.split("\n").filter(l => l).map(line => ({ line, text: line.slice(line.indexOf("\t") + 1) })) }
    }
    FileView {
        path: root.mode === "emoji" ? Theme.emoji : ""
        onLoaded: root.emoji = text().split("\n").filter(l => l).map(l => ({ glyph: l.split("\t")[0], name: l.split("\t")[1] }))
    }
    FileView {
        path: root.menu ? root.menu.dir + "/in" : ""
        onLoaded: root.choices = text().split("\n").filter(l => l)
    }

    Glass {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(parent.height * 0.17)
        width: 580
        height: list.y + list.height + foot.height
        MouseArea { anchors.fill: parent }

        TextInput {
            id: input
            x: 30
            y: 16
            width: parent.width - 60
            height: 46
            focus: true
            clip: true
            color: Theme.text
            verticalAlignment: TextInput.AlignVCenter
            font.family: Theme.font
            font.pixelSize: 23
            font.weight: 600
            selectionColor: Theme.sun
            cursorDelegate: Rectangle {
                width: 3
                radius: 2
                color: Theme.sun
                SequentialAnimation on opacity { loops: Animation.Infinite; PauseAnimation { duration: 600 } NumberAnimation { to: 0.2; duration: 200 } NumberAnimation { to: 1; duration: 200 } }
            }
            Label { visible: input.text === ""; anchors.verticalCenter: parent.verticalCenter; x: 10; text: root.menu?.prompt ?? "Where to?"; size: 23; weight: 600; color: Qt.alpha(Theme.text, 0.3) }

            onAccepted: root.choose()
            Keys.onPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier;
                const step = event.key === Qt.Key_Down || event.key === Qt.Key_Tab || ctrl && (event.key === Qt.Key_N || event.key === Qt.Key_J) ? 1
                    : event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || ctrl && (event.key === Qt.Key_P || event.key === Qt.Key_K) ? -1 : 0;
                if (step) {
                    list.currentIndex = Math.max(0, Math.min(list.count - 1, list.currentIndex + step));
                    event.accepted = true;
                } else if (event.key === Qt.Key_Delete && root.results[list.currentIndex]?.forget) {
                    root.results[list.currentIndex].forget();
                    event.accepted = true;
                }
            }
        }

        ListView {
            id: list
            x: 12
            y: 68
            width: parent.width - 24
            height: Math.min(7, count) * 50
            clip: true
            spacing: 2
            model: root.results.length
            highlightMoveDuration: Motion.quick
            highlight: Rectangle { radius: 14; color: Qt.alpha(Theme.sun, 0.17) }
            Behavior on height { Glide {} }
            boundsBehavior: Flickable.StopAtBounds
            delegate: Entry {
                id: row
                required property int index
                readonly property var item: root.results[index] ?? null
                width: list.width
                height: 48
                compact: true
                lit: ListView.isCurrentItem
                icon: item?.icon ?? ""
                app: item?.app ?? (item && !item.icon && !item.glyph ? "application-x-executable" : "")
                title: item?.title ?? ""
                detail: item?.detail ?? ""
                onTapped: { list.currentIndex = index; root.choose(); }
                Label { visible: !!row.item?.glyph; parent: row; x: 15; anchors.verticalCenter: parent.verticalCenter; text: row.item?.glyph ?? ""; size: 22; font.family: "Noto Color Emoji" }
                Icon { visible: row.lit; height: row.height; text: "keyboard_return"; color: Theme.sun }
            }
        }

        Item {
            id: foot
            x: 30
            y: list.y + list.height
            width: parent.width - 60
            height: 44
            Row {
                visible: root.mode === "find" || list.count > 0
                anchors.verticalCenter: parent.verticalCenter
                spacing: 24
                Repeater {
                    model: root.menu ? [] : [["=", "sum"], [";", "clipboard"], [":", "emoji"], [">", "command"]]
                    Label {
                        required property var modelData
                        textFormat: Text.StyledText
                        text: "<b>" + modelData[0].replace(">", "&gt;") + "</b>&nbsp; " + modelData[1]
                        size: 13
                        color: root.mode === ({ "=": "sum", ";": "clip", ":": "emoji", ">": "run" })[modelData[0]] ? Theme.sun : Theme.dim
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: input.text = modelData[0] }
                    }
                }
            }
            Label { visible: root.mode !== "find" && list.count === 0; anchors.verticalCenter: parent.verticalCenter; size: 15; color: Theme.dim
                text: ({ sum: "Type a sum, such as 12 * 1.18", clip: "Nothing copied yet", emoji: "No emoji with that name", run: "Type a command", menu: "Nothing matches" })[root.mode] ?? "" }
        }
    }
}
