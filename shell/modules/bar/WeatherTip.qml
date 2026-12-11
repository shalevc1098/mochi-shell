import QtQuick
import QtQuick.Layouts
import qs.components
import qs.services
import qs.theme

// The weather chip's tooltip: the weather now, then today's details, labels on the left and
// values lined up on the right
Column {
    id: root

    readonly property var today: Weather.daily[0] ?? null
    readonly property var rows: [
        {
            icon: "thermostat",
            label: "Feels like",
            value: deg(Weather.feels)
        },
        {
            icon: "arrow_downward",
            label: "Low",
            value: today ? deg(today.min) : ""
        },
        {
            icon: "arrow_upward",
            label: "High",
            value: today ? deg(today.max) : ""
        },
        {
            icon: "humidity_percentage",
            label: "Humidity",
            value: `${Weather.humidity}%`
        },
        {
            icon: "air",
            label: "Wind",
            value: `${Math.round(Weather.wind)} ${Weather.windUnit} ${Weather.windFrom}`
        },
        {
            icon: "sunny",
            label: "UV index",
            value: Weather.uv.toFixed(1)
        },
        {
            icon: "wb_twilight",
            label: "Sunrise",
            value: Weather.sunrise
        },
        {
            icon: "nights_stay",
            label: "Sunset",
            value: Weather.sunset
        }
    ].filter(r => r.value !== "")

    function deg(v: real): string {
        return `${Math.round(v)}${Weather.unit}`;
    }

    spacing: Style.gapMd

    Row {
        spacing: Style.gapMd

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Weather.icon
            size: Style.text2xl
            fill: 1
            color: Colors.primary
        }

        // the condition sits close to the temperature: one reading ("18°C Clear")
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.gapSm

            MText {
                id: now

                text: root.deg(Weather.temp)
                font.pixelSize: Style.textXl
                font.weight: Font.DemiBold
                color: Colors.surfaceContent
            }
            // no place name: the tooltip shows up in screenshots and screen shares
            MText {
                anchors.baseline: now.baseline
                text: Weather.description
                font.pixelSize: Style.textMd
                color: Colors.surfaceVariantContent
            }
        }
    }

    // filled down the columns: the labels first, then the values beside them
    GridLayout {
        flow: GridLayout.TopToBottom
        rows: root.rows.length
        columnSpacing: Style.gapXl
        rowSpacing: Style.gapSm

        Repeater {
            model: root.rows

            IconLabel {
                required property var modelData

                icon: modelData.icon
                iconSize: Style.textLg
                iconFill: 1
                iconColor: Colors.primary
                slot: Style.textLg
                text: modelData.label
                font.pixelSize: Style.textSm
                color: Colors.surfaceVariantContent
            }
        }
        Repeater {
            model: root.rows

            MText {
                required property var modelData

                Layout.alignment: Qt.AlignRight | Qt.AlignVCenter
                text: modelData.value
                font.pixelSize: Style.textSm
                font.weight: Font.Medium
                font.features: ({
                        "tnum": 1
                    })
                color: Colors.surfaceContent
            }
        }
    }
}
