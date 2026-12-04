import QtQuick
import qs.theme

// Material Symbols Rounded glyph; `fill` switches between outlined and filled.
// Native rendering is required: the default distance-field renderer caches glyphs without the
// variable font axes, so filled icons come out hollow or half drawn.
Text {
    id: root

    property string icon
    property real fill: 0
    property int weight: 400
    property real size: 20

    text: icon
    color: Colors.surfaceContent
    renderType: Text.NativeRendering
    font.family: Style.iconFont
    font.pixelSize: size
    font.variableAxes: ({
            "FILL": root.fill,
            "wght": root.weight,
            "opsz": Math.max(20, Math.min(48, root.size)),
            "GRAD": 0
        })
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    Behavior on color {
        CAnim {}
    }
}
