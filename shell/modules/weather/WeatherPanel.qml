pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// The weather: now, the next hours and the next days. Opened from the weather chip (it used to
// sit under the calendar's month).
Popout {
    id: root

    readonly property real pad: Style.gapLg

    name: "weather"
    contentWidth: Config.panels.weatherWidth
    contentHeight: column.implicitHeight + pad * 2

    Column {
        id: column

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        spacing: Style.gapMd

        MText {
            visible: !Weather.ready
            text: Weather.notFound !== "" ? `Couldn't find "${Weather.notFound}"` : "No weather yet"
            color: Colors.surfaceVariantContent
        }

        Row {
            visible: Weather.ready
            spacing: Style.gapMd

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                icon: Weather.icon
                size: 44
                fill: 1
                color: Colors.primary
            }

            // no place name: the panel shows up in screenshots and screen shares
            Column {
                anchors.verticalCenter: parent.verticalCenter

                MText {
                    text: `${Math.round(Weather.temp)}${Weather.unit}  ${Weather.description}`
                    font.pixelSize: Style.textLg
                    font.weight: Font.DemiBold
                }
                MText {
                    text: `feels like ${Math.round(Weather.feels)}° - ${Weather.humidity}% humidity`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                }
                MText {
                    visible: Weather.sunrise !== ""
                    text: `sunrise ${Weather.sunrise} - sunset ${Weather.sunset}`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
            }
        }

        // next hours
        Row {
            visible: Weather.ready
            width: parent.width

            Repeater {
                model: Weather.hourly.filter((h, i) => i % 2 === 0).slice(0, 6)

                Column {
                    required property var modelData

                    width: column.width / 6
                    spacing: 2

                    MText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: modelData.time
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textXs
                    }
                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        icon: Weather.iconFor(modelData.code, modelData.day)
                        size: 22
                        fill: 1
                    }
                    MText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: `${Math.round(modelData.temp)}°`
                        font.pixelSize: Style.textSm
                    }
                }
            }
        }

        // next days
        Column {
            visible: Weather.ready
            width: parent.width
            spacing: 2

            Repeater {
                model: Weather.daily.slice(1, 6)

                Item {
                    required property var modelData

                    width: column.width
                    height: 26

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 90
                        text: Qt.formatDate(new Date(modelData.date + "T12:00:00"), "dddd")
                        font.pixelSize: Style.textSm
                    }
                    Icon {
                        x: 100
                        anchors.verticalCenter: parent.verticalCenter
                        icon: Weather.iconFor(modelData.code, true)
                        size: 20
                        fill: 1
                    }
                    MText {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: `${Math.round(modelData.max)}°  <font color="${Colors.surfaceVariantContent}">${Math.round(modelData.min)}°</font>`
                        textFormat: Text.StyledText
                        font.pixelSize: Style.textSm
                        font.features: ({
                                "tnum": 1
                            })
                    }
                }
            }
        }
    }
}
