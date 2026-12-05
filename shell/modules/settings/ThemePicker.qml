pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.theme
import qs.components

// The ready-made themes as cards in their own colors (Settings > Colors, the welcome steps).
Flow {
    width: parent.width
    spacing: Style.gapSm

    Repeater {
        model: Colors.presets

        Rectangle {
            id: themeCard

            required property var modelData
            readonly property var v: Colors.dark ? modelData.dark : modelData.light
            readonly property bool chosen: Config.theme.preset === modelData.id

            width: 148
            height: 64
            radius: Style.radiusMd
            color: v.bg
            border.width: chosen ? 2 : 1
            border.color: chosen ? Colors.primary : Colors.outlineVariant
            scale: themeHit.pressed ? 0.95 : 1

            MText {
                x: Style.gapSm
                y: Style.gapSm
                text: themeCard.modelData.name
                color: themeCard.v.fg
                font.pixelSize: Style.textSm
                font.weight: Font.Medium
            }

            Row {
                x: Style.gapSm
                anchors.bottom: parent.bottom
                anchors.bottomMargin: Style.gapSm
                spacing: 4

                Repeater {
                    model: [themeCard.v.a1, themeCard.v.a2, themeCard.v.a3, themeCard.v.err]

                    Rectangle {
                        required property string modelData

                        width: 16
                        height: 16
                        radius: 8
                        color: modelData
                    }
                }
            }

            MouseArea {
                id: themeHit

                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Config.theme.preset = themeCard.modelData.id
            }

            Behavior on scale {
                Anim {
                    kind: "press"
                }
            }
        }
    }
}
