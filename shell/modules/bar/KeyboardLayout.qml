import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Current keyboard layout. Click to pick one from a popup, right click to cycle.
// Hops when the layout changes.
Chip {
    id: root

    tip: Kb.keymap || "Keyboard layout"

    available: !!Kb.code
    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    active: Ui.isOpen("layouts", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Kb.next();
        else
            bar.toggle("layouts", root);
    }

    Item {
        width: root.vertical ? parent.width : label.implicitWidth
        height: root.vertical ? label.implicitHeight : root.bar.chipHeight

        MText {
            id: label

            anchors.centerIn: parent
            optical: true
            text: Kb.code
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.weight: Font.DemiBold
            color: Colors.surfaceVariantContent

            onTextChanged: hop.restart()

            Anim {
                id: hop

                target: label
                property: "scale"
                from: 0.5
                to: 1
                kind: "fast"
            }
        }
    }
}
