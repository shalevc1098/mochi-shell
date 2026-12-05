pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import Quickshell
import qs.services
import qs.theme
import qs.components

// Keyboard layouts configured in Hyprland; pick one to switch.
Popout {
    id: root

    readonly property var names: ({
            us: "English (US)",
            gb: "English (UK)",
            il: "Hebrew",
            ru: "Russian",
            ua: "Ukrainian",
            de: "German",
            fr: "French",
            es: "Spanish",
            it: "Italian",
            pt: "Portuguese",
            br: "Portuguese (Brazil)",
            ar: "Arabic",
            ara: "Arabic",
            tr: "Turkish",
            pl: "Polish",
            nl: "Dutch",
            se: "Swedish",
            no: "Norwegian",
            dk: "Danish",
            fi: "Finnish",
            gr: "Greek",
            jp: "Japanese",
            kr: "Korean",
            cn: "Chinese",
            in: "Indian",
            ir: "Persian",
            cz: "Czech",
            hu: "Hungarian",
            ro: "Romanian"
        })

    name: "layouts"
    fallbackAlign: "right"
    contentWidth: Config.panels.layoutsWidth
    contentHeight: column.implicitHeight + Style.gapSm * 2
    radius: Style.radiusLg

    Column {
        id: column

        x: Style.gapSm
        y: Style.gapSm
        width: parent.width - Style.gapSm * 2

        MText {
            leftPadding: Style.gapSm
            height: 32
            text: "Keyboard layout"
            color: Colors.primary
            font.weight: Font.DemiBold
        }

        Repeater {
            model: Kb.layouts

            Rectangle {
                id: item

                required property string modelData
                required property int index
                readonly property bool current: index === Kb.index

                width: column.width
                height: 44
                radius: Style.radiusSm
                color: current ? Colors.selected : "transparent"

                StateLayer {
                    color: item.current ? Colors.selectedContent : Colors.surfaceContent
                    onClicked: {
                        Quickshell.execDetached(["hyprctl", "switchxkblayout", "current", String(item.index)]);
                        Ui.close();
                    }
                }

                Rectangle {
                    x: Style.gapSm
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 26
                    radius: Style.radiusXs
                    color: item.current ? Colors.alpha(Colors.selectedContent, 0.16) : Colors.field

                    MText {
                        anchors.centerIn: parent
                        optical: true
                        text: item.modelData.toUpperCase()
                        font.pixelSize: Style.textXs
                        font.weight: Font.Bold
                        color: item.current ? Colors.selectedContent : Colors.surfaceContent
                    }
                }

                MText {
                    x: 52
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.names[item.modelData] ?? item.modelData
                    font.weight: item.current ? Font.DemiBold : Font.Normal
                    color: item.current ? Colors.selectedContent : Colors.surfaceContent
                }
            }
        }
    }
}
