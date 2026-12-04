import QtQuick
import qs.services
import qs.theme
import qs.components

// Bluetooth with the connected device's name. Click opens the Bluetooth page, right click
// turns Bluetooth on or off.
Chip {
    id: root

    tip: `Bluetooth - ${Bt.label}`

    padding: Style.gapSm + 2
    implicitWidth: Bt.available ? inner.width + padding * 2 : 0
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "bluetooth"
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Bt.toggle();
        else
            bar.openControl("bluetooth", root);
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Bt.icon
            size: root.bar.iconSize
            color: Bt.connected.length > 0 ? Colors.primary : Colors.surfaceVariantContent
            opacity: Bt.enabled ? 1 : 0.6
        }

        MText {
            anchors.verticalCenter: parent.verticalCenter
            visible: Bt.connected.length > 0
            width: Math.min(implicitWidth, 140)
            text: Bt.label
            elide: Text.ElideRight
            font.pixelSize: root.bar.textSmall
        }
    }
}
