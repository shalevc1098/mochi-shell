pragma ComponentBehavior: Bound

import QtQuick
import qs.theme
import qs.components

// Connected button group (Material 3 Expressive): the chosen segment fills and rounds out.
Row {
    id: root

    property var options: [] // [{ value, label, icon? }]
    property var value

    signal picked(var value)

    spacing: 2

    Repeater {
        model: root.options

        Rectangle {
            id: seg

            required property var modelData
            required property int index
            readonly property bool chosen: root.value === modelData.value
            readonly property bool first: index === 0
            readonly property bool last: index === root.options.length - 1
            readonly property real full: height / 2
            readonly property real inner: Style.radiusXs

            height: 36
            width: label.implicitWidth + Style.gapLg * 2
            color: chosen ? Colors.primary : Colors.field
            topLeftRadius: chosen || first ? full : inner
            bottomLeftRadius: chosen || first ? full : inner
            topRightRadius: chosen || last ? full : inner
            bottomRightRadius: chosen || last ? full : inner
            scale: area.held ? 0.92 : 1

            MText {
                id: label

                scale: 1 / seg.scale // the squish is for the segment; the label stays sharp
                anchors.centerIn: parent
                text: seg.modelData.label
                color: seg.chosen ? Colors.primaryContent : Colors.surfaceContent
                font.pixelSize: Style.textSm
                font.weight: Font.Medium
            }

            StateLayer {
                id: area

                color: seg.chosen ? Colors.primaryContent : Colors.surfaceContent
                onClicked: root.picked(seg.modelData.value)
            }

            Behavior on topLeftRadius {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on bottomLeftRadius {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on topRightRadius {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on bottomRightRadius {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on scale {
                Anim {
                    kind: "press"
                }
            }
            Behavior on color {
                CAnim {}
            }
        }
    }
}
