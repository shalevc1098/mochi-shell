import QtQuick
import qs.services
import qs.theme
import qs.components

// VPN state (hidden when no VPN is set up). Click opens the VPN page, right click connects or
// disconnects.
Chip {
    id: root

    tip: Vpn.connected ? `VPN - ${Vpn.label}` : "VPN off"

    padding: Style.gapSm + 2
    implicitWidth: Vpn.available ? inner.width + padding * 2 : 0
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "vpn"
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Vpn.toggle();
        else
            bar.openControl("vpn", root);
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Vpn.connected ? "vpn_lock" : "vpn_key_off"
            size: root.bar.iconSize
            fill: Vpn.connected ? 1 : 0
            color: Vpn.connected ? Colors.primary : Colors.surfaceVariantContent
        }

        MText {
            anchors.verticalCenter: parent.verticalCenter
            visible: Vpn.connected
            width: Math.min(implicitWidth, 140)
            text: Vpn.label
            elide: Text.ElideRight
            font.pixelSize: root.bar.textSmall
        }
    }
}
