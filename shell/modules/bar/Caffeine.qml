import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Keep-awake toggle: stops the screen from idling / locking while on.
Chip {
    id: root

    tip: Ui.keepAwake ? "Keeping the screen awake" : "Keep awake"

    padding: bar.padFor(widgetId, Config.bar.iconPadding, 0)
    active: Ui.keepAwake
    onClicked: Ui.keepAwake = !Ui.keepAwake

    Item {
        width: root.vertical ? parent.width : 20
        height: root.vertical ? 20 : root.bar.chipHeight

        Icon {
            anchors.centerIn: parent
            icon: "coffee"
            size: root.bar.iconFor(root.widgetId)
            fill: Ui.keepAwake ? 1 : 0
            color: Ui.keepAwake ? Colors.softContent : root.bar.tint(Colors.surfaceVariantContent)
        }
    }
}
