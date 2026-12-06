pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Clock faces after Google's Clock widgets and Pixel lock screen clocks. Text faces: stacked |
// digital (Google's, on its stadium card or right on the wallpaper) | metro | words. Dials: analog
// (Google's "scallop") | numeral | day | clover, and dots (a minimal dial of mochi's own).
Item {
    id: root

    required property var widget
    // the minimal dial's own card: the neutral container, a little see-through
    readonly property Look look: Look {
        widget: root.widget
        baseKind: root.style === "dots" ? "neutral" : "bar"
        baseOpacity: root.style === "dots" ? 0.85 : 1
    }
    readonly property string style: widget.style ?? "stacked"
    readonly property bool dial: Desktop.dialStyles.includes(style)
    readonly property bool solid: Desktop.solid(widget)
    // stacked and digital draw Google's own card; metro and words sit on a plain one
    readonly property bool plainCard: solid && style !== "stacked" && style !== "digital"
    readonly property real pad: plainCard ? 28 : 0
    // on unless turned off (`seconds: false`). The seconds snap from mark to mark once a second,
    // like Google's widgets: one frame per second
    readonly property bool seconds: dial && widget.seconds !== false
    readonly property real secondShown: now.getSeconds() * 6
    readonly property date now: clock.date
    readonly property string hh: Config.clock.use24h ? Qt.formatTime(now, "HH") : Qt.formatTime(now, "h AP").split(" ")[0].padStart(2, "0")
    readonly property string mm: Qt.formatTime(now, "mm")

    // Google Clock's widget colors (dark / light), from its code, on mochi's widget color (Google's
    // dials and cards are secondary tone 20 / 95; ours match the other desktop widgets). Hour hand
    // secondary 60 / 30, minute hand primary 90 / 50, seconds tertiary 90 / 50.
    // The numeral's numbers and the day window primary 80 / 30, the day in it primary 30 / 95.
    // Labels (the scallop's date, the digital clocks' date and alarm) neutral 95 / 10. The digital
    // time primary 90 / 40; the stacked hours secondary 90 / 40, or with no card tertiary 95 /
    // primary 40. Tones between M3's roles mix the roles around them (white is tone 100 of every
    // palette); each lands within a tone of the real one.
    readonly property var tone: {
        const dark = Colors.dark;
        const lighter = c => Colors.mix(c, "#ffffff", 0.5); // tone 90 -> 95
        return {
            face: root.look.card,
            hour: dark ? Colors.mix(Colors.secondaryFixedVariantContent, Colors.secondaryFixedDim, 0.58) : Colors.secondaryFixedVariantContent,
            minute: dark ? root.look.accentFixed : Colors.mix(root.look.accentFixedVariantContent, root.look.accentFixedDim, 0.39),
            second: dark ? Colors.tertiaryFixed : Colors.mix(Colors.tertiaryFixedVariantContent, Colors.tertiaryFixedDim, 0.38),
            number: dark ? root.look.accentFixedDim : root.look.accentFixedVariantContent,
            day: dark ? root.look.accentFixedVariantContent : lighter(root.look.accentFixed),
            label: dark ? Colors.mix(Colors.surfaceContent, "#ffffff", 0.49) : Colors.surfaceContent,
            time: dark ? root.look.accentFixed : root.look.accent,
            hours: root.solid ? (dark ? Colors.secondaryFixed : Colors.secondary) : (dark ? lighter(Colors.tertiaryFixed) : root.look.accent)
        };
    }

    // the font's cap height (its digits' too) per pixel of size, to size and place text by its ink
    readonly property real capEm: capRef.tightBoundingRect.height / 100

    implicitWidth: (loader.item?.implicitWidth ?? 0) + pad * 2
    implicitHeight: (loader.item?.implicitHeight ?? 0) + pad * 2

    SystemClock {
        id: clock

        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    TextMetrics {
        id: capRef

        font.family: Style.font
        font.pixelSize: 100
        text: "H"
    }

    Rectangle {
        visible: root.plainCard
        anchors.fill: parent
        radius: Style.radiusXl * 1.2
        color: root.look.card
    }

    Loader {
        id: loader

        x: root.pad
        y: root.pad
        sourceComponent: {
            switch (root.style) {
            case "digital":
            case "stacked":
                return googleText;
            case "analog":
            case "numeral":
            case "day":
            case "clover":
                return dialC;
            case "dots":
                return dotsC;
            case "metro":
                return metro;
            case "words":
                return words;
            default:
                return googleText;
            }
        }
    }

    // Google Clock's digital and stacked widgets: a pill-shaped card 464 x 338 of its dp (stacked
    // 338 x 464), at the dials' scale (its 380 dp dial is our 260 px). The time is as big as fits the card
    // less its padding (a twelfth each side, stacked a ninth; with no card 4% / 5%), measured on
    // "00:00" like Google's widest time. The date sits above and the next alarm below (its row
    // keeps its room when there's none); their size and gaps are measured off Google's widgets, in
    // the time's digit height.
    Component {
        id: googleText

        Item {
            id: card

            readonly property bool stacked: root.style !== "digital"
            readonly property real dp: 260 / 380
            readonly property real fill: 1 - 2 * (stacked ? (root.solid ? 1 / 9 : 0.05) : (root.solid ? 1 / 12 : 0.04))
            // label cap height, date to digits, between the stacked digits, digits to the alarm
            readonly property var gap: stacked ? [0.17, 0.309, 0.269, 0.365] : [0.22, 0.316, 0, 0.355]
            readonly property var lines: stacked ? [root.hh, root.mm] : [Config.clock.use24h ? Qt.formatTime(root.now, "HH:mm") : Qt.formatTime(root.now, "h:mm")]
            readonly property real units: gap[0] * 2 + gap[1] + gap[3] + lines.length + gap[2] * (lines.length - 1)
            // the digits' height: the widest time fits across, and the whole stack (whose ink fills
            // 96.6% of Google's line boxes) fits down
            readonly property real digitH: Math.min(width * fill / sample.advanceWidth * 100 * root.capEm, height * fill * 0.966 / units)
            readonly property real timePx: digitH / root.capEm
            readonly property real labelPx: digitH * gap[0] / root.capEm
            readonly property real inkTop: (height - digitH * units) / 2
            // the next alarm, like Google's: "Mon 09:30"
            readonly property real alarmAt: Math.min(...Timers.alarms.map(a => Timers.nextRing(a, root.now.getTime())))

            implicitWidth: (stacked ? 338 : 464) * dp
            implicitHeight: (stacked ? 464 : 338) * dp

            TextMetrics {
                id: sample

                font.family: Style.font
                font.pixelSize: 100
                font.features: ({
                        "tnum": 1
                    })
                text: card.stacked ? "00" : "00:00"
            }
            FontMetrics {
                id: timeFont

                font.family: Style.font
                font.pixelSize: card.timePx
            }
            FontMetrics {
                id: labelFont

                font.family: Style.font
                font.pixelSize: card.labelPx
            }

            // Google's pill, or a rounded rectangle (`shape: "rounded"`)
            Rectangle {
                visible: root.solid
                anchors.fill: parent
                radius: root.widget.shape === "rounded" ? Style.radiusXl * 1.2 : Math.min(width, height) / 2
                color: root.tone.face
            }

            MText {
                // placed by its capitals' top, like every line here
                y: card.inkTop - labelFont.ascent + labelFont.font.pixelSize * root.capEm
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(root.now, "ddd, MMM d")
                color: root.tone.label
                font.pixelSize: card.labelPx
            }

            Repeater {
                model: card.lines

                RollText {
                    required property string modelData
                    required property int index

                    x: (card.width - width) / 2
                    y: card.inkTop + card.digitH * (card.gap[0] + card.gap[1] + index * (1 + card.gap[2])) - timeFont.ascent + card.digitH
                    text: modelData
                    color: card.stacked && index === 0 ? root.tone.hours : root.tone.time
                    font.pixelSize: card.timePx
                    font.features: ({
                            "tnum": 1
                        })
                }
            }

            Row {
                visible: card.alarmAt < Infinity
                x: (card.width - width) / 2
                y: card.inkTop + card.digitH * (card.units - card.gap[0]) - labelFont.ascent + card.labelPx * root.capEm
                spacing: card.labelPx / 3

                Icon {
                    anchors.verticalCenter: alarmText.verticalCenter
                    icon: "alarm"
                    size: card.labelPx
                    color: root.tone.label
                }
                MText {
                    id: alarmText

                    text: card.alarmAt < Infinity ? Qt.formatDateTime(new Date(card.alarmAt), Config.clock.use24h ? "ddd HH:mm" : "ddd h:mm AP") : ""
                    color: root.tone.label
                    font.pixelSize: card.labelPx
                }
            }
        }
    }

    // Android 14 "Metro": tall and light
    Component {
        id: metro

        Column {
            spacing: -60

            Repeater {
                model: [root.hh, root.mm]

                RollText {
                    required property string modelData
                    required property int index

                    text: modelData
                    color: index === 0 ? root.look.accent : Colors.secondary
                    font.pixelSize: 190
                    font.weight: Font.Thin
                    font.letterSpacing: -10
                    font.features: ({
                            "tnum": 1
                        })
                }
            }
        }
    }

    // "It's quarter past six", the words that carry the time in color
    Component {
        id: words

        RollText {
            readonly property var names: ["twelve", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven"]
            readonly property var phrase: {
                const m = Math.round(root.now.getMinutes() / 5) * 5;
                let h = root.now.getHours() % 12;
                const hour = n => names[(n + 12) % 12];
                if (m === 0 || m === 60)
                    return [["it's", false], [hour(m === 60 ? h + 1 : h), true], ["o'clock", false]];
                const pieces = {
                    5: "five",
                    10: "ten",
                    15: "quarter",
                    20: "twenty",
                    25: "twenty-five",
                    30: "half"
                };
                if (m <= 30)
                    return [["it's", false], [pieces[m], true], ["past", false], [hour(h), true]];
                return [["it's", false], [pieces[60 - m], true], ["to", false], [hour(h + 1), true]];
            }

            width: 420
            wrapMode: Text.WordWrap
            textFormat: Text.StyledText
            lineHeight: 0.92
            font.pixelSize: 64
            font.weight: Font.Bold
            color: Colors.surfaceContent
            text: phrase.map(([w, key]) => key ? `<font color="${root.look.accent}">${w}</font>` : `<font color="${Colors.alpha(Colors.surfaceContent, 0.75)}">${w}</font>`).join(" ")
        }
    }

    // a hand that pivots on the dial's center, `tail` of its length behind the pivot (by default
    // its rounded end sits on the pivot). Hands snap to each new angle like Google's, no animation.
    component Hand: Rectangle {
        id: hand

        required property real dial
        required property real length
        property real tail: width / 2
        property real angle: 0

        x: (dial - width) / 2
        y: dial / 2 - length + tail
        height: length
        radius: width / 2
        antialiasing: true
        transform: Rotation {
            origin.x: hand.width / 2
            origin.y: hand.length - hand.tail
            angle: hand.angle
        }
    }

    // Google Clock's four analog widgets, sized from its own drawables (in fractions of the dial):
    // analog = "scallop": the 12-lobe cookie with broad hands, a seconds dot riding the rim and
    //   the weekday and date circling opposite it
    // numeral: a round face with big 12 / 3 / 6 / 9
    // day: the date in a window at 3 o'clock and an outlined hour hand
    // clover: a four-lobed cookie
    // The last three share slim hands and a hairline seconds hand over a dot at the middle.
    Component {
        id: dialC

        Item {
            id: face

            readonly property string kind: root.style
            readonly property bool scallop: kind === "analog"
            readonly property real size: 260
            readonly property real hourAngle: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
            readonly property real minuteAngle: root.now.getMinutes() * 6

            implicitWidth: size
            implicitHeight: size

            MShape {
                visible: face.kind === "analog" || face.kind === "clover"
                anchors.fill: parent
                shape: face.scallop ? "scallop" : "cookie4"
                color: root.tone.face
            }
            Rectangle {
                visible: face.kind === "numeral" || face.kind === "day"
                anchors.fill: parent
                radius: width / 2
                color: root.tone.face
            }

            // scallop, opt-in (`date: true`): weekday and date bent along the rim, always opposite
            // the seconds dot like Google's (so they ride the ring outside the hands' reach and
            // never meet the dot). On the lower half the letters flip so they still read left to right.
            Item {
                id: dateRing

                readonly property real angle: root.seconds ? root.secondShown + 180 : 180
                readonly property real norm: (angle % 360 + 360) % 360
                readonly property bool flipped: norm > 90 && norm < 270
                readonly property real ringRadius: face.size * 0.4
                readonly property real tracking: 0
                readonly property string label: Qt.formatDate(root.now, "ddd d")
                readonly property real total: metrics.advanceWidth(label) + (label.length - 1) * tracking

                visible: face.scallop && root.widget.date === true
                anchors.fill: parent

                FontMetrics {
                    id: metrics

                    font.family: Style.font
                    font.pixelSize: Math.round(face.size * 0.1) // Google's: a tenth of the dial
                    font.weight: Font.Medium
                }

                Repeater {
                    model: dateRing.visible ? dateRing.label.split("") : []

                    MText {
                        id: letter

                        required property string modelData
                        required property int index
                        // the letter's center along the arc, as an angle from the label's middle
                        readonly property real offset: (metrics.advanceWidth(dateRing.label.slice(0, index)) + index * dateRing.tracking + metrics.advanceWidth(modelData) / 2 - dateRing.total / 2) / dateRing.ringRadius * 180 / Math.PI

                        x: (face.size - width) / 2
                        y: face.size / 2 - dateRing.ringRadius - height / 2
                        text: modelData
                        color: root.tone.label
                        font: metrics.font
                        transform: [
                            Rotation {
                                origin.x: letter.width / 2
                                origin.y: letter.height / 2
                                angle: dateRing.flipped ? 180 : 0
                            },
                            Rotation {
                                origin.x: letter.width / 2
                                origin.y: dateRing.ringRadius + letter.height / 2
                                angle: dateRing.angle + (dateRing.flipped ? -letter.offset : letter.offset)
                            }
                        ]
                    }
                }
            }

            // numeral: Google draws its 12 / 3 / 6 / 9 as shapes, condensed and heavy, 0.293 of the
            // dial tall; each number here has its ink centered where Google's is (from the middle)
            // and squeezed to the same width (the font's own are a seventh wider)
            Repeater {
                model: face.kind === "numeral" ? [["12", -0.0011, -0.2657, 0.3923], ["3", 0.325, 0.02, 0.2214], ["6", 0.0011, 0.294, 0.2198], ["9", -0.3264, 0.0201, 0.2187]] : []

                MText {
                    id: numeral

                    required property var modelData
                    readonly property rect ink: numeralInk.tightBoundingRect

                    x: face.size * (0.5 + modelData[1]) - ink.x - ink.width / 2
                    y: face.size * (0.5 + modelData[2]) - baselineOffset - ink.y - ink.height / 2
                    text: modelData[0]
                    color: root.tone.number
                    font.pixelSize: face.size * 0.293 / root.capEm
                    font.weight: Font.Black
                    // Google's 1 and 2 nearly touch
                    font.letterSpacing: -face.size * 0.024
                    transform: Scale {
                        origin.x: numeral.ink.x + numeral.ink.width / 2
                        xScale: face.size * numeral.modelData[3] / numeral.ink.width
                    }

                    TextMetrics {
                        id: numeralInk

                        font: numeral.font
                        text: numeral.text
                    }
                }
            }

            // day: Google cuts a window out of the dial at 3 o'clock over a chip of the numbers'
            // color, 0.198 x 0.132 of the dial with its middle 0.346 right of center; the date in it
            // is 0.057 of the dial tall, centered by its ink
            Rectangle {
                visible: face.kind === "day"
                x: face.size * 0.846 - width / 2
                y: (face.size - height) / 2
                width: face.size * 0.198
                height: face.size * 0.132
                radius: face.size * 0.044
                color: root.tone.number

                MText {
                    id: dayText

                    x: (parent.width - dayInk.tightBoundingRect.width) / 2 - dayInk.tightBoundingRect.x
                    y: parent.height / 2 - baselineOffset + font.pixelSize * root.capEm / 2
                    text: root.now.getDate()
                    color: root.tone.day
                    font.pixelSize: face.size * 0.057 / root.capEm
                    font.features: ({
                            "tnum": 1
                        })

                    TextMetrics {
                        id: dayInk

                        font: dayText.font
                        text: dayText.text
                    }
                }
            }

            // scallop: Google's broad hands, 0.084 of the dial wide, tips 0.247 (hour) and 0.342
            // (minute) of it from the middle. The rest: the hour hand 0.078 wide from 0.03 behind
            // the middle to 0.31 out (day: an outline 0.094 wide, its line 0.017, to 0.29), the
            // minute hand 0.021 wide to 0.453
            Hand {
                dial: face.size
                width: face.size * (face.scallop ? 0.0842 : face.kind === "day" ? 0.0944 : 0.0778)
                length: face.scallop ? face.size * 0.2895 : face.size * (face.kind === "day" ? 0.2899 + 0.0399 : 0.3103 + 0.0303)
                tail: face.scallop ? width / 2 : face.size * (face.kind === "day" ? 0.0399 : 0.0303)
                angle: face.hourAngle
                color: face.kind === "day" ? "transparent" : root.tone.hour
                border.width: face.kind === "day" ? face.size * 0.0167 : 0
                border.color: root.tone.hour
            }
            Hand {
                dial: face.size
                width: face.size * (face.scallop ? 0.0842 : 0.021)
                length: face.size * (face.scallop ? 0.3842 : 0.4533 + 0.0083)
                tail: face.scallop ? width / 2 : face.size * 0.0083
                angle: face.minuteAngle
                color: root.tone.minute
            }

            // seconds: the scallop's dot, 0.095 of the dial wide with its middle a tenth of the dial
            // in from the rim; the rest a hairline 0.0054 wide out to 0.456, over a dot 0.035 wide
            Item {
                visible: root.seconds
                anchors.fill: parent
                rotation: root.secondShown

                Rectangle {
                    visible: face.scallop
                    x: (face.size - width) / 2
                    y: face.size * 0.1 - width / 2
                    width: face.size * 0.0947
                    height: width
                    radius: width / 2
                    color: root.tone.second
                }
                Rectangle {
                    visible: !face.scallop
                    x: (face.size - width) / 2
                    y: face.size * (0.5 - 0.4564)
                    width: face.size * 0.0054
                    height: face.size * 0.4564
                    radius: width / 2
                    antialiasing: true
                    color: root.tone.second
                }
                Rectangle {
                    visible: !face.scallop
                    anchors.centerIn: parent
                    width: face.size * 0.0346
                    height: width
                    radius: width / 2
                    color: root.tone.second
                }
            }
        }
    }

    // minimal round dial with hour dots and thin hands
    Component {
        id: dotsC

        Item {
            id: dial

            readonly property real size: 240

            implicitWidth: size
            implicitHeight: size

            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: root.look.card
                border.width: 2
                border.color: Colors.alpha(Colors.outlineVariant, 0.8)
            }

            Repeater {
                model: 12

                Rectangle {
                    required property int index
                    readonly property bool major: index % 3 === 0
                    readonly property real a: index * Math.PI / 6

                    width: major ? 10 : 6
                    height: width
                    radius: width / 2
                    x: dial.size / 2 + Math.sin(a) * dial.size * 0.4 - width / 2
                    y: dial.size / 2 - Math.cos(a) * dial.size * 0.4 - height / 2
                    color: major ? root.look.accent : Colors.outline
                }
            }

            Hand {
                dial: dial.size
                length: dial.size * 0.24
                width: 8
                color: root.look.accent
                angle: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
            }
            Hand {
                dial: dial.size
                length: dial.size * 0.34
                width: 6
                color: Colors.surfaceContent
                angle: root.now.getMinutes() * 6
            }
            Hand {
                visible: root.seconds
                dial: dial.size
                length: dial.size * 0.38
                width: 2
                color: Colors.tertiary
                angle: root.secondShown
            }

            Rectangle {
                anchors.centerIn: parent
                width: 10
                height: 10
                radius: 5
                color: Colors.tertiary
            }
        }
    }
}
