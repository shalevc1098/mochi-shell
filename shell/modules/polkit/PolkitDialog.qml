import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Password prompt for an app that needs admin rights (mochi as the polkit agent). Enter
// approves, Escape or clicking outside cancels; a wrong password shakes the field.
Popout {
    id: root

    readonly property var flow: Polkit.flow
    readonly property string error: Polkit.failed ? "Wrong password, try again" : flow?.supplementaryIsError ? flow.supplementaryMessage : ""
    readonly property string info: !error && flow && !flow.supplementaryIsError ? flow.supplementaryMessage : ""

    function approve(): void {
        if (input.text === "" && Polkit.flow?.isResponseRequired)
            return;
        Polkit.submit(input.text);
    }

    name: "polkit"
    align: "middle"
    scrim: true
    contentWidth: Config.polkit.width
    contentHeight: body.implicitHeight + Style.gapXl * 2

    onOpened: {
        input.text = "";
        input.forceActiveFocus();
    }
    // closed any other way than approving (Escape, a click outside, another panel): cancel
    onClosed: Polkit.cancel()

    Connections {
        target: Polkit

        function onFailedChanged(): void {
            if (Polkit.failed) {
                input.text = "";
                shakeAnim.restart();
            }
        }
    }

    Connections {
        target: root.flow

        function onIsResponseRequiredChanged(): void {
            if (root.flow?.isResponseRequired)
                input.forceActiveFocus();
        }
    }

    Column {
        id: body

        x: Style.gapXl
        y: Style.gapXl
        width: parent.width - Style.gapXl * 2
        spacing: Style.gapLg

        Row {
            width: parent.width
            spacing: Style.gapMd

            Rectangle {
                width: 48
                height: 48
                radius: 24
                color: Colors.primaryContainer

                Icon {
                    anchors.centerIn: parent
                    icon: "admin_panel_settings"
                    size: 26
                    fill: 1
                    color: Colors.primaryContainerContent
                }
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 48 - parent.spacing
                spacing: 2

                MText {
                    text: "Authentication required"
                    font.pixelSize: Style.textXl
                    font.weight: Font.DemiBold
                }
                MText {
                    width: parent.width
                    visible: text !== ""
                    text: Polkit.actionId
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
            }
        }

        MText {
            width: parent.width
            text: Polkit.message
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            color: Colors.surfaceContent
        }

        Rectangle {
            id: field

            width: parent.width
            height: 52
            radius: 26
            color: Colors.field
            border.width: input.activeFocus ? 2 : 0
            border.color: root.error ? Colors.error : Colors.primary
            transform: Translate {
                id: shake
            }

            SequentialAnimation {
                id: shakeAnim

                Anim {
                    target: shake
                    property: "x"
                    to: -16
                    duration: 60
                    kind: "standard"
                }
                Anim {
                    target: shake
                    property: "x"
                    to: 12
                    duration: 80
                    kind: "standard"
                }
                Anim {
                    target: shake
                    property: "x"
                    to: -6
                    duration: 80
                    kind: "standard"
                }
                Anim {
                    target: shake
                    property: "x"
                    to: 0
                    kind: "fast"
                }
            }

            Icon {
                id: lockIcon

                anchors.left: parent.left
                anchors.leftMargin: Style.gapLg
                anchors.verticalCenter: parent.verticalCenter
                icon: "key"
                size: 20
                color: Colors.surfaceVariantContent
            }

            TextInput {
                id: input

                anchors.left: lockIcon.right
                anchors.leftMargin: Style.gapSm
                anchors.right: reveal.left
                anchors.rightMargin: Style.gapXs
                anchors.verticalCenter: parent.verticalCenter
                echoMode: root.flow?.responseVisible || reveal.revealed ? TextInput.Normal : TextInput.Password
                passwordCharacter: "●"
                color: Colors.surfaceContent
                selectionColor: Colors.primary
                selectedTextColor: Colors.primaryContent
                font.family: Style.font
                font.pixelSize: Style.textLg
                clip: true
                enabled: !Polkit.checking
                focus: true
                onAccepted: root.approve()
                Keys.onEscapePressed: Ui.close()

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: (root.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                    color: Colors.surfaceVariantContent
                }
            }

            IconButton {
                id: reveal

                property bool revealed: false

                anchors.right: parent.right
                anchors.rightMargin: Style.gapSm
                anchors.verticalCenter: parent.verticalCenter
                visible: !(root.flow?.responseVisible ?? false)
                size: 36
                icon: revealed ? "visibility_off" : "visibility"
                onClicked: revealed = !revealed
            }
        }

        MText {
            width: parent.width
            visible: text !== ""
            text: root.error || root.info
            wrapMode: Text.Wrap
            elide: Text.ElideNone
            color: root.error ? Colors.error : Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }

        Row {
            anchors.right: parent.right
            spacing: Style.gapSm

            MButton {
                text: "Cancel"
                variant: "text"
                onClicked: Ui.close()
            }
            MButton {
                text: Polkit.checking ? "Checking" : "Authenticate"
                icon: Polkit.checking ? "hourglass_top" : "lock_open"
                variant: "filled"
                onClicked: root.approve()
            }
        }
    }
}
