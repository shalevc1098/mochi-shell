import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

Chip {
    id: root

    tip: "Power"

    padding: bar.padFor(widgetId, Config.bar.iconPadding, 0)
    active: Ui.isOpen("session", bar.screen?.name)
    onClicked: bar.toggle("session", root)

    Item {
        width: root.vertical ? parent.width : 22
        height: root.vertical ? 22 : root.bar.chipHeight

        Icon {
            anchors.centerIn: parent
            icon: "power_settings_new"
            size: root.bar.iconFor(root.widgetId) + 1
            weight: 500
            color: root.hovered ? Colors.error : Colors.surfaceVariantContent
            rotation: root.hovered ? 90 : 0

            Behavior on rotation {
                Anim {
                    kind: "fast"
                }
            }
        }
    }
}
