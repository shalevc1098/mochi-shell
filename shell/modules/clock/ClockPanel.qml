pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Alarms, timers and the stopwatch, like Google Clock. Opened from the bar clock (right click, or
// the countdown pill while something runs), the calendar, the launcher or `mochi ipc call clock`.
Popout {
    id: root

    readonly property real pad: Style.gapLg
    readonly property string page: Ui.clockPage || "timers"
    // the countdowns tick only while this is on screen
    readonly property bool watching: open
    property string editing: "" // the alarm whose time is being set

    name: "clock"
    fallbackAlign: "center"
    contentWidth: Config.clock.panelWidth
    contentHeight: Math.min(Config.clock.panelHeight, body.implicitHeight + pad * 2)

    onWatchingChanged: Timers.watchers = Math.max(0, Timers.watchers + (watching ? 1 : -1))
    Component.onDestruction: if (watching) // its monitor went away while it was open
        Timers.watchers = Math.max(0, Timers.watchers - 1)
    onHidden: editing = "" // once it's gone: the editor stays while the panel shrinks away

    Spring on contentHeight {
        kind: "fast"
    }

    Column {
        id: body

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        spacing: Style.gapLg

        // tabs
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Style.gapXs

            Repeater {
                model: [
                    {
                        page: "alarms",
                        icon: "alarm",
                        label: "Alarms"
                    },
                    {
                        page: "timers",
                        icon: "hourglass_top",
                        label: "Timers"
                    },
                    {
                        page: "stopwatch",
                        icon: "timer",
                        label: "Stopwatch"
                    }
                ]

                MButton {
                    required property var modelData

                    text: modelData.label
                    icon: modelData.icon
                    variant: root.page === modelData.page ? "filled" : "tonal"
                    onClicked: {
                        Ui.clockPage = modelData.page;
                        root.editing = "";
                    }
                }
            }
        }

        Loader {
            width: parent.width
            sourceComponent: root.page === "alarms" ? alarmsPage : root.page === "stopwatch" ? stopwatchPage : timersPage
        }
    }

    // a ring that empties as a timer runs down
    component Ring: Item {
        id: ring

        property real fraction: 1
        property color color: Colors.primary
        property real thickness: 6

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: Colors.track
                strokeWidth: ring.thickness
                fillColor: "transparent"

                PathAngleArc {
                    centerX: ring.width / 2
                    centerY: ring.height / 2
                    radiusX: ring.width / 2 - ring.thickness / 2
                    radiusY: ring.height / 2 - ring.thickness / 2
                    startAngle: 0
                    sweepAngle: 360
                }
            }
            ShapePath {
                strokeColor: ring.color
                strokeWidth: ring.thickness
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: ring.width / 2
                    centerY: ring.height / 2
                    radiusX: ring.width / 2 - ring.thickness / 2
                    radiusY: ring.height / 2 - ring.thickness / 2
                    startAngle: -90
                    sweepAngle: Math.max(0.5, 360 * Math.max(0, Math.min(1, ring.fraction)))
                }
            }
        }
    }

    // ---------------------------------------------------------------- timers
    Component {
        id: timersPage

        Column {
            spacing: Style.gapMd

            // quick starts
            Flow {
                width: parent.width
                spacing: Style.gapXs

                Repeater {
                    model: [1, 3, 5, 10, 15, 30, 60]

                    MButton {
                        required property int modelData

                        text: modelData < 60 ? `${modelData} min` : "1 h"
                        variant: "tonal"
                        buttonHeight: 32
                        onClicked: Timers.addTimer(modelData * 60000, "")
                    }
                }
            }

            // custom length
            Item {
                width: parent.width
                height: 44

                Rectangle {
                    id: field

                    anchors.left: parent.left
                    anchors.right: startButton.left
                    anchors.rightMargin: Style.gapSm
                    height: parent.height
                    radius: height / 2
                    color: Colors.field
                    border.width: input.activeFocus ? 2 : 0
                    border.color: bad.visible ? Colors.error : Colors.primary

                    TextInput {
                        id: input

                        function start(): void {
                            const ms = Timers.parseDuration(text);
                            if (ms > 0) {
                                Timers.addTimer(ms, "");
                                text = "";
                            }
                        }

                        anchors.fill: parent
                        anchors.leftMargin: Style.gapLg
                        anchors.rightMargin: Style.gapLg
                        verticalAlignment: TextInput.AlignVCenter
                        color: Colors.surfaceContent
                        selectionColor: Colors.primary
                        selectedTextColor: Colors.primaryContent
                        font.family: Style.font
                        font.pixelSize: Style.textMd
                        clip: true
                        onAccepted: input.start()

                        MText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: input.text === ""
                            text: "Custom: 25m, 1h30m, 1:30"
                            color: Colors.surfaceVariantContent
                        }
                    }
                }

                MButton {
                    id: startButton

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Start"
                    icon: "play_arrow"
                    variant: "filled"
                    buttonHeight: 40
                    onClicked: input.start()
                }
            }

            MText {
                id: bad

                visible: input.text !== "" && Timers.parseDuration(input.text) <= 0
                text: "Try 25m, 1h30m, 90s or 1:30"
                color: Colors.error
                font.pixelSize: Style.textSm
            }

            Column {
                width: parent.width
                spacing: Style.gapSm
                visible: Timers.timers.length === 0

                Item {
                    width: 1
                    height: Style.gapSm
                }
                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "hourglass_empty"
                    size: 40
                    color: Colors.primary
                }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No timers running"
                    color: Colors.surfaceVariantContent
                }
            }

            Flickable {
                id: timerScroll

                width: parent.width
                height: Math.min(list.implicitHeight, 380)
                contentHeight: list.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                WheelScroll {
                    flickable: timerScroll
                }

                Column {
                    id: list

                    width: parent.width
                    spacing: Style.gapSm

                    Repeater {
                        model: ScriptModel {
                            values: Timers.timers
                            objectProp: "id"
                        }

                        Rectangle {
                            id: card

                            required property var modelData
                            readonly property real msLeft: Timers.remaining(modelData)
                            readonly property bool done: !modelData.running && modelData.left <= 0
                            readonly property bool ringing: Timers.ringing?.kind === "timer" && Timers.ringing.id === modelData.id
                            property real shownFraction: modelData.total > 0 ? msLeft / modelData.total : 0

                            width: list.width
                            height: 88
                            radius: Style.radiusLg
                            color: card.ringing ? Colors.primaryContainer : Colors.card

                            // the ring sweeps smoothly between the once-a-second updates
                            Behavior on shownFraction {
                                enabled: card.modelData.running
                                NumberAnimation {
                                    duration: 1000
                                }
                            }

                            Ring {
                                id: ring

                                x: Style.gapMd
                                anchors.verticalCenter: parent.verticalCenter
                                width: 60
                                height: 60
                                fraction: card.shownFraction
                                color: card.ringing ? Colors.error : Colors.primary

                                Icon {
                                    anchors.centerIn: parent
                                    icon: card.done ? "alarm_on" : card.modelData.running ? "hourglass_top" : "pause"
                                    size: 22
                                    color: Colors.surfaceVariantContent
                                }
                            }

                            Column {
                                anchors.left: ring.right
                                anchors.leftMargin: Style.gapMd
                                anchors.right: buttons.left
                                anchors.rightMargin: Style.gapSm
                                anchors.verticalCenter: parent.verticalCenter

                                MText {
                                    width: parent.width
                                    text: card.done ? "Done" : Timers.format(card.msLeft)
                                    color: card.modelData.running || card.done ? Colors.surfaceContent : Colors.surfaceVariantContent
                                    font.pixelSize: 30
                                    font.weight: Font.DemiBold
                                    font.features: ({
                                            "tnum": 1
                                        })
                                }
                                MText {
                                    width: parent.width
                                    text: (card.modelData.label || `${Timers.describe(card.modelData.total)} timer`) + (!card.modelData.running && !card.done ? " · Paused" : "")
                                    color: Colors.surfaceVariantContent
                                    font.pixelSize: Style.textSm
                                }
                            }

                            Row {
                                id: buttons

                                anchors.right: parent.right
                                anchors.rightMargin: Style.gapSm
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                MButton {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "+1:00"
                                    variant: "text"
                                    buttonHeight: 32
                                    onClicked: Timers.addMinute(card.modelData.id)
                                }
                                IconButton {
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 40
                                    variant: "filled"
                                    icon: card.modelData.running ? "pause" : card.done ? "replay" : "play_arrow"
                                    onClicked: card.modelData.running ? Timers.pauseTimer(card.modelData.id) : Timers.resumeTimer(card.modelData.id)
                                }
                                IconButton {
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 32
                                    icon: "close"
                                    onClicked: Timers.removeTimer(card.modelData.id)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- stopwatch
    Component {
        id: stopwatchPage

        Column {
            id: sw

            property double tick: Date.now()
            readonly property real ms: Timers.elapsed(tick)
            readonly property var laps: Timers.stopwatch.laps ?? []

            spacing: Style.gapLg

            // hundredths need a fast tick, but only while it runs and this page is on screen
            Timer {
                interval: 33
                repeat: true
                running: Timers.stopwatch.running && root.open
                onTriggered: sw.tick = Date.now()
            }
            Component.onCompleted: tick = Date.now()

            Item {
                width: parent.width
                height: 96

                MText {
                    anchors.centerIn: parent
                    text: Timers.formatPrecise(sw.ms)
                    color: Timers.stopwatch.running || sw.ms === 0 ? Colors.surfaceContent : Colors.primary
                    font.pixelSize: 60
                    font.weight: Font.DemiBold
                    font.features: ({
                            "tnum": 1
                        })
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Style.gapXl

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 52
                    variant: "tonal"
                    icon: "restart_alt"
                    enabled: !Timers.stopwatch.running && sw.ms > 0
                    opacity: enabled ? 1 : 0.4
                    onClicked: Timers.resetStopwatch()
                }

                // start / pause: a circle while stopped, a rounded square while running
                Rectangle {
                    id: go

                    width: 76
                    height: 76
                    radius: Timers.stopwatch.running ? 24 : 38
                    color: Colors.primary
                    scale: goArea.held ? 0.9 : 1

                    Behavior on radius {
                        Anim {
                            kind: "spatial"
                        }
                    }
                    Behavior on scale {
                        Anim {
                            kind: "press"
                        }
                    }

                    Icon {
                        scale: 1 / go.scale
                        anchors.centerIn: parent
                        icon: Timers.stopwatch.running ? "pause" : "play_arrow"
                        size: 36
                        fill: 1
                        color: Colors.primaryContent
                    }

                    StateLayer {
                        id: goArea

                        color: Colors.primaryContent
                        onClicked: Timers.toggleStopwatch()
                    }
                }

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 52
                    variant: "tonal"
                    icon: "flag"
                    enabled: Timers.stopwatch.running
                    opacity: enabled ? 1 : 0.4
                    onClicked: Timers.lap()
                }
            }

            Flickable {
                id: lapScroll

                visible: sw.laps.length > 0
                width: parent.width
                height: Math.min(lapList.implicitHeight, 240)
                contentHeight: lapList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                WheelScroll {
                    flickable: lapScroll
                }

                Column {
                    id: lapList

                    width: parent.width

                    Repeater {
                        // newest first
                        model: sw.laps.map((at, i) => ({
                                    n: i + 1,
                                    at,
                                    split: at - (i > 0 ? sw.laps[i - 1] : 0)
                                })).reverse()

                        Item {
                            id: lapRow

                            required property var modelData

                            width: lapList.width
                            height: 36

                            MText {
                                anchors.left: parent.left
                                anchors.leftMargin: Style.gapSm
                                anchors.verticalCenter: parent.verticalCenter
                                text: `Lap ${lapRow.modelData.n}`
                                color: Colors.surfaceVariantContent
                            }
                            MText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.verticalCenter: parent.verticalCenter
                                text: `+${Timers.formatPrecise(lapRow.modelData.split)}`
                                font.features: ({
                                        "tnum": 1
                                    })
                            }
                            MText {
                                anchors.right: parent.right
                                anchors.rightMargin: Style.gapSm
                                anchors.verticalCenter: parent.verticalCenter
                                text: Timers.formatPrecise(lapRow.modelData.at)
                                font.weight: Font.Medium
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

    // ---------------------------------------------------------------- alarms
    Component {
        id: alarmsPage

        Column {
            spacing: Style.gapMd

            Column {
                width: parent.width
                spacing: Style.gapSm
                visible: Timers.alarms.length === 0

                Item {
                    width: 1
                    height: Style.gapSm
                }
                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "alarm_off"
                    size: 40
                    color: Colors.primary
                }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No alarms set"
                    color: Colors.surfaceVariantContent
                }
            }

            Flickable {
                id: alarmScroll

                width: parent.width
                height: Math.min(alarmList.implicitHeight, 430)
                contentHeight: alarmList.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                WheelScroll {
                    flickable: alarmScroll
                }

                Column {
                    id: alarmList

                    width: parent.width
                    spacing: Style.gapSm

                    Repeater {
                        // keyed by id: a plain array model remade every card on each change (a label
                        // half typed was lost, the arrow under the pointer blinked)
                        model: ScriptModel {
                            values: Timers.alarms
                            objectProp: "id"
                        }

                        Rectangle {
                            id: alarm

                            required property var modelData
                            readonly property bool editing: root.editing === modelData.id
                            readonly property bool armed: modelData.enabled || modelData.snoozeUntil > 0
                            readonly property var days: modelData.days ?? []

                            function setTime(hour: int, minute: int): void {
                                Timers.updateAlarm(modelData.id, {
                                    hour: (hour % 24 + 24) % 24,
                                    minute: (minute % 60 + 60) % 60
                                });
                            }

                            width: alarmList.width
                            height: content.implicitHeight + Style.gapMd * 2
                            radius: Style.radiusLg
                            color: Colors.card

                            Column {
                                id: content

                                x: Style.gapMd
                                y: Style.gapMd
                                width: parent.width - Style.gapMd * 2
                                spacing: Style.gapSm

                                Item {
                                    width: parent.width
                                    height: timeRow.height

                                    // the time; click to set it (arrows or the wheel over the hours / minutes)
                                    Row {
                                        id: timeRow

                                        spacing: 2

                                        Repeater {
                                            model: ["hour", "minute"]

                                            Column {
                                                id: part

                                                required property string modelData
                                                required property int index
                                                readonly property bool isHour: modelData === "hour"
                                                // the hour's text ends in ":"; its arrows center on the digits
                                                readonly property real shift: isHour ? -colon.advanceWidth / 2 : 0

                                                function step(d: int): void {
                                                    if (isHour)
                                                        alarm.setTime(alarm.modelData.hour + d, alarm.modelData.minute);
                                                    else
                                                        alarm.setTime(alarm.modelData.hour, alarm.modelData.minute + d);
                                                }

                                                TextMetrics {
                                                    id: colon

                                                    font: time.font
                                                    text: ":"
                                                }

                                                IconButton {
                                                    visible: alarm.editing
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    anchors.horizontalCenterOffset: part.shift
                                                    size: 28
                                                    icon: "keyboard_arrow_up"
                                                    onClicked: part.step(1)
                                                }

                                                MText {
                                                    id: time

                                                    readonly property int h12: alarm.modelData.hour % 12 === 0 ? 12 : alarm.modelData.hour % 12

                                                    text: part.isHour ? String(Config.clock.use24h ? alarm.modelData.hour : h12).padStart(2, "0") + ":" : String(alarm.modelData.minute).padStart(2, "0")
                                                    color: alarm.armed ? Colors.surfaceContent : Colors.surfaceVariantContent
                                                    font.pixelSize: 44
                                                    font.weight: Font.Medium
                                                    font.features: ({
                                                            "tnum": 1
                                                        })

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: root.editing = alarm.editing ? "" : alarm.modelData.id
                                                    }
                                                    WheelSteps {
                                                        id: wheelSteps
                                                    }
                                                    WheelHandler {
                                                        enabled: !Ui.scrolling
                                                        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                                                        onWheel: event => {
                                                            const n = wheelSteps.take(event);
                                                            if (n !== 0)
                                                                part.step(n);
                                                        }
                                                    }
                                                }

                                                IconButton {
                                                    visible: alarm.editing
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    anchors.horizontalCenterOffset: part.shift
                                                    size: 28
                                                    icon: "keyboard_arrow_down"
                                                    onClicked: part.step(-1)
                                                }
                                            }
                                        }

                                        // 12-hour clock: AM / PM, click to flip
                                        MText {
                                            visible: !Config.clock.use24h
                                            anchors.verticalCenter: parent.verticalCenter
                                            leftPadding: Style.gapSm
                                            text: alarm.modelData.hour < 12 ? "AM" : "PM"
                                            color: Colors.surfaceVariantContent
                                            font.pixelSize: Style.textLg
                                            font.weight: Font.Medium

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: alarm.setTime(alarm.modelData.hour + 12, alarm.modelData.minute)
                                            }
                                        }
                                    }

                                    MSwitch {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        // a snoozed alarm is on until it rings; switching it off also drops the snooze
                                        checked: alarm.armed
                                        onToggled: Timers.updateAlarm(alarm.modelData.id, {
                                            enabled: !alarm.armed,
                                            snoozeUntil: 0
                                        })
                                    }
                                }

                                // repeat days
                                Row {
                                    spacing: Style.gapXs

                                    Repeater {
                                        model: ["S", "M", "T", "W", "T", "F", "S"]

                                        Rectangle {
                                            id: day

                                            required property string modelData
                                            required property int index
                                            readonly property bool picked: alarm.days.includes(index)

                                            width: 32
                                            height: 32
                                            radius: 16
                                            color: picked ? Colors.primary : Colors.alpha(Colors.primary, 0)
                                            border.width: picked ? 0 : 1
                                            border.color: Colors.outlineVariant

                                            MText {
                                                anchors.centerIn: parent
                                                optical: true
                                                text: day.modelData
                                                color: day.picked ? Colors.primaryContent : Colors.surfaceVariantContent
                                                font.pixelSize: Style.textSm
                                                font.weight: Font.DemiBold
                                            }

                                            StateLayer {
                                                color: day.picked ? Colors.primaryContent : Colors.surfaceContent
                                                onClicked: Timers.updateAlarm(alarm.modelData.id, {
                                                    days: day.picked ? alarm.days.filter(d => d !== day.index) : [...alarm.days, day.index].sort()
                                                })
                                            }
                                        }
                                    }
                                }

                                Item {
                                    width: parent.width
                                    height: 32

                                    MText {
                                        anchors.left: parent.left
                                        anchors.right: remove.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: {
                                            const d = alarm.days;
                                            const when = d.length === 0 ? "Once" : d.length === 7 ? "Every day" : d.join() === "1,2,3,4,5" ? "Weekdays" : d.join() === "0,6" ? "Weekends" : d.map(i => Qt.locale().dayName(i, Locale.ShortFormat)).join(", ");
                                            // Time.now: Date.now() never re-ran this, so "in 9 h" stayed put for hours
                                            const t = Time.now.getTime();
                                            const snoozed = alarm.modelData.snoozeUntil > t;
                                            const next = snoozed ? ` · Snoozed until ${Qt.formatTime(new Date(alarm.modelData.snoozeUntil), Config.clock.use24h ? "HH:mm" : "h:mm AP")}` : alarm.armed ? ` · ${Timers.until(Timers.nextRing(alarm.modelData, t))}` : "";
                                            return (alarm.modelData.label ? alarm.modelData.label + " · " : "") + when + next;
                                        }
                                        color: Colors.surfaceVariantContent
                                        font.pixelSize: Style.textSm
                                    }

                                    IconButton {
                                        id: remove

                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 32
                                        icon: "delete"
                                        onClicked: Timers.removeAlarm(alarm.modelData.id)
                                    }
                                }

                                // label, while setting it up
                                Rectangle {
                                    visible: alarm.editing
                                    width: parent.width
                                    height: 40
                                    radius: 20
                                    color: Colors.field

                                    TextInput {
                                        id: labelInput

                                        anchors.fill: parent
                                        anchors.leftMargin: Style.gapLg
                                        anchors.rightMargin: Style.gapLg
                                        verticalAlignment: TextInput.AlignVCenter
                                        text: alarm.modelData.label ?? ""
                                        color: Colors.surfaceContent
                                        font.family: Style.font
                                        font.pixelSize: Style.textMd
                                        clip: true
                                        onEditingFinished: if (text !== (alarm.modelData.label ?? ""))
                                            Timers.updateAlarm(alarm.modelData.id, {
                                                label: text
                                            })

                                        MText {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: labelInput.text === ""
                                            text: "Label"
                                            color: Colors.surfaceVariantContent
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            MButton {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Add alarm"
                icon: "add_alarm"
                variant: "tonal"
                onClicked: {
                    const next = new Date(Date.now() + 3600000);
                    root.editing = Timers.addAlarm(next.getHours(), 0);
                }
            }
        }
    }
}
