pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which panel is open, and the few choices that survive a restart.
Singleton {
    id: root

    property string panel: ""
    property string page: "notifications"
    property bool locked: false
    property bool awake: false
    property var menu: null
    property string query: ""
    property alias saved: store
    property var shots: ({})
    // A picture being tried in the picker, else the living sky's, else the chosen one.
    property string trial: ""
    readonly property string wallpaper: trial || (store.living && Sky.picture) || store.wallpaper
    // Where the bar visibly ends, so the gap below it equals the one at the bottom of the screen.
    readonly property int bar: store.island ? 42 : 38
    readonly property string screen: Niri.output || (Quickshell.screens[0]?.name ?? "")

    function open(name, at) {
        if (locked)
            return;
        if (menu && name !== "launcher")
            answer("");
        page = at || "notifications";
        panel = name;
    }

    function toggle(name, at) {
        if (panel === name && (!at || page === at))
            close();
        else
            open(name, at);
    }

    function close() {
        if (menu)
            answer("");
        panel = "";
        query = "";
    }

    function answer(text) {
        const dir = menu?.dir;
        menu = null;
        if (dir)
            Quickshell.execDetached(["sh", "-c", 'printf "%s" "$1" >"$2/out"', "sh", text, dir]);
    }

    // niri starts apps in their own scope, so they outlive a restart of the shell.
    function spawn(command) {
        Quickshell.execDetached(["niri", "msg", "action", "spawn", "--", ...command]);
    }

    FileView {
        path: Theme.stateDir + "/state.json"
        blockLoading: true
        printErrors: false
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: store
            property string wallpaper: Theme.wallpaper
            property bool living: true
            property bool quiet: false
            property bool warm: false
            property bool island: false
            property bool still: false
            property var launches: ({})
        }
    }
}
