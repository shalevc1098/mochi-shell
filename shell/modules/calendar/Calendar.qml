pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Month calendar. Scroll or use the arrows to change month; the grid hops sideways when it does.
// Days with events get a dot; click a day to see its events (from Agenda) under the month.
Popout {
    id: root

    readonly property real pad: Style.gapLg
    property int year: 2026
    property int month: 0
    property date selected: new Date()
    readonly property int weekStart: Qt.locale().firstDayOfWeek % 7 // 0 = Sunday
    readonly property var days: {
        const first = new Date(year, month, 1);
        const offset = (first.getDay() - weekStart + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(year, month, 1 - offset + i));
        return out;
    }

    function shift(delta: int): void {
        const d = new Date(year, month + delta, 1);
        year = d.getFullYear();
        month = d.getMonth();
        hop.from = delta > 0 ? 28 : -28;
        hopAnim.restart();
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    name: "calendar"
    contentWidth: Config.panels.calendarWidth
    contentHeight: column.implicitHeight + pad * 2

    onOpened: {
        const now = new Date();
        year = now.getFullYear();
        month = now.getMonth();
        selected = now;
        Agenda.refresh();
    }

    Column {
        id: column

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        spacing: Style.gapSm

        MText {
            text: Time.format("dddd")
            color: Colors.primary
            font.pixelSize: Style.textMd
            font.weight: Font.Medium
        }

        MText {
            text: Time.format("d MMMM")
            font.pixelSize: Style.text2xl
            font.weight: Font.DemiBold
        }

        Item {
            width: parent.width
            height: 40

            MText {
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDate(new Date(root.year, root.month, 1), "MMMM yyyy")
                font.weight: Font.Medium
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                IconButton {
                    icon: "chevron_left"
                    onClicked: root.shift(-1)
                }
                IconButton {
                    icon: "chevron_right"
                    onClicked: root.shift(1)
                }
            }
        }

        Item {
            width: parent.width
            height: names.height + grid.height + Style.gapXs

            WheelSteps {
                id: wheelSteps
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => {
                    const n = wheelSteps.take(event);
                    if (n !== 0)
                        root.shift(n > 0 ? -1 : 1);
                }
            }

            Row {
                id: names

                width: parent.width

                Repeater {
                    model: 7

                    MText {
                        required property int index

                        width: grid.width / 7
                        height: 28
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().dayName((root.weekStart + index) % 7, 1 /* ShortFormat */).slice(0, 2)
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textXs
                        font.weight: Font.Medium
                    }
                }
            }

            Grid {
                id: grid

                anchors.top: names.bottom
                anchors.topMargin: Style.gapXs
                width: parent.width
                columns: 7
                transform: Translate {
                    id: hop
                    property real from: 0
                }

                ParallelAnimation {
                    id: hopAnim

                    Anim {
                        target: hop
                        property: "x"
                        from: hop.from
                        to: 0
                        kind: "fast"
                    }
                    Anim {
                        target: grid
                        property: "opacity"
                        from: 0.2
                        to: 1
                        kind: "effect"
                    }
                }

                Repeater {
                    model: root.days

                    Item {
                        id: day

                        required property date modelData
                        readonly property bool today: root.sameDay(modelData, Time.now)
                        readonly property bool inMonth: modelData.getMonth() === root.month
                        readonly property bool picked: !today && root.sameDay(modelData, root.selected)
                        readonly property bool busy: Agenda.busyDays[Agenda.key(modelData)] === true

                        width: grid.width / 7
                        height: 40

                        Rectangle {
                            anchors.centerIn: parent
                            width: 36
                            height: 36
                            radius: day.today ? Style.radiusSm * 1.2 : width / 2
                            color: day.today ? Colors.primary : Colors.alpha(Colors.primary, 0)
                            border.width: day.picked ? 2 : 0
                            border.color: Colors.primary

                            StateLayer {
                                color: day.today ? Colors.primaryContent : Colors.surfaceContent
                                onClicked: {
                                    root.selected = day.modelData;
                                    if (!day.inMonth)
                                        root.shift(day.modelData < new Date(root.year, root.month, 1) ? -1 : 1);
                                }
                            }
                        }

                        // something on this day
                        Rectangle {
                            visible: day.busy
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height / 2 + 11
                            width: 4
                            height: 4
                            radius: 2
                            color: day.today ? Colors.primaryContent : day.inMonth ? Colors.primary : Colors.outline
                        }

                        MText {
                            anchors.centerIn: parent
                            text: day.modelData.getDate()
                            color: day.today ? Colors.primaryContent : day.inMonth ? Colors.surfaceContent : Colors.outline
                            font.pixelSize: Style.textSm
                            font.weight: day.today ? Font.Bold : Font.Normal
                        }
                    }
                }
            }
        }

        // the picked day's events
        Column {
            readonly property var items: Agenda.on(root.selected)
            readonly property int offset: Math.round((new Date(root.selected.getFullYear(), root.selected.getMonth(), root.selected.getDate()) - new Date(Time.now.getFullYear(), Time.now.getMonth(), Time.now.getDate())) / 86400000)

            visible: Agenda.enabled
            width: parent.width
            spacing: Style.gapXs

            Item {
                width: parent.width
                height: 28

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.parent.offset === 0 ? "Today" : parent.parent.offset === 1 ? "Tomorrow" : parent.parent.offset === -1 ? "Yesterday" : Qt.formatDate(root.selected, "dddd, d MMMM")
                    font.weight: Font.Medium
                }
                MText {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Agenda.loading || Agenda.errors.length > 0
                    text: Agenda.loading ? "Updating" : "Couldn't load a calendar"
                    color: Agenda.loading ? Colors.surfaceVariantContent : Colors.error
                    font.pixelSize: Style.textXs
                }
            }

            MText {
                visible: parent.items.length === 0
                text: "Nothing on"
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textSm
                bottomPadding: Style.gapSm
            }

            Repeater {
                model: parent.items.slice(0, 6)

                Rectangle {
                    id: event

                    required property var modelData
                    readonly property bool past: modelData.end <= Time.now.getTime()

                    width: parent.width
                    height: 48
                    radius: Style.radiusMd
                    color: Colors.card
                    opacity: past ? 0.55 : 1

                    Rectangle {
                        x: Style.gapSm
                        anchors.verticalCenter: parent.verticalCenter
                        width: 4
                        height: parent.height - Style.gapSm * 2
                        radius: 2
                        color: event.modelData.color || Colors.primary
                    }

                    Column {
                        x: Style.gapSm + 4 + Style.gapMd
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - x - Style.gapMd

                        MText {
                            width: parent.width
                            text: event.modelData.title
                            font.weight: Font.Medium
                        }
                        MText {
                            width: parent.width
                            text: [Agenda.timeRange(event.modelData), event.modelData.location, Agenda.sources.length > 1 ? event.modelData.calendar : ""].filter(x => x).join(" · ")
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }
                }
            }

            MText {
                visible: parent.items.length > 6
                text: `+${parent.items.length - 6} more`
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
            }
        }

        // weather
        Rectangle {
            visible: Weather.ready && Config.weather.enabled
            width: parent.width
            height: visible ? weatherCol.implicitHeight + Style.gapMd * 2 : 0
            radius: Style.radiusLg
            color: Colors.card

            Column {
                id: weatherCol

                x: Style.gapMd
                y: Style.gapMd
                width: parent.width - Style.gapMd * 2
                spacing: Style.gapMd

                Row {
                    spacing: Style.gapMd

                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: Weather.icon
                        size: 44
                        fill: 1
                        color: Colors.primary
                    }

                    Column {
                        anchors.verticalCenter: parent.verticalCenter

                        MText {
                            text: `${Math.round(Weather.temp)}${Weather.unit}  ${Weather.description}`
                            font.pixelSize: Style.textLg
                            font.weight: Font.DemiBold
                        }
                        MText {
                            text: `${Weather.place} - feels ${Math.round(Weather.feels)}° - ${Weather.humidity}% humidity`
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
                    width: parent.width

                    Repeater {
                        model: Weather.hourly.filter((h, i) => i % 2 === 0).slice(0, 6)

                        Column {
                            required property var modelData

                            width: weatherCol.width / 6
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
                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: Weather.daily.slice(1, 6)

                        Item {
                            required property var modelData

                            width: weatherCol.width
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
    }
}
