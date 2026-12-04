import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.theme
import qs.components

// "Identify" in Settings > Displays: each monitor shows its name and model for a moment.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property ShellScreen modelData
        readonly property var info: Displays.byName(modelData?.name ?? "")

        screen: modelData
        anchors.top: true
        margins.top: 120
        implicitWidth: 560
        implicitHeight: 220
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: Displays.identifying || card.opacity > 0.01
        mask: Region {}
        WlrLayershell.namespace: "mochi-osd"
        WlrLayershell.layer: WlrLayer.Overlay

        Rectangle {
            id: card

            anchors.centerIn: parent
            width: Math.max(300, column.implicitWidth + Style.gapXl * 2)
            height: column.implicitHeight + Style.gapXl * 2
            radius: Style.radiusXl
            color: Colors.primaryContainer
            opacity: Displays.identifying ? 1 : 0
            scale: Displays.identifying ? 1 : 0.8

            Behavior on opacity {
                Anim {
                    kind: "effect"
                }
            }
            Behavior on scale {
                Anim {
                    kind: Displays.identifying ? "spatial" : "exit"
                }
            }

            Column {
                id: column

                anchors.centerIn: parent
                spacing: Style.gapXs

                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: win.modelData?.name ?? ""
                    color: Colors.primaryContainerContent
                    font.pixelSize: 56
                    font.weight: Font.Bold
                }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: win.info ? [win.info.make, win.info.model].filter(x => x).join(" ") : ""
                    color: Colors.primaryContainerContent
                    opacity: 0.8
                    font.pixelSize: Style.textLg
                }
            }
        }
    }
}
