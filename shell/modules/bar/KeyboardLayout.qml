import QtQuick
import qs.services
import qs.theme
import qs.components

// Current keyboard layout. Click to pick one from a popup, right click to cycle.
// Hops when the layout changes.
Chip {
    id: root

    tip: Kb.keymap || "Keyboard layout"

    implicitWidth: Kb.code ? label.implicitWidth + padding * 2 : 0
    padding: Style.gapSm + 2
    active: Ui.isOpen("layouts", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Kb.next();
        else
            bar.toggle("layouts", root);
    }

    Item {
        width: label.implicitWidth
        height: root.height

        MText {
            id: label

            anchors.centerIn: parent
            optical: true
            text: Kb.code
            font.pixelSize: root.bar.textSmall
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
