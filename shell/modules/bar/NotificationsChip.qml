import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Notification bell, with a dot while something's unread (Material 3's small badge; the count
// is in the tooltip). Click opens the notification panel, right click toggles do not disturb.
Chip {
    id: root

    tip: Notifs.unread > 0 ? `Notifications - ${Notifs.unread} new` : "Notifications"

    padding: bar.padFor(widgetId, Config.bar.modulePadding, -1)
    active: Ui.isOpen("notifications", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Notifs.toggleDnd();
        else
            bar.toggle("notifications", root);
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            id: bell

            icon: Notifs.dnd ? "notifications_off" : "notifications"
            size: root.bar.iconFor(root.widgetId)
            color: root.bar.tint(Colors.surfaceVariantContent)

            // on the top corner of the glyph's square (hidden in do not disturb, like the bell's
            // slash says nothing will show)
            Rectangle {
                readonly property bool shown: Notifs.unread > 0 && !Notifs.dnd

                width: Math.round(bell.size * 0.3)
                height: width
                radius: width / 2
                x: bell.width - width
                y: Math.round((bell.height - bell.size) / 2)
                color: Colors.error
                scale: shown ? 1 : 0
                visible: scale > 0

                Behavior on scale {
                    Anim {}
                }
            }
        }
    }
}
