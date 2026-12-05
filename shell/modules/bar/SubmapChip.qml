import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// The Hyprland key mode (submap) you're in, e.g. "resize" (hidden with the normal keys). Click
// goes back to the normal keys.
Chip {
    id: root

    tip: `Key mode: ${Hypr.submap} - click to leave it`

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: Hypr.submap !== ""
    onClicked: Hypr.resetSubmap()

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: "keyboard_command_key"
            size: root.bar.iconFor(root.widgetId)
            color: Colors.primary
        }

        MText {
            visible: !root.vertical
            width: Math.min(implicitWidth, 160)
            text: Hypr.submap
            color: Colors.primary
            elide: Text.ElideRight
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
        }
    }
}
