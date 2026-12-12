import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Today's screen time. Click opens the screen time panel.
Chip {
    id: root

    tip: "Screen time today"

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: Config.screenTime.enabled
    active: Ui.isOpen("screentime", bar.screen?.name)
    onClicked: bar.toggle("screentime", root)

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: "hourglass_bottom"
            size: root.bar.iconFor(root.widgetId)
            color: root.bar.tint(Colors.surfaceVariantContent)
        }

        BarNumber {
            vertical: root.vertical
            text: root.vertical ? ScreenTime.format(ScreenTime.todayTotal).replace(/ /, "\n") : ScreenTime.format(ScreenTime.todayTotal)
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
