import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Network / bluetooth / volume at a glance. Clicking an icon opens the control center on that
// icon's page (Wi-Fi, Bluetooth, sound output); scroll changes the volume, right click mutes.
Chip {
    id: root

    tip: `${Net.label} - Bluetooth ${Bt.label} - Volume ${Audio.muted ? "muted" : Math.round(Audio.volume * 100) + "%"}`

    function openPage(page: string): void {
        if (Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === page) {
            Ui.close();
            return;
        }
        if (!Ui.isOpen("control", bar.screen?.name))
            bar.toggle("control", root);
        Ui.controlPage = page;
    }

    function pageAt(x: real): string {
        const p = inner.mapFromItem(root, x, 0).x;
        for (const [item, page] of [[netIcon, "wifi"], [vpnIcon, "vpn"], [btIcon, "bluetooth"], [volIcon, "output"], [badgeBox, "notifications"]])
            if (item.visible && p >= item.x - inner.spacing / 2 && p <= item.x + item.width + inner.spacing / 2)
                return page;
        return "";
    }

    active: Ui.isOpen("control", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Audio.toggleMute();
        else {
            const page = pageAt(mouse.x);
            if (page === "notifications")
                bar.toggle("notifications", root);
            else if (page)
                openPage(page);
            else
                bar.toggle("control", root);
        }
    }
    onStep: n => Audio.step(Math.max(-3, Math.min(3, n)))

    Row {
        id: inner

        height: root.height
        spacing: Style.gapSm

        Icon {
            visible: Audio.micMuted && Config.bar.status.microphone
            anchors.verticalCenter: parent.verticalCenter
            icon: "mic_off"
            size: root.bar.iconSize
            color: Colors.error
        }

        Icon {
            visible: Config.notifications.dnd && Config.bar.status.dnd
            anchors.verticalCenter: parent.verticalCenter
            icon: "do_not_disturb_on"
            size: root.bar.iconSize
            fill: 1
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            id: netIcon

            visible: Config.bar.status.network
            icon: Net.icon
            size: root.bar.iconSize
            fill: 1
        }

        Icon {
            id: vpnIcon

            visible: Vpn.connected && Config.bar.status.vpn
            anchors.verticalCenter: parent.verticalCenter
            icon: "vpn_lock"
            size: root.bar.iconSize
            fill: 1
        }

        Icon {
            id: btIcon

            visible: Bt.available && Bt.enabled && Config.bar.status.bluetooth
            anchors.verticalCenter: parent.verticalCenter
            icon: Bt.icon
            size: root.bar.iconSize
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            id: volIcon

            visible: Config.bar.status.volume
            icon: Audio.icon
            size: root.bar.iconSize
            fill: 1
        }

        Rectangle {
            id: badgeBox

            visible: Notifs.unread > 0 && Config.bar.status.badge
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(height, badge.implicitWidth + 8)
            height: 17
            radius: height / 2
            color: Colors.primary

            MText {
                id: badge

                anchors.centerIn: parent
                optical: true
                text: Notifs.unread > 99 ? "99+" : Notifs.unread
                color: Colors.primaryContent
                font.pixelSize: Math.round(Style.textXs * Config.bar.fontScale)
                font.weight: Font.Bold
            }
        }
    }
}
