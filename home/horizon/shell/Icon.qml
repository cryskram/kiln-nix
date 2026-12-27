import QtQuick

Text {
    property int size: 20

    color: Theme.text
    font.family: "Material Symbols Rounded"
    font.pixelSize: size
    font.weight: 500
    font.variableAxes: ({ "FILL": 1 })
    renderType: Text.NativeRendering
    verticalAlignment: Text.AlignVCenter
    horizontalAlignment: Text.AlignHCenter
}
