pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root

    readonly property var all: server.trackedNotifications.values.slice().reverse()
    property var popups: []
    property var times: ({})

    function dismiss(notice) {
        hide(notice);
        notice.dismiss();
    }

    function hide(notice) {
        popups = popups.filter(n => n !== notice);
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
        dismiss(notice);
        Ui.close();
    }

    function age(notice) {
        const m = Math.max(0, Math.round((Sky.now - (times[notice.id] ?? Sky.now)) / 60000));
        return m < 1 ? "now" : m < 60 ? m + " min" : m < 1440 ? Math.floor(m / 60) + " h" : Math.floor(m / 1440) + " d";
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
            root.popups = [notice, ...root.popups.filter(n => n.id !== notice.id)].slice(0, 4);
        }
    }
}
