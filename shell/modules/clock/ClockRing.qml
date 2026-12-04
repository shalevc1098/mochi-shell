import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// A timer or alarm going off: a pill at the top of the focused monitor with a wiggling icon,
// "+1:00" (timer) or "Snooze" (alarm), and Stop. The sound plays from the Timers service.
PanelWindow {
    id: root

    readonly property var ring: Timers.ringing
    property var shownRing: null // stays while the pill animates away
    readonly property bool shown: ring !== null

    onRingChanged: if (ring)
        shownRing = ring

    screen: Quickshell.screens.find(s => s.name === Ui.focusedScreen()) ?? Quickshell.screens[0]
    anchors.top: true
    // below the bars (they reserve their space), whoever's they are. The window leaves room
    // around the pill for its whole shadow (a tighter one cut it off in a hard line), so its top
    // margin is that much smaller: the pill stays Style.gapLg + 20 below the bars.
    margins.top: Math.max(0, Style.gapLg + 20 - 32)
    implicitWidth: pill.width + 64
    implicitHeight: pill.height + 64
    exclusionMode: ExclusionMode.Normal
    color: "transparent"
    visible: shown || pill.opacity > 0.01
    mask: Region {
        item: root.shown ? pill : null
    }
    WlrLayershell.namespace: "mochi-osd"
    WlrLayershell.layer: WlrLayer.Overlay

    Shadow {
        target: pill
        visible: Config.appearance.shadows && pill.opacity > 0.01
        radius: pill.radius
        blur: 24
        offsetY: 4
        strength: 0.35
        scale: pill.scale
    }

    Rectangle {
        id: pill

        readonly property bool timer: root.shownRing?.kind === "timer"

        anchors.centerIn: parent
        width: Math.max(380, row.implicitWidth + Style.gapMd * 2)
        height: 80
        radius: height / 2
        color: Colors.primaryContainer
        opacity: root.shown ? 1 : 0
        scale: root.shown ? 1 : 0.7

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

        Row {
            id: row

            anchors.verticalCenter: parent.verticalCenter
            x: Style.gapMd
            spacing: Style.gapMd

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 56
                height: 56
                radius: 28
                color: Colors.primary

                Icon {
                    id: bell

                    anchors.centerIn: parent
                    icon: pill.timer ? "hourglass_bottom" : "alarm"
                    size: 30
                    fill: 1
                    color: Colors.primaryContent

                    // the ringing wiggle
                    // (swings with the bounciness setting; off with animations, where its steps
                    // would take no time and loop forever)
                    SequentialAnimation on rotation {
                        running: root.shown && Motion.enabled
                        loops: Animation.Infinite

                        NumberAnimation {
                            to: 14 * Motion.sway
                            duration: Motion.d(70)
                        }
                        NumberAnimation {
                            to: -14 * Motion.sway
                            duration: Motion.d(140)
                        }
                        NumberAnimation {
                            to: 10 * Motion.sway
                            duration: Motion.d(120)
                        }
                        NumberAnimation {
                            to: 0
                            duration: Motion.d(90)
                        }
                        PauseAnimation {
                            duration: Motion.d(600)
                        }
                    }
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(220, Math.max(title.implicitWidth, sub.implicitWidth))

                MText {
                    id: title

                    width: parent.width
                    text: root.shownRing?.title ?? ""
                    color: Colors.primaryContainerContent
                    font.pixelSize: Style.textXl
                    font.weight: Font.DemiBold
                }
                MText {
                    id: sub

                    width: parent.width
                    text: root.shownRing?.label ?? ""
                    color: Colors.primaryContainerContent
                    opacity: 0.8
                    font.pixelSize: Style.textSm
                }
            }

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                text: pill.timer ? "+1:00" : "Snooze"
                icon: pill.timer ? "add" : "snooze"
                variant: "outlined"
                onClicked: Timers.again()
            }
            MButton {
                anchors.verticalCenter: parent.verticalCenter
                text: "Stop"
                icon: "stop"
                variant: "filled"
                onClicked: Timers.stopRinging()
            }
        }
    }
}
