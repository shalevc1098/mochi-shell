import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// VPN state (hidden when no VPN is set up). Click opens the VPN page, right click connects or
// disconnects.
Chip {
    id: root

    tip: Vpn.connected ? `VPN - ${Vpn.label}` : "VPN off"

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: Vpn.available
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "vpn"
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Vpn.toggle();
        else
            bar.openControl("vpn", root);
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: Vpn.connected ? "vpn_lock" : "vpn_key_off"
            size: root.bar.iconFor(root.widgetId)
            fill: Vpn.connected ? 1 : 0
            color: Vpn.connected ? Colors.primary : root.bar.tint(Colors.surfaceVariantContent)
        }

        MText {
            visible: Vpn.connected && !root.vertical
            width: Math.min(implicitWidth, 140)
            text: Vpn.label
            elide: Text.ElideRight
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
        }
    }
}
