pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components
import qs.modules.settings

// Screen time: how long each app had the focus today, or over the last few days (with a column
// per day). Counted by services/ScreenTime.qml, kept on this computer only.
Popout {
    id: root

    property int range: 1 // days
    readonly property var apps: active ? ScreenTime.totals(range) : []
    readonly property real total: apps.reduce((a, b) => a + b[1], 0)
    readonly property real most: apps.length ? apps[0][1] : 1
    readonly property var dayList: range > 1 ? ScreenTime.lastDays(range).reverse() : []
    readonly property real dayMost: Math.max(1, ...dayList.map(d => ScreenTime.dayTotal(d)))
    readonly property real pad: Style.gapLg

    name: "screentime"
    fallbackAlign: "right"
    contentWidth: Config.panels.screenTimeWidth
    contentHeight: Math.min(Config.panels.screenTimeHeight, body.implicitHeight + pad * 2)

    onHidden: range = 1

    Flickable {
        id: bodyScroll

        anchors.fill: parent
        contentHeight: body.implicitHeight + root.pad * 2
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        WheelScroll {
            flickable: bodyScroll
        }

        Column {
            id: body

            x: root.pad
            y: root.pad
            width: parent.width - root.pad * 2
            spacing: Style.gapMd

            IconLabel {
                icon: "hourglass_bottom"
                iconSize: 22
                iconColor: Colors.primary
                text: "Screen time"
                font.pixelSize: Style.textXl
                font.weight: Font.DemiBold
            }

            Item {
                width: parent.width
                height: 36

                Choice {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    value: root.range
                    options: [
                        {
                            value: 1,
                            label: "Today"
                        },
                        {
                            value: 3,
                            label: "3 days"
                        },
                        {
                            value: 7,
                            label: "7 days"
                        },
                        {
                            value: 14,
                            label: "14 days"
                        }
                    ]
                    onPicked: v => root.range = v
                }
            }

            Column {
                spacing: 2

                MText {
                    text: ScreenTime.format(root.total)
                    font.pixelSize: Style.text2xl
                    font.weight: Font.Bold
                }
                MText {
                    text: !Config.screenTime.enabled ? "Not counting (Settings > System)" : root.range === 1 ? "today" : `in ${root.range} days, about ${ScreenTime.format(root.total / root.range)} a day`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                }
            }

            // a column per day
            Row {
                visible: root.range > 1
                width: parent.width
                height: 96
                spacing: 4

                Repeater {
                    model: root.dayList

                    Item {
                        id: dayCol

                        required property string modelData
                        readonly property real secs: ScreenTime.dayTotal(modelData)

                        width: (parent.width - (root.dayList.length - 1) * 4) / root.dayList.length
                        height: parent.height

                        Rectangle {
                            anchors.bottom: dayLabel.top
                            anchors.bottomMargin: 4
                            width: parent.width
                            height: Math.max(3, (parent.height - 22) * dayCol.secs / root.dayMost)
                            radius: Math.min(width / 2, Style.radiusSm)
                            color: dayCol.modelData === ScreenTime.today ? Colors.primary : Colors.secondaryContainer
                        }

                        MText {
                            id: dayLabel

                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: Qt.formatDate(new Date(`${dayCol.modelData}T12:00:00`), root.range > 7 ? "d" : "ddd")
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }
                }
            }

            MText {
                visible: root.apps.length === 0
                text: "Nothing yet"
                color: Colors.surfaceVariantContent
            }

            // an app a row: its icon, name, time, and a bar for its share
            Repeater {
                model: root.apps.slice(0, 30)

                Item {
                    id: appRow

                    required property var modelData
                    readonly property string app: modelData[0]

                    width: body.width
                    height: 40

                    AppIcon {
                        id: appIcon

                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 28
                        name: Apps.iconFor(appRow.app)
                    }

                    MText {
                        anchors.left: appIcon.right
                        anchors.leftMargin: Style.iconGap + 8
                        anchors.right: time.left
                        anchors.rightMargin: Style.gapSm
                        y: 2
                        text: Apps.entryFor(appRow.app)?.name || appRow.app
                        font.weight: Font.Medium
                    }

                    MText {
                        id: time

                        anchors.right: parent.right
                        y: 2
                        text: ScreenTime.format(appRow.modelData[1])
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                        font.features: ({
                                "tnum": 1
                            })
                    }

                    Rectangle {
                        anchors.left: appIcon.right
                        anchors.leftMargin: Style.iconGap + 8
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 6
                        width: (parent.width - appIcon.width - Style.iconGap - 8) * appRow.modelData[1] / root.most
                        height: 4
                        radius: 2
                        color: Colors.primary
                    }
                }
            }

            MText {
                width: parent.width
                topPadding: Style.gapSm
                text: "Counted while you're there (not idle or locked), kept only on this computer."
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
                wrapMode: Text.Wrap
            }
        }
    }
}
