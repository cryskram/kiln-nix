import QtQuick

// The sky right now: the sun or moon where it is, over water that reflects it.
Item {
    id: root
    readonly property bool low: Sky.day && (Sky.arc < 0.12 || Sky.arc > 0.88)
    readonly property var tones: !Sky.day ? [Theme.night, "#2b2d4f", "#5b4a73"] : low ? ["#4a4d78", "#c77f9b", Theme.sun] : ["#4f6fae", "#8f86b5", "#e8a98c"]
    onTonesChanged: scene.requestPaint()

    Rectangle {
        anchors.fill: parent
        topLeftRadius: 29
        topRightRadius: 29
        opacity: 0.75
        gradient: Gradient {
            GradientStop { position: 0; color: root.tones[0] }
            GradientStop { position: 0.52; color: root.tones[1] }
            GradientStop { position: 0.77; color: root.tones[2] }
            GradientStop { position: 0.775; color: Qt.alpha(Theme.night, 0.55) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    Canvas {
        id: scene
        anchors.fill: parent
        readonly property real t: Sky.arc
        onTChanged: requestPaint()
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const sea = height * 0.775, a = 34, b = width - 34, top = -height * 0.42;
            const x = (1 - t) * (1 - t) * a + 2 * (1 - t) * t * width / 2 + t * t * b;
            const y = (1 - t) * (1 - t) * sea + 2 * (1 - t) * t * top + t * t * sea;
            const body = Sky.day ? "249,226,175" : "205,214,244";

            c.setLineDash([2, 7]);
            c.lineCap = "round";
            c.lineWidth = 2;
            c.strokeStyle = "rgba(255,255,255,0.4)";
            c.beginPath();
            c.moveTo(a, sea);
            c.quadraticCurveTo(width / 2, top, b, sea);
            c.stroke();

            c.save();
            c.beginPath();
            c.rect(0, 0, width, sea);
            c.clip();
            const halo = c.createRadialGradient(x, y, 4, x, y, 56);
            halo.addColorStop(0, `rgba(${body},0.75)`);
            halo.addColorStop(1, `rgba(${body},0)`);
            c.fillStyle = halo;
            c.fillRect(x - 56, y - 56, 112, 112);
            c.fillStyle = `rgb(${body})`;
            c.beginPath();
            c.arc(x, y, 14, 0, 2 * Math.PI);
            c.fill();
            c.restore();

            for (let i = 0; i < 6; i++) {
                const w = 54 - i * 7 + i % 2 * 14;
                c.fillStyle = `rgba(${body},${0.55 - i * 0.09})`;
                c.fillRect(x - w / 2, sea + 5 + i * 7, w, 3);
            }
        }
    }

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 74
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Sky.temperature; size: 62; weight: 700; visible: text !== ""; style: Text.Raised; styleColor: "#40000000" }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Sky.outlook; size: 15 }
    }
}
