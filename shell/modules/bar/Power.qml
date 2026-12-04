import QtQuick
import qs.services
import qs.theme
import qs.components

Chip {
    id: root

    tip: "Power"

    padding: Style.gapSm
    active: Ui.isOpen("session", bar.screen?.name)
    onClicked: bar.toggle("session", root)

    Item {
        width: 22
        height: root.height

        Icon {
            anchors.centerIn: parent
            icon: "power_settings_new"
            size: root.bar.iconSize + 1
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
