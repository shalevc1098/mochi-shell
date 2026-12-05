import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// This monitor's brightness (DDC). Scroll changes it, click opens the control center.
Chip {
    id: root

    tip: root.mon ? `Brightness - ${root.mon.name}` : "Brightness"

    readonly property var mon: Brightness.monitors.find(m => m.name === bar.screen?.name) ?? null

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: mon && Config.brightness.enabled
    active: Ui.isOpen("control", bar.screen?.name)
    onClicked: bar.toggle("control", root)
    onStep: n => {
        if (mon)
            Brightness.nudge(mon.name, mon.value + Math.max(-3, Math.min(3, n)) * Config.brightness.step);
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: (root.mon?.value ?? 0) < 0.34 ? "brightness_low" : (root.mon?.value ?? 0) < 0.67 ? "brightness_medium" : "brightness_high"
            size: root.bar.iconFor(root.widgetId)
            fill: 1
            color: Colors.surfaceVariantContent
        }

        BarNumber {
            id: value

            vertical: root.vertical
            room: "100%"
            text: `${Math.round((root.mon?.value ?? 0) * 100)}%`
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
