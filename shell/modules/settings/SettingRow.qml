import QtQuick
import qs.config
import qs.theme
import qs.components

// label + description on the left, a control on the right (or below when `wide`).
// `keys` are the config paths the row edits; when any differs from its default, a small reset
// button appears next to the label.
Item {
    id: root

    property string label
    property string description
    property bool wide: false
    property var keys: []
    readonly property bool isSettingRow: true
    readonly property bool changed: keys.length > 0 && Config.anyChanged(keys)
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

        anchors.right: parent.right
        y: root.wide ? labels.y + labels.height + Style.gapSm : (root.height - height) / 2
        width: root.wide ? parent.width : childrenRect.width
        height: childrenRect.height
    }
}
