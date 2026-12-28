import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: root
    color: Theme.night
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "horizon-wallpaper"
    anchors { top: true; bottom: true; left: true; right: true }

    Image {
        id: below
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width * root.devicePixelRatio, 0)
        asynchronous: true
    }

    Image {
        id: above
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        sourceSize: below.sourceSize
        asynchronous: true
        source: "file://" + Ui.wallpaper
        opacity: 0
        onStatusChanged: {
            if (status === Image.Ready)
                appear.restart();
            else if (status === Image.Error && Ui.wallpaper !== Theme.wallpaper) {
                Ui.saved.living = false;
                Ui.saved.wallpaper = Theme.wallpaper;
            }
        }

        NumberAnimation on opacity {
            id: appear
            running: false
            from: 0
            to: 1
            duration: Motion.still ? 0 : Ui.trial || !Ui.saved.living ? 700 : 6000
            easing.type: Easing.InOutQuad
            onFinished: below.source = above.source
        }
    }
}
