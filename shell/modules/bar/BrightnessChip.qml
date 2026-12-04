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

    padding: Style.gapSm + 2
    implicitWidth: mon && Config.brightness.enabled ? inner.width + padding * 2 : 0
    active: Ui.isOpen("control", bar.screen?.name)
    onClicked: bar.toggle("control", root)
    onStep: n => {
        if (mon)
            Brightness.nudge(mon.name, mon.value + Math.max(-3, Math.min(3, n)) * Config.brightness.step);
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: (root.mon?.value ?? 0) < 0.34 ? "brightness_low" : (root.mon?.value ?? 0) < 0.67 ? "brightness_medium" : "brightness_high"
            size: root.bar.iconSize
            fill: 1
            color: Colors.surfaceVariantContent
        }

        MText {
            id: value

            anchors.verticalCenter: parent.verticalCenter
            // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
            // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
            property real widest: 0
            width: Math.max(implicitWidth, widest)
            onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
            text: `${Math.round((root.mon?.value ?? 0) * 100)}%`
            font.pixelSize: root.bar.textSmall
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
