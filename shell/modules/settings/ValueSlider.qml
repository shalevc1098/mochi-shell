import QtQuick
import qs.theme
import qs.components

// Slider with a live value readout, for numeric settings.
Row {
    id: root

    property real value
    property real from: 0
    property real to: 1
    property real step: 0.05
    property int decimals: 2
    property string suffix: ""
    property string zeroText: "" // shown instead of 0 (e.g. "Never")

    signal moved(real value)

    spacing: Style.gapMd

    MSlider {
        width: root.width - readout.width - root.spacing
        height: 32
        value: root.value
        from: root.from
        to: root.to
        step: root.step / (root.to - root.from)
        wheelEnabled: false
        onMoved: v => root.moved(Number((Math.round(v / root.step) * root.step).toFixed(4)))
    }

    MText {
        id: readout

        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(48, implicitWidth)
        horizontalAlignment: Text.AlignRight
        text: root.zeroText && root.value === 0 ? root.zeroText : root.value.toFixed(root.decimals) + root.suffix
        color: Colors.surfaceVariantContent
        font.features: ({
                "tnum": 1
            })
    }
}
