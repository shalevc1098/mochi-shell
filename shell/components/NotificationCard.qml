pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme

// One notification. Drag it sideways to throw it away (it springs back if you don't drag far
// enough); hovering pauses its timer; clicking runs the app's default action.
Item {
    id: root

    required property var notif
    property bool popup: false
    property bool expanded: false
    readonly property color contentColor: notif.critical ? Colors.errorContainerContent : Colors.surfaceContent
    readonly property color subColor: notif.critical ? Colors.errorContainerContent : Colors.surfaceVariantContent
    readonly property bool hasImage: notif.image !== ""
    // mochi's own notifications name a Material symbol ("symbol:alarm") instead of a theme icon
    readonly property string symbol: (notif.appIcon ?? "").startsWith("symbol:") ? notif.appIcon.slice(7) : ""

    implicitWidth: 380
    implicitHeight: card.height

    function release(): void {
        if (Math.abs(card.x) > width * 0.33) {
            fly.to = card.x > 0 ? width * 1.15 : -width * 1.15;
            fly.start();
        } else {
            back.distance = Math.abs(card.x);
            back.start();
        }
    }

    Anim {
        id: back

        target: card
        property: "x"
        to: 0
        kind: "fast"
    }

    Anim {
        id: fly

        target: card
        property: "x"
        kind: "exit"
        onFinished: root.notif.dismiss()
    }

    Rectangle {
        id: card

        width: root.width
        height: content.implicitHeight + Style.gapMd * 2
        radius: Style.radiusLg
        color: root.notif.critical ? Colors.errorContainer : root.popup ? Colors.alpha(Colors.panel, Config.appearance.panelOpacity) : Colors.card
        opacity: 1 - Math.min(1, Math.abs(x) / root.width) * 0.8
        border.width: root.popup ? 1 : 0
        border.color: Colors.alpha(Colors.outlineVariant, 0.6)

        HoverHandler {
            id: hover

            onHoveredChanged: root.notif.hovered = hovered
        }

        // time left before the popup goes away: drains toward the middle, holds while hovered
        Rectangle {
            id: countdown

            property real fraction: root.notif.progress

            function sync(): void {
                drain.stop();
                fraction = root.notif.progress;
                if (root.notif.counting) {
                    drain.from = root.notif.progress;
                    drain.duration = Math.max(1, root.notif.timeout * root.notif.progress);
                    drain.start();
                }
            }

            visible: root.popup && (root.notif.timeout > 0 || root.notif.critical)
            // rides the top edge, kept well inside the straight part of the
            // border so its ends never reach the rounded corners
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            z: 2
            width: parent.width * 0.72 * (root.notif.critical && root.notif.timeout <= 0 ? 1 : fraction)
            height: 3
            radius: 1.5
            color: root.notif.critical ? Colors.error : root.notif.urgency === 0 ? Colors.alpha(Colors.surfaceContent, 0.9) : Colors.primary

            Component.onCompleted: sync()

            NumberAnimation {
                id: drain

                target: countdown
                property: "fraction"
                to: 0
                easing.type: Easing.Linear
            }

            Connections {
                target: root.notif

                function onCountingChanged(): void {
                    countdown.sync();
                }
                function onProgressChanged(): void {
                    countdown.sync();
                }
            }
        }

        DragHandler {
            id: drag

            target: card
            yAxis.enabled: false
            onActiveChanged: {
                if (active) {
                    back.stop();
                } else {
                    root.release();
                }
            }
        }

        TapHandler {
            acceptedButtons: Qt.LeftButton
            onTapped: {
                if (root.notif.defaultAction)
                    root.notif.invoke(root.notif.defaultAction);
                else if (root.popup)
                    root.notif.hide();
                else
                    root.expanded = !root.expanded;
            }
        }

        TapHandler {
            acceptedButtons: Qt.MiddleButton
            onTapped: root.notif.dismiss()
        }

        Row {
            id: content

            x: Style.gapMd
            y: Style.gapMd
            width: parent.width - Style.gapMd * 2
            spacing: Style.gapMd

            // picture: the notification image if there is one, else the app icon
            Item {
                width: 40
                height: 40

                ClippingRectangle {
                    anchors.fill: parent
                    radius: Style.radiusSm
                    color: Colors.soft
                    visible: root.hasImage

                    Image {
                        anchors.fill: parent
                        source: root.notif.image
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        sourceSize: Qt.size(96, 96)
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    visible: !root.hasImage
                    radius: width / 2
                    color: root.notif.critical ? Colors.error : Colors.soft

                    AppIcon {
                        id: appIcon

                        anchors.centerIn: parent
                        implicitSize: 24
                        visible: !root.symbol && root.notif.appIcon !== "" && status === Image.Ready
                        name: root.symbol ? "" : root.notif.appIcon
                        fallback: "" // not found: the bell below, not a blank generic icon
                    }

                    Icon {
                        anchors.centerIn: parent
                        visible: !appIcon.visible
                        icon: root.notif.critical ? "priority_high" : root.symbol || "notifications"
                        size: 22
                        fill: 1
                        color: root.notif.critical ? Colors.errorContent : Colors.softContent
                    }
                }
            }

            Column {
                width: parent.width - 40 - Style.gapMd
                spacing: 2

                Item {
                    width: parent.width
                    height: 18

                    MText {
                        anchors.left: parent.left
                        anchors.right: close.left
                        anchors.rightMargin: Style.gapSm
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${root.notif.appName} - ${Time.ago(root.notif.time)}`
                        color: root.subColor
                        font.pixelSize: Style.textXs
                    }

                    IconButton {
                        id: close

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        size: 24
                        icon: "close"
                        contentColor: root.subColor
                        opacity: hover.hovered || !root.popup ? 1 : 0
                        onClicked: root.notif.dismiss()

                        Behavior on opacity {
                            Anim {
                                kind: "effectFast"
                            }
                        }
                    }
                }

                MText {
                    width: parent.width
                    text: root.notif.summary
                    color: root.contentColor
                    font.pixelSize: Style.textMd
                    font.weight: Font.DemiBold
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }

                MText {
                    width: parent.width
                    visible: text !== ""
                    text: root.notif.body
                    color: root.subColor
                    font.pixelSize: Style.textSm
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: root.expanded ? 14 : 3
                    linkColor: Colors.primary
                    onLinkActivated: link => Qt.openUrlExternally(link)
                }

                Flow {
                    width: parent.width
                    visible: root.notif.actions.length > 0 || (root.notif.canReply && !root.notif.replying)
                    spacing: Style.gapSm
                    topPadding: Style.gapSm

                    MButton {
                        visible: root.notif.canReply && !root.notif.replying
                        text: "Reply"
                        icon: "reply"
                        variant: "tonal"
                        buttonHeight: 32
                        onClicked: root.notif.replying = true
                    }

                    Repeater {
                        model: root.notif.actions

                        MButton {
                            required property var modelData

                            text: modelData.text
                            variant: "tonal"
                            buttonHeight: 32
                            onClicked: root.notif.invoke(modelData)
                        }
                    }
                }

                // reply box: Enter sends, Escape closes it
                Item {
                    width: parent.width
                    height: replyField.height + Style.gapSm
                    visible: root.notif.replying

                    Rectangle {
                        id: replyField

                        y: Style.gapSm
                        width: parent.width
                        height: 40
                        radius: 20
                        color: Colors.field
                        border.width: replyInput.activeFocus ? 2 : 0
                        border.color: Colors.primary

                        TextInput {
                            id: replyInput

                            anchors.left: parent.left
                            anchors.leftMargin: Style.gapMd
                            anchors.right: send.left
                            anchors.rightMargin: Style.gapXs
                            anchors.verticalCenter: parent.verticalCenter
                            color: Colors.surfaceContent
                            selectionColor: Colors.primary
                            selectedTextColor: Colors.primaryContent
                            font.family: Style.font
                            font.pixelSize: Style.textSm
                            clip: true
                            onAccepted: root.notif.reply(text)
                            Keys.onEscapePressed: root.notif.replying = false

                            MText {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: replyInput.text === ""
                                text: root.notif.replyPlaceholder
                                color: Colors.surfaceVariantContent
                                font.pixelSize: Style.textSm
                            }
                        }

                        IconButton {
                            id: send

                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            size: 32
                            icon: "send"
                            variant: "filled"
                            enabled: replyInput.text !== ""
                            onClicked: root.notif.reply(replyInput.text)
                        }
                    }

                    // focus the box as it opens (the popup window gets the keyboard at that moment)
                    onVisibleChanged: if (visible) {
                        replyInput.text = "";
                        focusLater.restart();
                    }

                    Timer {
                        id: focusLater

                        interval: 50
                        onTriggered: replyInput.forceActiveFocus()
                    }
                }
            }
        }

        Spring on height {
            kind: "fast"
        }
    }
}
