pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    readonly property var all: server.trackedNotifications.values.slice().reverse()
    property var popups: []
    property var leaving: []
    property var times: ({})

    readonly property var groups: {
        const found = [];
        for (const notice of all) {
            const app = appOf(notice);
            const group = found.find(g => g.app === app);
            if (group)
                group.items.push(notice);
            else
                found.push({ app, items: [notice] });
        }
        return found;
    }

    function appOf(notice) {
        return notice?.desktopEntry || notice?.appName || "";
    }

    function waiting(notice) {
        return Math.max(0, all.filter(n => appOf(n) === appOf(notice)).length - 1);
    }

    function dismiss(notice) {
        hide(notice);
        notice.dismiss();
    }

    // A popup slides away first; its card then calls drop.
    function hide(notice) {
        if (!popups.includes(notice) || leaving.includes(notice))
            return;
        leaving = [...leaving, notice];
        if (Ui.panel === "day" || Ui.locked || Motion.still)
            drop(notice);
    }

    function drop(notice) {
        popups = popups.filter(n => n !== notice);
        leaving = leaving.filter(n => n !== notice);
    }

    function settle() {
        popups = popups.filter(n => !leaving.includes(n));
        leaving = [];
    }

    function clear() {
        for (const notice of all)
            dismiss(notice);
    }

    function activate(notice) {
        const action = notice.actions.find(a => a.identifier === "default");
        const window = Object.values(Niri.windows).find(w => w.app_id && [notice.desktopEntry, notice.appName].some(n => n && n.toLowerCase() === w.app_id.toLowerCase()));
        if (action)
            action.invoke();
        else if (window)
            Niri.focusWindow(window.id);
        // An action closes its notification itself, unless the app wants it to stay.
        if (!action || notice?.resident)
            dismiss(notice);
        else
            hide(notice);
        Ui.close();
    }

    function age(notice) {
        const m = Math.max(0, Math.round((Sky.now - (times[notice.id] ?? Sky.now)) / 60000));
        return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d";
    }

    Connections {
        target: Ui
        function onPanelChanged() {
            if (Ui.panel === "day")
                root.popups = root.leaving = [];
        }
    }

    NotificationServer {
        id: server
        keepOnReload: true
        actionsSupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: notice => {
            notice.tracked = true;
            root.times[notice.id] = new Date();
            notice.closed.connect(() => root.hide(notice));
            if (notice.lastGeneration || Ui.locked || (Ui.saved.quiet && notice.urgency !== NotificationUrgency.Critical))
                return;
            // One popup per app: a newer message replaces the last one, unless that was critical.
            root.popups = [notice, ...root.popups.filter(n => n.id !== notice.id && (root.appOf(n) !== root.appOf(notice) || n.urgency === NotificationUrgency.Critical))].slice(0, 3);
        }
    }
}
