import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Caps Lock / Num Lock indicator. By default a key only shows while it's on.
Chip {
    id: root

    readonly property bool hide: Config.bar.lockKeys.hideWhenOff
    readonly property bool showCaps: Config.bar.lockKeys.caps && (LockKeys.caps || !hide)
    readonly property bool showNum: Config.bar.lockKeys.num && (LockKeys.num || !hide)

    padding: bar.padFor(widgetId, Config.bar.modulePadding, -1)
    available: showCaps || showNum

    Component.onCompleted: LockKeys.watchers++
    Component.onDestruction: LockKeys.watchers = Math.max(0, LockKeys.watchers - 1)

    ChipLayout {
        id: inner

        chip: root
        spacing: Style.space(Config.bar.lockKeys.gap)

        Repeater {
            model: [["caps", "keyboard_capslock", "Caps"], ["num", "dialpad", "Num"]]

            Row {
                id: key

                required property var modelData
                readonly property bool on: LockKeys[modelData[0]]

                visible: modelData[0] === "caps" ? root.showCaps : root.showNum
                spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, -2)
                opacity: on ? 1 : 0.45

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: key.modelData[1]
                    size: root.bar.iconFor(root.widgetId) - 1
                    color: key.on ? Colors.primary : root.bar.tint(Colors.surfaceVariantContent)
                }

                // (just the icon down a side bar: no room for the word)
                MText {
                    visible: !root.vertical
                    anchors.verticalCenter: parent.verticalCenter
                    text: key.modelData[2]
                    font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
                    color: key.on ? Colors.primary : Colors.surfaceVariantContent
                }
            }
        }
    }
}
