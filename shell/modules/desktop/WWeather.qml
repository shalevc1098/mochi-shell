pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Weather card: now, today's high / low and the next hours.
WCard {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }

    color: root.look.card

    Item {
        width: Config.desktop.weatherWidth
        height: 92

        Column {
            anchors.verticalCenter: parent.verticalCenter

            MText {
                // the place shows only when asked for: desktops end up in screenshots
                text: root.widget.city === true && Weather.place ? Weather.place : "Weather"
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textSm
            }
            RollText {
                text: Weather.ready ? `${Math.round(Weather.temp)}${Weather.unit}` : "--"
                color: Colors.surfaceContent
                font.pixelSize: 54
                font.weight: Font.DemiBold
            }
        }

        Column {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            Icon {
                anchors.right: parent.right
                icon: Weather.icon
                size: 56
                fill: 1
                color: root.look.accent
            }
            RollText {
                anchors.right: parent.right
                text: Weather.description
                color: Colors.surfaceContent
                font.pixelSize: Style.textMd
            }
            MText {
                anchors.right: parent.right
                visible: Weather.daily.length > 0
                text: Weather.daily.length > 0 ? `H ${Math.round(Weather.daily[0].max)}°  L ${Math.round(Weather.daily[0].min)}°` : ""
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textSm
            }
        }
    }

    // Until the forecast is in, unseen stand-ins keep its room: the card grew (and moved up) when it
    // came.
    Row {
        readonly property bool waiting: Config.weather.enabled && !Weather.ready

        visible: waiting || Weather.hourly.length > 0
        opacity: waiting ? 0 : 1
        spacing: 0

        Repeater {
            model: parent.waiting ? Array(5).fill({
                time: "00:00",
                code: 0,
                day: true,
                temp: 0
            }) : Weather.hourly.filter((h, i) => i % 2 === 0).slice(0, 5)

            Column {
                id: hour

                required property var modelData

                width: 60
                spacing: 4

                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: hour.modelData.time
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: Weather.iconFor(hour.modelData.code, hour.modelData.day)
                    size: 22
                    color: root.look.accent
                }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: `${Math.round(hour.modelData.temp)}°`
                    font.pixelSize: Style.textSm
                }
            }
        }
    }
}
