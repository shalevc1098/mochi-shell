import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Bluetooth with the connected device's name. Click opens the Bluetooth page, right click
// turns Bluetooth on or off.
Chip {
    id: root

    tip: `Bluetooth - ${Bt.label}${Bt.batteries.map(d => `\n${d.name || d.deviceName}: ${Bt.batteryText(d)}`).join("")}`

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: Bt.available
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "bluetooth"
    onClicked: mouse => {
        if (mouse.button === Qt.RightButton)
            Bt.toggle();
        else
            bar.openControl("bluetooth", root);
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: Bt.icon
            size: root.bar.iconFor(root.widgetId)
            color: Bt.connected.length > 0 ? Colors.primary : root.bar.tint(Colors.surfaceVariantContent)
            opacity: Bt.enabled ? 1 : 0.6
        }

        MText {
            visible: Bt.connected.length > 0 && !root.vertical
            width: Math.min(implicitWidth, 140)
            text: Bt.label
            elide: Text.ElideRight
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
        }

        // the device's battery (the lowest, with more than one)
        MText {
            readonly property var low: Bt.batteries.slice().sort((a, b) => Bt.level(a) - Bt.level(b))[0] ?? null

            visible: Config.bluetooth.barBattery && low !== null
            text: Bt.batteryText(low)
            color: low && Bt.level(low) * 100 <= Config.bluetooth.lowBattery ? Colors.error : Colors.surfaceVariantContent
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
