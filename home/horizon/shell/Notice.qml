import QtQuick
import Quickshell.Widgets

// One notification, as a popup or in the list.
Rectangle {
    id: root
    property var notice
    property bool popup: false
    property int more: 0

    implicitHeight: Math.max(66, text.height + 28)
    radius: 22
    color: "transparent"

    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: Notices.activate(root.notice) }
    TapHandler { acceptedButtons: Qt.MiddleButton | Qt.RightButton; onTapped: Notices.dismiss(root.notice) }

    ClippingRectangle {
        x: 16
        y: 14
        width: 40
        height: 40
        radius: root.notice?.image ? 12 : 0
        color: "transparent"
        Image { anchors.fill: parent; source: root.notice?.image ?? ""; visible: status === Image.Ready; fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(96, 96) }
        AppIcon { anchors.fill: parent; visible: !root.notice?.image; app: root.notice?.desktopEntry || root.notice?.appIcon || root.notice?.appName || "" }
    }

    Column {
        id: text
        x: 70
        y: 13
        width: parent.width - x - 18
        spacing: 2
        Item {
            width: parent.width
            height: title.height
            Label { id: title; width: parent.width - age.width - 8; text: root.notice?.summary || root.notice?.appName || ""; size: 16; weight: 700 }
            Label { id: age; anchors.right: parent.right; y: 3; text: root.notice ? hover.hovered ? "Dismiss" : Notices.age(root.notice) : ""; size: 12; color: hover.hovered ? Theme.sun : Theme.dim; MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Notices.dismiss(root.notice) } }
        }
        Label {
            width: parent.width
            visible: text !== ""
            // Pictures in the text would be fetched from the web, which tells the sender it was seen.
            text: (root.notice?.body ?? "").replace(/<\s*img\b[^>]*>?/gi, " ")
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            maximumLineCount: root.popup ? 3 : 5
            size: 14
            color: Theme.soft
            linkColor: Theme.calm
            onLinkActivated: link => Qt.openUrlExternally(link)
        }
        Label { visible: root.popup && root.more > 0; text: root.more + " more waiting"; size: 12; color: Theme.dim }
        Flow {
            width: parent.width
            topPadding: 6
            spacing: 6
            visible: actions.count > 0
            Repeater {
                id: actions
                model: root.notice?.actions.filter(a => a.identifier !== "default") ?? []
                Rectangle {
                    id: button
                    required property var modelData
                    width: name.implicitWidth + 26
                    height: 32
                    radius: 11
                    color: press.containsMouse ? Theme.hover : Theme.raised
                    Label { id: name; anchors.centerIn: parent; text: button.modelData.text; size: 14; weight: 600 }
                    MouseArea {
                        id: press
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const action = button.modelData;
                            Notices.hide(root.notice);
                            action.invoke();
                        }
                    }
                }
            }
        }
    }
}
