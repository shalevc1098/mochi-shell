import QtQuick
import qs.config
import qs.theme
import qs.components

// label + description on the left, a control on the right (or below when `wide`).
// `keys` are the config paths the row edits; when any differs from its default, a small reset
// button appears next to the label. `note` says when something else decides it right now (an
// automation rule, a monitor's own bar settings...).
Item {
    id: root

    property string label
    property string description
    property string note
    property bool wide: false
    property var keys: []
    readonly property bool isSettingRow: true
    // set in the Nix config (home-manager): it always wins, so the row is locked
    readonly property bool fromNix: keys.length > 0 && Config.fromNix(keys)
    readonly property bool changed: keys.length > 0 && !fromNix && Config.anyChanged(keys)
    default property alias control: slot.data

    width: parent?.width ?? 400
    implicitHeight: wide ? labels.height + slot.childrenRect.height + Style.gapSm * 3 : Math.max(56, labels.height + Style.gapMd * 2)

    Column {
        id: labels

        y: root.wide ? Style.gapSm : (root.height - height) / 2
        width: (root.wide ? parent.width : parent.width - slot.width - Style.gapMd) - (root.changed ? 34 : 0)

        MText {
            width: parent.width
            text: root.label
            font.weight: Font.Medium
        }

        MText {
            width: parent.width
            visible: text !== ""
            text: root.description
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textXs
            wrapMode: Text.Wrap
        }

        IconLabel {
            visible: root.fromNix || root.note !== ""
            icon: root.fromNix ? "lock" : "info"
            iconSize: 14
            iconColor: Colors.tertiary
            text: root.fromNix ? "Set in your Nix config (programs.mochi-shell.settings)" : root.note
            color: Colors.tertiary
            font.pixelSize: Style.textXs
        }
    }

    IconButton {
        x: labels.width + 4
        y: labels.y + (Math.min(labels.height, 24) - height) / 2
        size: 28
        icon: "undo"
        visible: root.changed
        scale: visible ? 1 : 0.4
        onClicked: Config.resetMany(root.keys)
    }

    Item {
        id: slot

        enabled: !root.fromNix
        opacity: root.fromNix ? 0.45 : 1
        anchors.right: parent.right
        y: root.wide ? labels.y + labels.height + Style.gapSm : (root.height - height) / 2
        width: root.wide ? parent.width : childrenRect.width
        height: childrenRect.height
    }
}
