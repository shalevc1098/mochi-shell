pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Settings > Colors > Other apps: which apps get the shell's colors, and for each one the line
// to add to its own config (mochi only writes its own files; see services/AppColors.qml).
Column {
    id: root

    function toggle(id: string): void {
        const on = Config.theme.apps ?? [];
        Config.theme.apps = on.includes(id) ? on.filter(a => a !== id) : [...on, id];
    }

    width: parent?.width ?? 400
    spacing: Style.gapSm

    Flow {
        width: parent.width
        spacing: Style.gapXs

        Repeater {
            model: AppColors.targets

            MButton {
                required property var modelData
                readonly property bool on: (Config.theme.apps ?? []).includes(modelData.id)

                text: modelData.name
                icon: on ? "check" : ""
                variant: on ? "filled" : "outlined"
                buttonHeight: 32
                onClicked: root.toggle(modelData.id)
            }
        }
    }

    Repeater {
        model: AppColors.targets.filter(t => (Config.theme.apps ?? []).includes(t.id))

        Rectangle {
            id: card

            required property var modelData

            width: root.width
            height: body.height + Style.gapMd * 2
            radius: Style.radiusLg
            color: "transparent"
            border.width: 1
            border.color: Colors.outlineVariant

            Column {
                id: body

                x: Style.gapMd
                y: Style.gapMd
                width: parent.width - Style.gapMd * 2 - copy.width - Style.gapSm
                spacing: 4

                MText {
                    width: parent.width
                    text: `${card.modelData.name}: add to ${card.modelData.config}`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                    wrapMode: Text.Wrap
                }

                MText {
                    width: parent.width
                    // the whole path: GTK's file:// and some apps don't expand ~
                    text: card.modelData.line
                    font.family: Style.mono
                    font.pixelSize: Style.textSm
                    wrapMode: Text.WrapAnywhere
                }
            }

            IconButton {
                id: copy

                property bool done: false

                anchors.right: parent.right
                anchors.rightMargin: Style.gapSm
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: done ? "check" : "content_copy"
                onClicked: {
                    Quickshell.clipboardText = card.modelData.line;
                    done = true;
                    doneTimer.restart();
                }

                Timer {
                    id: doneTimer

                    interval: 1500
                    onTriggered: copy.done = false
                }
            }
        }
    }
}
