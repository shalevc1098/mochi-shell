pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components
import qs.modules.settings

// The welcome steps: open on their own the first time mochi runs (no config file yet), and from
// Settings > System > Start over. A few big choices (colors, the bar, motion), each applied as you
// pick it; everything else is in Settings.
Popout {
    id: root

    property int step: 0
    readonly property var steps: ["welcome", "colors", "bar", "motion", "done"]
    readonly property bool last: step === steps.length - 1

    name: "welcome"
    align: "middle"
    scrim: true
    contentWidth: Config.panels.welcomeWidth
    contentHeight: Config.panels.welcomeHeight

    // reset once it's gone, not while it shrinks away
    onHidden: step = 0

    // the first run: open once the bars are up, on the monitor you're on
    function maybeWelcome(): void {
        if (Config.ready && Config.firstRun && screenName === Ui.focusedScreen())
            firstOpen.start();
    }
    Component.onCompleted: maybeWelcome()

    Connections {
        target: Config

        function onReadyChanged(): void {
            root.maybeWelcome();
        }
    }

    Timer {
        id: firstOpen

        interval: 1500
        onTriggered: if (Ui.panel === "")
            Ui.open("welcome", root.screenName, null)
    }

    // one step: an icon, a title, a line of text, and its controls
    component Step: Column {
        id: page

        required property string key
        property string icon
        property string title
        property string text
        default property alias controls: holder.data

        visible: root.steps[root.step] === key
        width: parent.width
        spacing: Style.gapMd

        Icon {
            icon: page.icon
            size: 40
            fill: 1
            color: Colors.primary
        }
        MText {
            width: parent.width
            text: page.title
            font.pixelSize: Style.text2xl
            font.weight: Font.Bold
            wrapMode: Text.Wrap
        }
        MText {
            width: parent.width
            text: page.text
            color: Colors.surfaceVariantContent
            wrapMode: Text.Wrap
        }
        Column {
            id: holder

            width: parent.width
            topPadding: Style.gapMd
            spacing: Style.gapLg
        }
    }

    // an icon and a line of text
    component Tip: Row {
        property string icon
        property string text

        width: parent.width
        spacing: Style.gapMd

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: parent.icon
            size: 22
            color: Colors.primary
        }
        MText {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 22 - parent.spacing
            text: parent.text
            wrapMode: Text.Wrap
        }
    }

    // a label over a control
    component Pick: Column {
        property string label
        default property alias control: slot.data

        width: parent.width
        spacing: Style.gapSm

        MText {
            text: parent.label
            font.weight: Font.Medium
        }
        Item {
            id: slot

            width: parent.width
            height: childrenRect.height
        }
    }

    Item {
        id: sheet

        x: Style.gapXl
        y: Style.gapXl
        width: parent.width - Style.gapXl * 2
        height: parent.height - Style.gapXl * 2

        Flickable {
            id: stepScroll

            width: parent.width
            height: parent.height - footer.height - Style.gapMd
            contentHeight: stepList.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            WheelScroll {
                flickable: stepScroll
            }

            Column {
                id: stepList

                width: parent.width

                Step {
                    key: "welcome"
                    icon: "waving_hand"
                    title: "Welcome to mochi"
                    text: "A few choices to make it yours. Each one shows right away, and everything here (and much more) can be changed later in Settings."

                    Tip {
                        icon: "palette"
                        text: "Colors: from your wallpaper, or a ready-made theme"
                    }
                    Tip {
                        icon: "toolbar"
                        text: "The bar: which edge it sits on, and its style"
                    }
                    Tip {
                        icon: "animation"
                        text: "Motion: how bouncy and how quick things are"
                    }
                }

                Step {
                    key: "colors"
                    icon: "palette"
                    title: "Colors"
                    text: "Made from your wallpaper (they change with it), or a ready-made theme."

                    Pick {
                        label: "Dark theme"

                        MSwitch {
                            checked: Colors.dark
                            onToggled: Config.theme.mode = Colors.dark ? "light" : "dark"
                        }
                    }
                    Pick {
                        label: "Colors from"

                        Choice {
                            value: Config.theme.source === "preset" ? "preset" : "wallpaper"
                            options: [
                                {
                                    value: "wallpaper",
                                    label: "My wallpaper"
                                },
                                {
                                    value: "preset",
                                    label: "A theme"
                                }
                            ]
                            onPicked: v => Config.theme.source = v
                        }
                    }
                    Pick {
                        visible: Config.theme.source === "preset"
                        label: "Theme"

                        ThemePicker {}
                    }
                    Pick {
                        label: "Color style"

                        Choice {
                            value: Config.theme.palette
                            options: [
                                {
                                    value: "crisp",
                                    label: "Neutral"
                                },
                                {
                                    value: "tonal",
                                    label: "Tinted"
                                }
                            ]
                            onPicked: v => Config.theme.palette = v
                        }
                    }
                }

                Step {
                    key: "bar"
                    icon: "toolbar"
                    title: "The bar"
                    text: "Where it sits and how it looks. Its modules can be moved around in Settings > Bar > Layout."

                    Pick {
                        label: "Position"

                        Choice {
                            value: Config.bar.position
                            options: [
                                {
                                    value: "top",
                                    label: "Top"
                                },
                                {
                                    value: "bottom",
                                    label: "Bottom"
                                },
                                {
                                    value: "left",
                                    label: "Left"
                                },
                                {
                                    value: "right",
                                    label: "Right"
                                }
                            ]
                            onPicked: v => Config.bar.position = v
                        }
                    }
                    Pick {
                        label: "Style"

                        Choice {
                            value: Config.bar.style
                            options: [
                                {
                                    value: "islands",
                                    label: "Islands"
                                },
                                {
                                    value: "floating",
                                    label: "Floating"
                                },
                                {
                                    value: "solid",
                                    label: "Solid"
                                }
                            ]
                            onPicked: v => Config.bar.style = v
                        }
                    }
                }

                Step {
                    key: "motion"
                    icon: "animation"
                    title: "Motion"
                    text: "Panels grow out of what you click and settle with a little bounce. Pick how much."

                    Pick {
                        label: "Bounce"

                        Choice {
                            value: Config.animation.bounce
                            options: [
                                {
                                    value: 0.5,
                                    label: "Calm"
                                },
                                {
                                    value: 1.2,
                                    label: "Balanced"
                                },
                                {
                                    value: 2,
                                    label: "Playful"
                                }
                            ]
                            onPicked: v => Config.animation.bounce = v
                        }
                    }
                    Pick {
                        label: "Speed"

                        Choice {
                            value: Config.animation.speed
                            options: [
                                {
                                    value: 0.75,
                                    label: "Slower"
                                },
                                {
                                    value: 1,
                                    label: "Normal"
                                },
                                {
                                    value: 1.35,
                                    label: "Faster"
                                }
                            ]
                            onPicked: v => Config.animation.speed = v
                        }
                    }
                }

                Step {
                    key: "done"
                    icon: "celebration"
                    title: "All set"
                    text: "A few things worth knowing:"

                    Tip {
                        icon: "touch_app"
                        text: "Click things on the bar: most open a panel, and many do more with a right click or a scroll."
                    }
                    Tip {
                        icon: "search"
                        text: "Settings' search finds a setting by the words you'd use (\"transparency\", \"alt tab\")."
                    }
                    Tip {
                        icon: "keyboard"
                        text: "Bind keys to mochi ipc calls in your Hyprland config: the launcher, the overview, screenshots (see the README)."
                    }
                }
            }
        }

        Item {
            id: footer

            anchors.bottom: parent.bottom
            width: parent.width
            height: 44

            // where you are
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Repeater {
                    model: root.steps.length

                    Rectangle {
                        required property int index

                        anchors.verticalCenter: parent.verticalCenter
                        width: index === root.step ? 22 : 8
                        height: 8
                        radius: 4
                        color: index === root.step ? Colors.primary : Colors.outlineVariant

                        Spring on width {
                            kind: "fast"
                        }
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.gapSm

                MButton {
                    visible: root.step === 0
                    text: "Skip"
                    variant: "outlined"
                    onClicked: Ui.close()
                }
                MButton {
                    visible: root.step > 0
                    text: "Back"
                    variant: "outlined"
                    onClicked: root.step--
                }
                MButton {
                    visible: root.last
                    text: "Open Settings"
                    icon: "settings"
                    variant: "tonal"
                    onClicked: Ui.open("settings", root.screenName, null)
                }
                MButton {
                    text: root.step === 0 ? "Let's go" : root.last ? "Done" : "Next"
                    icon: root.last ? "check" : "arrow_forward"
                    variant: "filled"
                    onClicked: root.last ? Ui.close() : root.step++
                }
            }
        }
    }
}
