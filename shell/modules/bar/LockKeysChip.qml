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

    padding: Style.gapSm + 1
    implicitWidth: showCaps || showNum ? inner.width + padding * 2 : 0

    Component.onCompleted: LockKeys.watchers++
    Component.onDestruction: LockKeys.watchers = Math.max(0, LockKeys.watchers - 1)

    Row {
        id: inner

        height: root.height
        spacing: Style.gapSm

        Repeater {
            model: [["caps", "keyboard_capslock", "Caps"], ["num", "dialpad", "Num"]]

            Row {
                id: key

                required property var modelData
                readonly property bool on: LockKeys[modelData[0]]

                visible: modelData[0] === "caps" ? root.showCaps : root.showNum
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: on ? 1 : 0.45

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: key.modelData[1]
                    size: root.bar.iconSize - 1
                    color: key.on ? Colors.primary : Colors.surfaceVariantContent
                }

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: key.modelData[2]
                    font.pixelSize: root.bar.textSmall
                    color: key.on ? Colors.primary : Colors.surfaceVariantContent
                }
            }
        }
    }
}
