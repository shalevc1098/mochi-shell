pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// The login screen on one monitor (greeter.qml): the lock screen's look, plus who's logging in
// and which desktop session to start. `main` is the monitor with the password field; the others
// show the wallpaper and the clock.
Item {
    id: root

    property bool main: true
    property bool entered: false
    property string menu: "" // "power" | "session" | "" (one open at a time)

    Component.onCompleted: {
        entered = true;
        input.forceActiveFocus();
    }

    function closeMenu(): void {
        menu = "";
        input.forceActiveFocus();
    }

    Rectangle {
        anchors.fill: parent
        color: Colors.surfaceDim
    }

    // the chosen user's wallpaper, blurred, swapped with a fade when you switch users
    Image {
        id: wall

        anchors.fill: parent
        source: Greeter.userDir ? `file://${Greeter.userDir}/wallpaper` : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wall
        visible: wall.status === Image.Ready
        blurEnabled: true
        blurMax: 64
        blur: root.entered && !Greeter.leaving ? 1 : 0.2
        brightness: -0.12
        saturation: 0.1
        scale: Greeter.leaving ? 1.15 : root.entered ? 1 : 1.08

        Behavior on blur {
            Anim {
                kind: "slow"
            }
        }
        Behavior on scale {
            Anim {
                kind: Greeter.leaving ? "exit" : "slow"
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Colors.scrim
        opacity: Greeter.leaving ? 0 : 0.3

        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }
    }

    Item {
        id: content

        anchors.fill: parent
        opacity: Greeter.leaving ? 0 : root.entered ? 1 : 0
        scale: Greeter.leaving ? 0.92 : 1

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

        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.16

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
        }

        // who + password
        Column {
            visible: root.main
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.55
            spacing: Style.gapMd

            // their picture, else their initial
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 88
                height: 88
                radius: 44
                color: Colors.primaryContainer
                clip: true

                MText {
                    anchors.centerIn: parent
                    visible: face.status !== Image.Ready
                    text: (Greeter.user?.display ?? "?").charAt(0).toUpperCase()
                    font.pixelSize: Style.text2xl
                    font.weight: Font.Bold
                    color: Colors.primaryContainerContent
                }

                Image {
                    id: face

                    anchors.fill: parent
                    source: Greeter.userDir ? `file://${Greeter.userDir}/avatar` : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    visible: false
                }

                MultiEffect {
                    anchors.fill: parent
                    source: face
                    visible: face.status === Image.Ready
                    maskEnabled: true
                    maskSource: faceMask
                }

                Item {
                    id: faceMask

                    anchors.fill: parent
                    layer.enabled: true
                    visible: false

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                    }
                }
            }

            // the name, with arrows to the others when there's more than one of you
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Style.gapSm

                IconButton {
                    visible: Greeter.users.length > 1
                    anchors.verticalCenter: parent.verticalCenter
                    size: 32
                    icon: "chevron_left"
                    onClicked: {
                        Greeter.pickUser((Greeter.userIndex + Greeter.users.length - 1) % Greeter.users.length);
                        input.forceActiveFocus();
                    }
                }
                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Greeter.user?.display ?? "No users found"
                    font.pixelSize: Style.textLg
                    font.weight: Font.DemiBold
                }
                IconButton {
                    visible: Greeter.users.length > 1
                    anchors.verticalCenter: parent.verticalCenter
                    size: 32
                    icon: "chevron_right"
                    onClicked: {
                        Greeter.pickUser((Greeter.userIndex + 1) % Greeter.users.length);
                        input.forceActiveFocus();
                    }
                }
            }

            Rectangle {
                id: field

                anchors.horizontalCenter: parent.horizontalCenter
                width: Config.session.lockFieldWidth
                height: Config.session.lockFieldHeight
                radius: height / 2
                color: Colors.alpha(Colors.card, 0.92)
                border.width: input.activeFocus ? 2 : 0
                border.color: Greeter.error ? Colors.error : Colors.primary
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
                    target: Greeter

                    function onFailed(): void {
                        input.text = "";
                        shakeAnim.restart();
                    }
                    function onAwaitingChanged(): void {
                        input.text = "";
                    }
                }

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: Style.gapXl
                    anchors.rightMargin: 56
                    verticalAlignment: TextInput.AlignVCenter
                    // a follow-up question PAM wants to see typed (a code) shows as text
                    echoMode: Greeter.awaiting && Greeter.echo ? TextInput.Normal : TextInput.Password
                    color: echoMode === TextInput.Normal ? Colors.surfaceContent : "transparent"
                    font.family: Style.font
                    font.pixelSize: Style.textMd
                    selectionColor: "transparent"
                    cursorVisible: false
                    cursorDelegate: Item {}
                    focus: root.main
                    enabled: !Greeter.busy && Greeter.user !== null
                    onAccepted: Greeter.submit(text)
                    Keys.onEscapePressed: {
                        if (root.menu !== "")
                            root.closeMenu();
                        else {
                            text = "";
                            Greeter.reset();
                        }
                    }
                }

                // one dot per character, each popping in with a bounce
                Row {
                    visible: input.echoMode === TextInput.Password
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
                            color: Greeter.busy ? Colors.outline : Colors.surfaceContent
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
                    text: Greeter.busy ? "Checking..." : Greeter.awaiting ? Greeter.prompt : "Password"
                    color: Colors.surfaceVariantContent
                }

                IconButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    size: 40
                    icon: Greeter.busy ? "hourglass_top" : "arrow_forward"
                    variant: "filled"
                    onClicked: Greeter.submit(input.text)
                }
            }

            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                height: 20
                text: Greeter.message
                color: Greeter.error ? Colors.error : Colors.surfaceVariantContent
                font.pixelSize: Style.textSm
            }
        }

        // a click anywhere else closes an open menu (and does nothing else)
        MouseArea {
            anchors.fill: parent
            visible: root.menu !== ""
            onClicked: root.closeMenu()
        }

        // bottom left: the desktop session to start
        MButton {
            id: sessionButton

            visible: root.main && Greeter.sessions.length > 0
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: Style.gapXl
            text: Greeter.session?.name ?? ""
            icon: "desktop_windows"
            variant: "tonal"
            onClicked: {
                root.menu = root.menu === "session" ? "" : "session";
                input.forceActiveFocus();
            }
        }

        // bottom right: keyboard layout, power
        Row {
            id: powerRow

            visible: root.main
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
                    root.menu = root.menu === "power" ? "" : "power";
                    input.forceActiveFocus();
                }
            }
        }

        Menu {
            open: root.menu === "session"
            anchors.left: sessionButton.left
            anchors.bottom: sessionButton.top
            transformOrigin: Item.BottomLeft
            entries: Greeter.sessions.map((s, i) => ({
                        icon: i === Greeter.sessionIndex ? "check" : "desktop_windows",
                        label: s.name,
                        act: () => Greeter.sessionIndex = i
                    }))
        }

        Menu {
            open: root.menu === "power"
            anchors.right: powerRow.right
            anchors.bottom: powerRow.top
            transformOrigin: Item.BottomRight
            entries: [
                {
                    icon: "bedtime",
                    label: "Sleep",
                    act: () => Session.run(Config.session.suspend)
                },
                {
                    icon: "restart_alt",
                    label: "Restart",
                    act: () => Session.run(Config.session.reboot)
                },
                {
                    icon: "power_settings_new",
                    label: "Shut down",
                    act: () => Session.run(Config.session.poweroff)
                }
            ]
        }
    }

    // a small menu above a button: each entry acts on one click (power used to be three separate
    // buttons on the lock screen, and a slip shut the computer down)
    component Menu: Rectangle {
        id: menu

        property bool open: false
        property var entries: []

        anchors.bottomMargin: Style.gapSm
        width: 220
        height: menuColumn.implicitHeight + Style.gapSm * 2
        radius: Style.radiusLg
        color: Colors.alpha(Colors.panel, 0.92)
        border.width: Colors.lineWidth
        border.color: Colors.line
        opacity: open ? 1 : 0
        scale: open ? 1 : 0.9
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
                model: menu.entries

                Rectangle {
                    id: entry

                    required property var modelData

                    width: menuColumn.width
                    height: 40
                    radius: Style.radiusSm
                    color: "transparent"

                    StateLayer {
                        enabled: menu.open
                        onClicked: {
                            root.closeMenu();
                            entry.modelData.act();
                        }
                    }

                    IconLabel {
                        x: Style.gapMd
                        anchors.verticalCenter: parent.verticalCenter
                        icon: entry.modelData.icon
                        iconSize: 20
                        slot: 22
                        iconColor: Colors.surfaceVariantContent
                        text: entry.modelData.label
                    }
                }
            }
        }
    }
}
