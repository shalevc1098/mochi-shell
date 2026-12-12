pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.theme
import qs.components

// Picks an action (services/Actions.qml) for something like a hot corner: a row with the
// current choice; clicking it lists the choices (nothing, any action, or a command of yours).
Column {
    id: root

    property string label
    property string value: "none"
    // the setting it edits, so its section's reset covers it
    readonly property bool isSettingRow: true
    property var keys: []
    property bool open: false
    signal picked(string value)

    function choose(v: string): void {
        picked(v);
        open = false;
    }

    width: parent?.width ?? 400
    spacing: Style.gapXs

    Item {
        width: parent.width
        height: 40

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: Colors.surfaceVariantContent
        }

        MButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, root.width * 0.6)
            text: root.value === "none" || root.value === "" ? "Nothing" : Actions.describe(root.value)
            icon: root.open ? "expand_less" : "expand_more"
            variant: root.value === "none" || root.value === "" ? "outlined" : "tonal"
            buttonHeight: 32
            onClicked: root.open = !root.open
        }
    }

    // made only while open: the list of every action, made and kept for each picker, slowed
    // down opening the page
    Loader {
        active: root.open
        visible: active // (an emptied Loader keeps its last height)
        width: parent.width

        sourceComponent: Flow {
            spacing: Style.gapXs
            bottomPadding: Style.gapSm

            MButton {
                text: "Nothing"
                icon: "block"
                variant: root.value === "none" ? "filled" : "outlined"
                buttonHeight: 30
                onClicked: root.choose("none")
            }

            Repeater {
                model: Actions.list

                MButton {
                    required property var modelData

                    text: modelData.label
                    icon: modelData.icon
                    variant: root.value === modelData.id ? "filled" : "outlined"
                    buttonHeight: 30
                    onClicked: root.choose(modelData.id)
                }
            }

            // a command of your own; Enter keeps it
            TextSetting {
                width: parent.width
                value: root.value.startsWith("cmd:") ? root.value.slice(4) : ""
                placeholder: "Or run a command, e.g. kitty -e btop"
                onCommitted: v => {
                    if (v.trim())
                        root.choose(`cmd:${v.trim()}`);
                }
            }
        }
    }
}
