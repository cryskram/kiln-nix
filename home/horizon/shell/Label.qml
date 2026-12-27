import QtQuick

Text {
    property int size: 15
    property int weight: 500

    color: Theme.text
    elide: Text.ElideRight
    textFormat: Text.PlainText
    font.family: Theme.font
    font.pixelSize: size
    font.weight: weight
    font.variableAxes: ({ "opsz": Math.max(12, Math.min(96, size)) })
}
