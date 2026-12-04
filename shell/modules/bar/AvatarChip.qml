import QtQuick
import qs.services
import qs.theme
import qs.components

// Your picture in the bar; opens the control center.
Chip {
    id: root

    tip: ""

    padding: 3
    active: Ui.isOpen("control", bar.screen?.name)
    onClicked: bar.toggle("control", root)

    Item {
        width: root.height - 6
        height: root.height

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
