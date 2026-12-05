import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Your picture in the bar; opens the control center.
Chip {
    id: root

    tip: ""

    padding: bar.padFor(widgetId, Config.bar.avatarPadding, 0)
    active: Ui.isOpen("control", bar.screen?.name)
    onClicked: bar.toggle("control", root)

    Item {
        width: root.vertical ? parent.width : root.bar.chipHeight - 6
        height: root.vertical ? root.bar.chipHeight - 6 : root.bar.chipHeight

        Avatar {
            anchors.centerIn: parent
            size: root.height - 6
            scale: root.hovered ? 1.08 : 1

            Behavior on scale {
                Anim {
                    kind: "fast"
                }
            }
        }
    }
}
