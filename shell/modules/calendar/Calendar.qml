pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Month calendar. Scrolling rolls the weeks up or down a row at a time, and the month shown is the
// one most of the six weeks belong to; the arrows roll a whole month. Days with events get a dot;
// click a day to see its events (from Agenda) under the month.
Popout {
    id: root

    readonly property real pad: Style.gapLg
    property int year: 2026
    property int month: 0
    property date selected: new Date()
    readonly property int weekStart: Qt.locale().firstDayOfWeek % 7 // 0 = Sunday
    readonly property real rowHeight: 40
    // every month is a slice of one endless strip of weeks, counted from the one around 1 Jan 2000;
    // `week` is the one at the top, `scroll` how far down the strip the grid is (px) on its way there
    readonly property date epoch: {
        const d = new Date(2000, 0, 1);
        return new Date(2000, 0, 1 - (d.getDay() - weekStart + 7) % 7);
    }
    property int week: 0
    property real scroll: 0

    Spring on scroll {
        id: roll

        kind: "fast"
    }

    function weekOf(d: date): int {
        // by calendar days: a daylight-saving change makes one day 23 or 25 hours long
        const days = Math.round((Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) - Date.UTC(epoch.getFullYear(), epoch.getMonth(), epoch.getDate())) / 86400000);
        return Math.floor(days / 7);
    }

    function dayAt(week: int, i: int): date {
        return new Date(epoch.getFullYear(), epoch.getMonth(), epoch.getDate() + week * 7 + i);
    }

    // rolls: slides up or down the strip; otherwise it's there at once (opening)
    function goWeek(w: int, rolls: bool): void {
        week = w;
        // the middle day of the six weeks: when they start with a month's first week, it's in it
        const mid = dayAt(w + 3, 0);
        year = mid.getFullYear();
        month = mid.getMonth();
        roll.enabled = rolls;
        scroll = w * rowHeight;
        roll.enabled = true;
    }

    // a month on (the arrows, a day of another month clicked), from that month's first week
    function shift(delta: int): void {
        goWeek(weekOf(new Date(year, month + delta, 1)), true);
    }

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    name: "calendar"
    contentWidth: Config.panels.calendarWidth
    contentHeight: column.implicitHeight + pad * 2

    onOpened: {
        const now = new Date();
        goWeek(weekOf(new Date(now.getFullYear(), now.getMonth(), 1)), false);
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
                    icon: "keyboard_arrow_up"
                    onClicked: root.shift(-1)
                }
                IconButton {
                    icon: "keyboard_arrow_down"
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
                        root.goWeek(root.week - n, true);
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

            Item {
                id: grid

                // the first week row shown (partly, while rolling)
                readonly property int firstWeek: Math.floor(root.scroll / root.rowHeight)

                anchors.top: names.bottom
                anchors.topMargin: Style.gapXs
                width: parent.width
                height: 6 * root.rowHeight
                clip: true

                // six weeks in view and the one rolling in, each placed by `scroll`
                Repeater {
                    model: 7

                    Row {
                        id: week

                        required property int index
                        readonly property int number: grid.firstWeek + index

                        y: number * root.rowHeight - root.scroll

                        Repeater {
                            model: 7

                            Item {
                                id: day

                                required property int index
                                readonly property date when: root.dayAt(week.number, index)
                                readonly property bool today: root.sameDay(when, Time.now)
                                readonly property bool inMonth: when.getMonth() === root.month
                                readonly property bool picked: !today && root.sameDay(when, root.selected)
                                readonly property bool busy: Agenda.busyDays[Agenda.key(when)] === true

                                width: grid.width / 7
                                height: root.rowHeight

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
                                            root.selected = day.when;
                                            if (!day.inMonth)
                                                root.shift(day.when < new Date(root.year, root.month, 1) ? -1 : 1);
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
                                    text: day.when.getDate()
                                    fades: false
                                    color: day.today ? Colors.primaryContent : day.inMonth ? Colors.surfaceContent : Colors.outline
                                    font.pixelSize: Style.textSm
                                    font.weight: day.today ? Font.Bold : Font.Normal
                                }
                            }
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
    }
}
