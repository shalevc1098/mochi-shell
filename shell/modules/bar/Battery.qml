import QtQuick
import qs.config
import Quickshell.Services.UPower
import qs.services
import qs.theme
import qs.components

// Battery level (hidden on machines without one). Click opens the control center.
Chip {
    id: root

    readonly property var dev: UPower.displayDevice
    readonly property bool present: (dev?.isLaptopBattery ?? false) && (dev?.isPresent ?? false)
    readonly property real level: dev?.percentage ?? 0
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging || dev?.state === UPowerDeviceState.FullyCharged
    readonly property string icon: {
        if (charging)
            return "battery_charging_full";
        const steps = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar", "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return steps[Math.max(0, Math.min(7, Math.round(level * 7)))];
    }

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: present
    active: Ui.isOpen("control", bar.screen?.name)
    onClicked: bar.toggle("control", root)

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, -2)

        Icon {
            icon: root.icon
            size: root.bar.iconFor(root.widgetId)
            fill: 1
            color: !root.charging && root.level < 0.15 ? Colors.error : root.charging ? Colors.primary : Colors.surfaceVariantContent
        }

        BarNumber {
            vertical: root.vertical
            room: "100%"
            text: `${Math.round(root.level * 100)}%`
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
