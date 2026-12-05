import QtQuick
import qs.config
import Quickshell.Services.UPower
import qs.services
import qs.theme
import qs.components

// Battery level (hidden on machines without one). Click opens the control center; the tooltip
// has the time left, how fast it's draining or charging, and the battery's health.
Chip {
    id: root

    readonly property var dev: UPower.displayDevice
    // the display device is all batteries summed up and has no health: that's on the real ones
    readonly property var packs: UPower.devices.values.filter(d => d.isLaptopBattery && d.healthSupported && d.healthPercentage > 0)
    readonly property bool present: (dev?.isLaptopBattery ?? false) && (dev?.isPresent ?? false)
    readonly property real level: dev?.percentage ?? 0
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging || dev?.state === UPowerDeviceState.FullyCharged
    readonly property string icon: {
        if (charging)
            return "battery_charging_full";
        const steps = ["battery_0_bar", "battery_1_bar", "battery_2_bar", "battery_3_bar", "battery_4_bar", "battery_5_bar", "battery_6_bar", "battery_full"];
        return steps[Math.max(0, Math.min(7, Math.round(level * 7)))];
    }

    tip: {
        const lines = [`Battery ${Math.round(level * 100)}%${dev?.state === UPowerDeviceState.FullyCharged ? " - full" : charging ? " - charging" : ""}`];
        const left = charging ? dev?.timeToFull ?? 0 : dev?.timeToEmpty ?? 0;
        const rate = Math.abs(dev?.changeRate ?? 0);
        const more = [];
        if (left > 0)
            more.push(charging ? `full in ${duration(left)}` : `${duration(left)} left`);
        if (rate >= 0.1)
            more.push(`${rate.toFixed(1)} W`);
        if (more.length)
            lines.push(more.join(" - "));
        if (packs.length)
            lines.push(`Health ${packs.map(d => Math.round(d.healthPercentage) + "%").join(", ")} of new`);
        return lines.join("\n");
    }

    function duration(s: real): string {
        const m = Math.round(s / 60);
        return m < 60 ? `${m} min` : `${Math.floor(m / 60)} h ${m % 60} min`;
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
