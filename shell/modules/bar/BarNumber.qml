import QtQuick
import qs.components

// A number on the bar that changes (CPU %, memory, volume, the weather...). It keeps its width as
// it changes: room for `room` from the start (grown only once a value went past what it had
// shown, 1% -> 25% widened the pill and pushed its whole island over), more if a value is wider
// still, and every digit one width. The number sits right after its icon and the spare room goes
// to the pill's end: right-aligned, "2%" in room for "88%" left a digit-wide hole after the icon.
MText {
    id: root

    property string room: "88%" // about the widest it usually gets
    property bool vertical: false
    property real widest: 0

    width: vertical ? implicitWidth : Math.max(implicitWidth, widest, Math.ceil(metrics.advanceWidth))
    horizontalAlignment: vertical ? Text.AlignHCenter : Text.AlignLeft
    onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
    // down a side bar it's as wide as it is (the bar is narrow); start over when it turns
    onVerticalChanged: widest = 0
    font.features: ({
            "tnum": 1
        })

    TextMetrics {
        id: metrics

        font: root.font
        text: root.room
    }
}
