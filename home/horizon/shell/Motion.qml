pragma Singleton
import QtQuick
import Quickshell

// One set of timings, so that everything moves alike. "still" turns movement off.
Singleton {
    readonly property bool still: Ui.saved.still
    readonly property int quick: still ? 0 : 130
    readonly property int normal: still ? 0 : 220
    readonly property int slow: still ? 0 : 340
    readonly property int enter: Easing.OutQuint
    readonly property int leave: Easing.InCubic
}
