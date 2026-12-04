import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Current weather; opens the calendar, which has the forecast.
Chip {
    id: root

    tip: Weather.ready ? `${Weather.description} - feels ${Math.round(Weather.feels)}${Weather.unit}` : ""

    implicitWidth: Weather.ready && Config.weather.enabled ? inner.width + padding * 2 : 0
    active: Ui.isOpen("calendar", bar.screen?.name)
    onClicked: bar.toggle("calendar", root)

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Weather.icon
            size: root.bar.iconSize
            fill: 1
            color: Colors.primary
        }

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: `${Math.round(Weather.temp)}°`
            font.pixelSize: root.bar.textSize
            font.weight: Font.Medium
        }
    }
}
