import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Time and date; click for the calendar, right / middle click for alarms, timers and the
// stopwatch. While a timer or the stopwatch runs (or something rings) a pill shows it.
Chip {
    id: root

    tip: "Calendar - right click for alarms and timers"

    // this clock's own formats (bar.widgets), else the shared clock settings
    readonly property string timeFormat: bar.opt(widgetId, "timeFormat", "")
    readonly property string dateFormat: bar.opt(widgetId, "dateFormat", "")
    readonly property var timer: Timers.soonest
    readonly property bool stopwatch: Timers.stopwatch.running
    readonly property bool busy: Timers.ringing !== null || timer !== null || stopwatch

    function openClock(page: string): void {
        Ui.clockPage = page;
        if (!Ui.isOpen("clock", bar.screen?.name))
            bar.toggle("clock", root);
    }

    active: Ui.isOpen("calendar", bar.screen?.name) || Ui.isOpen("clock", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            bar.toggle("calendar", root);
        else if (Ui.isOpen("clock", bar.screen?.name))
            Ui.close();
        else
            openClock(Ui.clockPage);
    }

    Component.onCompleted: Timers.watchers++
    Component.onDestruction: Timers.watchers = Math.max(0, Timers.watchers - 1)

    ChipLayout {
        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.clockGap, 0)

        // down a side bar: hours above minutes (above seconds)
        MText {
            readonly property string format: root.timeFormat || Time.timeFormat
            text: Qt.formatDateTime(Time.now, root.vertical ? format.replace(/:/g, "\n").replace(/\s*AP$/i, "") : format)
            horizontalAlignment: Text.AlignHCenter
            lineHeight: root.vertical ? 0.95 : 1
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSize)
            font.weight: Font.DemiBold
            font.features: ({
                    "tnum": 1
                })
        }

        MText {
            visible: root.bar.opt(root.widgetId, "showDate", Config.clock.showDate)
            // (short down a side bar: the weekday and the day)
            text: root.dateFormat ? Qt.formatDateTime(Time.now, root.dateFormat) : root.vertical ? Qt.formatDateTime(Time.now, "ddd d") : Time.date
            color: Colors.surfaceVariantContent
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
        }

        // what's running: the soonest timer, else the stopwatch; click for the clock panel
        Rectangle {
            visible: root.busy
            // (just the icon down a side bar)
            width: root.vertical ? root.bar.chipHeight - Style.gapXs * 2 : busyRow.implicitWidth + Style.gapSm * 2
            height: root.vertical ? width : root.bar.chipHeight - Style.gapXs * 2
            radius: height / 2
            color: Timers.ringing ? Colors.primary : Colors.soft

            Row {
                id: busyRow

                anchors.centerIn: parent
                spacing: Style.gapXs

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Timers.ringing ? "alarm" : root.timer ? "hourglass_top" : "timer"
                    size: root.bar.iconFor(root.widgetId) - 2
                    fill: 1
                    color: Timers.ringing ? Colors.primaryContent : Colors.softContent
                }
                MText {
                    visible: !root.vertical
                    anchors.verticalCenter: parent.verticalCenter
                    text: Timers.ringing ? "Ringing" : root.timer ? Timers.format(Timers.remaining(root.timer)) : Timers.formatPrecise(Timers.elapsed(Timers.now)).slice(0, -3)
                    color: Timers.ringing ? Colors.primaryContent : Colors.softContent
                    font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
                    font.weight: Font.DemiBold
                    font.features: ({
                            "tnum": 1
                        })
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.openClock(Timers.ringing?.kind === "alarm" ? "alarms" : root.timer || Timers.ringing ? "timers" : "stopwatch")
            }
        }
    }
}
