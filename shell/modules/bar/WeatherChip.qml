import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Current weather; opens the calendar, which has the forecast.
Chip {
    id: root

    tip: Weather.ready ? `${Weather.description} - feels ${Math.round(Weather.feels)}${Weather.unit}` : ""
    tipBody: Component {
        WeatherTip {}
    }

    available: Weather.ready && Config.weather.enabled
    active: Ui.isOpen("weather", bar.screen?.name)
    onClicked: bar.toggle("weather", root)

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: Weather.icon
            size: root.bar.iconFor(root.widgetId)
            fill: 1
            color: root.bar.tint(Colors.surfaceVariantContent)
        }

        BarNumber {
            vertical: root.vertical
            visible: root.bar.opt(root.widgetId, "showTemp", true)
            text: `${Math.round(Weather.temp)}°`
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSize)
            font.weight: Font.Medium
        }
    }
}
