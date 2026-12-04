import QtQuick
import qs.services
import qs.theme
import qs.components

// Keep-awake toggle: stops the screen from idling / locking while on.
Chip {
    id: root

    tip: Ui.keepAwake ? "Keeping the screen awake" : "Keep awake"

    padding: Style.gapSm
    active: Ui.keepAwake
    onClicked: Ui.keepAwake = !Ui.keepAwake

    Item {
        width: 20
        height: root.height

        Icon {
            anchors.centerIn: parent
            icon: "coffee"
            size: root.bar.iconSize
            fill: Ui.keepAwake ? 1 : 0
            color: Ui.keepAwake ? Colors.softContent : Colors.surfaceVariantContent
        }
    }
}
