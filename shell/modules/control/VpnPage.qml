pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// VPN connections: tap one to connect or disconnect it.
PageFrame {
    id: root

    title: "VPN"

    MText {
        visible: !Vpn.available
        width: parent.width
        height: 44
        horizontalAlignment: Text.AlignHCenter
        text: "No VPN connections in NetworkManager"
        color: Colors.surfaceVariantContent
    }

    Repeater {
        model: Vpn.connections

        ListRow {
            required property var modelData

            width: parent.width
            icon: modelData.active ? "vpn_lock" : "vpn_key"
            title: modelData.name
            subtitle: {
                const kind = modelData.type === "wireguard" ? "WireGuard" : modelData.type === "tailscale" ? "Tailscale" : "VPN";
                if (Vpn.busy === modelData.id)
                    return modelData.active ? `${kind} - Disconnecting...` : `${kind} - Connecting...`;
                return `${kind} - ${modelData.active ? "Connected" : "Off"}`;
            }
            selected: modelData.active
            busy: Vpn.busy === modelData.id
            onClicked: Vpn.setActive(modelData, !modelData.active)
        }
    }
}
