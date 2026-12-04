import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Notification bell with the unread count. Click opens the notification panel, right click
// toggles do not disturb.
Chip {
    id: root

    tip: Notifs.unread > 0 ? `Notifications - ${Notifs.unread} new` : "Notifications"

    padding: Style.gapSm + 1
    active: Ui.isOpen("notifications", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Notifs.toggleDnd();
        else
            bar.toggle("notifications", root);
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Config.notifications.dnd ? "notifications_off" : Notifs.unread > 0 ? "notifications_unread" : "notifications"
            size: root.bar.iconSize
            fill: Notifs.unread > 0 ? 1 : 0
            color: Notifs.unread > 0 && !Config.notifications.dnd ? Colors.primary : Colors.surfaceVariantContent
        }

        Rectangle {
            visible: Notifs.unread > 0
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(height, count.implicitWidth + 8)
            height: 17
            radius: height / 2
            color: Colors.primary

            MText {
                id: count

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
