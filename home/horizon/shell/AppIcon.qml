import QtQuick
import Quickshell
import Quickshell.Widgets

IconImage {
    property string app
    property string icon: DesktopEntries.heuristicLookup(app)?.icon ?? app

    source: icon.startsWith("/") ? "file://" + icon : icon.includes("://") ? icon : Quickshell.iconPath(icon || "application-x-executable", "application-x-executable")
    asynchronous: true
}
