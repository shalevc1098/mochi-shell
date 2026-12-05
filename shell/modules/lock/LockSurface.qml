pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components

// What the lock screen looks like (shared by the real session lock and the preview).
Item {
    id: root

    property bool entered: false
    property string screenName: "" // for its own wallpaper, when the screens show different ones
    // the power menu above the power button: Sleep / Restart / Shut down. Each used to be its own
    // button that acted on one click, and a slip shut the computer down.
    property bool powerOpen: false

    Component.onCompleted: {
        entered = true;
        input.forceActiveFocus();
    }

    Rectangle {
        anchors.fill: parent
        color: Colors.surfaceDim
    }

    // blurred wallpaper that settles in with a slow zoom
    Image {
        id: wall

        anchors.fill: parent
        source: Wall.forScreen(root.screenName) ? `file://${Wall.forScreen(root.screenName)}` : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blurMax: 64
        blur: root.entered && !Lock.leaving ? 1 : 0.2
        brightness: -0.12
        saturation: 0.1
        scale: Lock.leaving ? 1.15 : root.entered ? 1 : 1.08

        Behavior on blur {
            Anim {
                kind: "slow"
            }
        }
        Behavior on scale {
            Anim {
                kind: Lock.leaving ? "exit" : "slow"
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Colors.scrim
        opacity: Lock.leaving ? 0 : 0.3

        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: Lock.leaving ? 0 : root.entered ? 1 : 0
        scale: Lock.leaving ? 0.92 : 1

        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }
        Behavior on scale {
            Anim {
                kind: "exit"
            }
        }

        // clock
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.16
            spacing: 0

            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.format(Config.clock.use24h ? "HH:mm" : "h:mm")
                font.pixelSize: Math.round(Style.text3xl * 2.6)
                font.weight: Font.Bold
                color: Colors.primaryFixed
                font.features: ({
                        "tnum": 1
                    })
            }
            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Time.format("dddd, d MMMM")
                font.pixelSize: Style.textXl
                font.weight: Font.Medium
                color: Colors.surfaceContent
            }
            Row {
                visible: Weather.ready && Config.weather.enabled
                anchors.horizontalCenter: parent.horizontalCenter
                topPadding: Style.gapSm
                spacing: Style.gapSm

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Weather.icon
                    size: 22
                    fill: 1
                    color: Colors.primary
                }
                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: `${Math.round(Weather.temp)}${Weather.unit} - ${Weather.description}`
                    color: Colors.surfaceVariantContent
                }
            }
        }

        // user + password
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.58
            spacing: Style.gapMd

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 88
            }

            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Quickshell.env("USER")
                font.pixelSize: Style.textLg
                font.weight: Font.DemiBold
            }

            Rectangle {
                id: field

                anchors.horizontalCenter: parent.horizontalCenter
                width: Config.session.lockFieldWidth
                height: Config.session.lockFieldHeight
                radius: height / 2
                color: Colors.alpha(Colors.card, 0.92)
                border.width: input.activeFocus ? 2 : 0
                border.color: Lock.error ? Colors.error : Colors.primary
                transform: Translate {
                    id: shake
                }

                SequentialAnimation {
                    id: shakeAnim

                    Anim {
                        target: shake
                        property: "x"
                        to: -18 * Motion.sway
                        duration: Motion.d(60)
                        kind: "standard"
                    }
                    Anim {
                        target: shake
                        property: "x"
                        to: 14 * Motion.sway
                        duration: Motion.d(80)
                        kind: "standard"
                    }
                    Anim {
                        target: shake
                        property: "x"
                        to: -8 * Motion.sway
                        duration: Motion.d(80)
                        kind: "standard"
                    }
                    Anim {
                        target: shake
                        property: "x"
                        to: 0
                        kind: "fast"
                    }
                }

                Connections {
                    target: Lock

                    function onFailed(): void {
                        input.text = "";
                        shakeAnim.restart();
                    }
                }

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: Style.gapXl
                    anchors.rightMargin: 56
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: "transparent"
                    selectionColor: "transparent"
                    cursorVisible: false
                    cursorDelegate: Item {}
                    focus: true
                    enabled: !Lock.busy
                    onAccepted: Lock.submit(text)
                    Keys.onEscapePressed: {
                        if (root.powerOpen)
                            root.powerOpen = false;
                        else if (Lock.preview)
                            Lock.finish();
                        else
                            text = "";
                    }
                }

                // one dot per character, each popping in with a bounce
                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.gapXl
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 7
                    clip: true
                    width: parent.width - Style.gapXl - 64

                    Repeater {
                        model: input.text.length

                        Rectangle {
                            width: 11
                            height: 11
                            radius: 5.5
                            color: Lock.busy ? Colors.outline : Colors.surfaceContent
                            scale: 0

                            Component.onCompleted: scale = 1

                            Behavior on scale {
                                Anim {
                                    kind: "fast"
                                }
                            }
                        }
                    }
                }

                MText {
                    visible: input.text.length === 0
                    anchors.left: parent.left
                    anchors.leftMargin: Style.gapXl
                    anchors.verticalCenter: parent.verticalCenter
                    text: Lock.busy ? "Checking..." : "Password"
                    color: Colors.surfaceVariantContent
                }

                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    size: 40
                    icon: Lock.busy ? "hourglass_top" : "arrow_forward"
                    variant: "filled"
                    onClicked: Lock.submit(input.text)
                }
            }

            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 20
                text: Lock.message
                color: Lock.error ? Colors.error : Colors.surfaceVariantContent
                font.pixelSize: Style.textSm
            }
        }

        // bottom: media, keyboard layout, power
        MediaCard {
            visible: Players.active !== null
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Style.gapXl
            width: Config.session.lockMediaWidth
            artSize: 72
            color: Colors.alpha(Colors.panel, 0.85)
        }

        // a click anywhere else closes the power menu (and does nothing else)
        MouseArea {
            anchors.fill: parent
            visible: root.powerOpen
            onClicked: {
                root.powerOpen = false;
                input.forceActiveFocus();
            }
        }

        Row {
            id: powerRow

            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Style.gapXl
            spacing: Style.gapSm

            MButton {
                visible: Kb.layouts.length > 1
                anchors.verticalCenter: parent.verticalCenter
                text: Kb.code
                icon: "keyboard"
                variant: "tonal"
                onClicked: Kb.next()
            }
            IconButton {
                icon: "power_settings_new"
                variant: "tonal"
                size: 44
                onClicked: {
                    root.powerOpen = !root.powerOpen;
                    input.forceActiveFocus(); // typing keeps going to the password
                }
            }
        }

        Rectangle {
            id: powerMenu

            readonly property var actions: [
                {
                    icon: "bedtime",
                    label: "Sleep",
                    command: Config.session.suspend
                },
                {
                    icon: "restart_alt",
                    label: "Restart",
                    command: Config.session.reboot
                },
                {
                    icon: "power_settings_new",
                    label: "Shut down",
                    command: Config.session.poweroff
                }
            ]

            anchors.right: powerRow.right
            anchors.bottom: powerRow.top
            anchors.bottomMargin: Style.gapSm
            width: 200
            height: menuColumn.implicitHeight + Style.gapSm * 2
            radius: Style.radiusLg
            color: Colors.alpha(Colors.panel, 0.92)
            border.width: Colors.lineWidth
            border.color: Colors.line
            transformOrigin: Item.BottomRight
            opacity: root.powerOpen ? 1 : 0
            scale: root.powerOpen ? 1 : 0.9
            visible: opacity > 0.01

            Behavior on opacity {
                Anim {
                    kind: "effectFast"
                }
            }
            Behavior on scale {
                Anim {
                    kind: "fast"
                }
            }

            Column {
                id: menuColumn

                x: Style.gapSm
                y: Style.gapSm
                width: parent.width - Style.gapSm * 2

                Repeater {
                    model: powerMenu.actions

                    Rectangle {
                        id: action

                        required property var modelData

                        width: menuColumn.width
                        height: 40
                        radius: Style.radiusSm
                        color: "transparent"

                        StateLayer {
                            enabled: root.powerOpen
                            onClicked: {
                                root.powerOpen = false;
                                Session.run(action.modelData.command);
                            }
                        }

                        IconLabel {
                            x: Style.gapMd
                            anchors.verticalCenter: parent.verticalCenter
                            icon: action.modelData.icon
                            iconSize: 20
                            slot: 22
                            iconColor: Colors.surfaceVariantContent
                            text: action.modelData.label
                        }
                    }
                }
            }
        }
    }
}
