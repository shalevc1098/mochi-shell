import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// After a display change: "Keep these display settings?" with a countdown, in the middle of the
// focused monitor (like Windows). Its own window, so it shows even if the settings closed or the
// layout moved; with no answer the change goes back by itself.
PanelWindow {
    id: root

    readonly property bool shown: Displays.confirming

    screen: Quickshell.screens.find(s => s.name === Ui.focusedScreen()) ?? Quickshell.screens[0]
    // no anchors: centered on the monitor
    // room around the card for its whole shadow
    implicitWidth: card.width + 80
    implicitHeight: card.height + 80
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    visible: shown || card.opacity > 0.01
    mask: Region {
        item: root.shown ? card : null
    }
    WlrLayershell.namespace: "mochi-osd"
    WlrLayershell.layer: WlrLayer.Overlay

    Shadow {
        target: card
        visible: Config.appearance.shadows && card.opacity > 0.01
        radius: card.radius
        blur: 30
        offsetY: 6
        strength: 0.4
        scale: card.scale
    }

    Rectangle {
        id: card

        anchors.centerIn: parent
        width: 440
        height: body.implicitHeight + Style.gapXl * 2
        radius: Style.radiusXl
        color: Colors.surfaceContainerHigh
        border.width: Colors.lineWidth
        border.color: Colors.line
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.85

        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }
        Behavior on scale {
            Anim {
                kind: root.shown ? "spatial" : "exit"
            }
        }

        Column {
            id: body

            x: Style.gapXl
            y: Style.gapXl
            width: parent.width - Style.gapXl * 2
            spacing: Style.gapLg

            Row {
                spacing: Style.gapLg

                // the seconds left
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 56
                    height: 56
                    radius: 28
                    color: Colors.primaryContainer

                    MText {
                        anchors.centerIn: parent
                        optical: true
                        text: Displays.countdown
                        color: Colors.primaryContainerContent
                        font.pixelSize: Style.textXl
                        font.weight: Font.Bold
                        font.features: ({
                                "tnum": 1
                            })
                    }
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    MText {
                        text: "Keep these display settings?"
                        font.pixelSize: Style.textXl
                        font.weight: Font.DemiBold
                    }
                    MText {
                        text: `Going back to the previous ones in ${Displays.countdown} s`
                        color: Colors.surfaceVariantContent
                        font.features: ({
                                "tnum": 1
                            })
                    }
                }
            }

            Row {
                anchors.right: parent.right
                spacing: Style.gapSm

                MButton {
                    text: "Revert"
                    icon: "undo"
                    variant: "outlined"
                    onClicked: Displays.revert()
                }
                MButton {
                    text: "Keep changes"
                    icon: "check"
                    variant: "filled"
                    onClicked: Displays.keep()
                }
            }
        }
    }
}
