pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Clock faces after Google's Clock widgets and Pixel lock screen clocks. Text faces: stacked |
// digital | metro | words, on a tinted card ("solid") or right on the wallpaper. Dials: analog
// (Google's "scallop") | numeral | day | clover, and dots (a minimal dial of mochi's own).
Item {
    id: root

    required property var widget
    readonly property string style: widget.style ?? "stacked"
    readonly property bool dial: Desktop.dialStyles.includes(style)
    readonly property bool solid: Desktop.solid(widget)
    readonly property real pad: solid ? 28 : 0
    // on unless turned off (`seconds: false`). The seconds snap from mark to mark once a second,
    // like Google's widgets: one frame per second
    readonly property bool seconds: dial && widget.seconds !== false
    readonly property real secondShown: now.getSeconds() * 6
    readonly property date now: clock.date
    readonly property string hh: Config.clock.use24h ? Qt.formatTime(now, "HH") : Qt.formatTime(now, "h AP").split(" ")[0].padStart(2, "0")
    readonly property string mm: Qt.formatTime(now, "mm")

    implicitWidth: (loader.item?.implicitWidth ?? 0) + pad * 2
    implicitHeight: (loader.item?.implicitHeight ?? 0) + pad * 2

    SystemClock {
        id: clock

        precision: root.seconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Rectangle {
        visible: root.solid
        anchors.fill: parent
        radius: Style.radiusXl * 1.2
        color: Colors.widget
    }

    Loader {
        id: loader

        x: root.pad
        y: root.pad
        sourceComponent: {
            switch (root.style) {
            case "digital":
                return digital;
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
                return stacked;
            }
        }
    }

    // Pixel "stacked": chunky hours over minutes, two accent colors
    Component {
        id: stacked

        Column {
            spacing: -34

            RollText {
                text: root.hh
                color: Colors.primary
                font.pixelSize: 132
                font.weight: Font.Black
                font.features: ({
                        "tnum": 1
                    })
            }
            RollText {
                text: root.mm
                color: Colors.tertiary
                font.pixelSize: 132
                font.weight: Font.Black
                font.features: ({
                        "tnum": 1
                    })
            }
        }
    }

    Component {
        id: digital

        Column {
            spacing: -4

            RollText {
                text: Config.clock.use24h ? Qt.formatTime(root.now, "HH:mm") : Qt.formatTime(root.now, "h:mm")
                color: Colors.primary
                font.pixelSize: 96
                font.weight: Font.DemiBold
                font.features: ({
                        "tnum": 1
                    })
            }
            RollText {
                x: 4
                text: Qt.formatDate(root.now, "ddd, d MMM")
                color: Colors.surfaceContent
                font.pixelSize: 24
                font.weight: Font.Medium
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
                    color: index === 0 ? Colors.primary : Colors.secondary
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
            text: phrase.map(([w, key]) => key ? `<font color="${Colors.primary}">${w}</font>` : `<font color="${Colors.alpha(Colors.surfaceContent, 0.75)}">${w}</font>`).join(" ")
        }
    }

    // a hand that pivots on the dial's center (its rounded tail sits on the pivot). Hands snap to
    // each new angle like Google's, no animation.
    component Hand: Rectangle {
        id: hand

        required property real dial
        required property real length
        property real angle: 0

        x: (dial - width) / 2
        y: dial / 2 - length + width / 2
        height: length
        radius: width / 2
        antialiasing: true
        transform: Rotation {
            origin.x: hand.width / 2
            origin.y: hand.length - hand.width / 2
            angle: hand.angle
        }
    }

    // Google Clock's four analog widgets, each with a ticking (gliding) seconds marker:
    // analog = "scallop": the 12-lobe cookie, a seconds dot riding the rim and the weekday and
    //   date circling opposite it
    // numeral: a round face with big 12 / 3 / 6 / 9
    // day: a date window at 3 o'clock and an outlined hour hand
    // clover: four leaves in an X
    Component {
        id: dialC

        Item {
            id: face

            readonly property string kind: root.style
            readonly property real size: 260
            readonly property real hourAngle: (root.now.getHours() % 12 + root.now.getMinutes() / 60) * 30
            readonly property real minuteAngle: root.now.getMinutes() * 6
            // per face: fill, hour hand, minute hand, seconds, and what's drawn on the face
            readonly property var look: ({
                    analog: [Colors.primaryContainer, Colors.primary, Colors.tertiary, Colors.secondary, Colors.primaryContainerContent],
                    numeral: [Colors.secondaryContainer, Colors.primary, Colors.secondaryContainerContent, Colors.tertiary, Colors.secondaryContainerContent],
                    day: [Colors.widget, Colors.primary, Colors.primary, Colors.tertiary, Colors.surfaceVariantContent],
                    clover: [Colors.tertiaryContainer, Colors.tertiary, Colors.tertiaryContainerContent, Colors.primary, Colors.tertiaryContainerContent]
                })[kind] ?? []
            readonly property bool dotSeconds: kind === "analog" || kind === "clover"

            implicitWidth: size
            implicitHeight: size

            MShape {
                visible: face.kind === "analog" || face.kind === "clover"
                anchors.fill: parent
                shape: face.kind === "clover" ? "clover" : "scallop"
                color: face.look[0]
            }
            Rectangle {
                visible: face.kind === "numeral" || face.kind === "day"
                anchors.fill: parent
                radius: width / 2
                color: face.look[0]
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
                readonly property real tracking: 1.5
                readonly property string label: Qt.formatDate(root.now, "ddd d").toUpperCase()
                readonly property real total: metrics.advanceWidth(label) + (label.length - 1) * tracking

                visible: face.kind === "analog" && root.widget.date === true
                anchors.fill: parent

                FontMetrics {
                    id: metrics

                    font.family: Style.font
                    font.pixelSize: 15
                    font.weight: Font.Bold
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
                        color: face.look[4]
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

            // numeral: 12 / 3 / 6 / 9
            Repeater {
                model: face.kind === "numeral" ? [12, 3, 6, 9] : []

                MText {
                    required property int modelData
                    required property int index
                    readonly property real a: index * Math.PI / 2

                    x: face.size / 2 + Math.sin(a) * face.size * 0.36 - width / 2
                    y: face.size / 2 - Math.cos(a) * face.size * 0.36 - height / 2
                    text: modelData
                    color: face.look[4]
                    font.pixelSize: 46
                    font.weight: Font.Black
                    font.features: ({
                            "tnum": 1
                        })
                }
            }

            // day: hour ticks and the date window at 3 o'clock
            Repeater {
                model: face.kind === "day" ? 12 : 0

                Rectangle {
                    id: tick

                    required property int index

                    visible: index !== 3
                    x: (face.size - width) / 2
                    y: face.size * 0.06
                    width: index % 3 === 0 ? 6 : 4
                    height: index % 3 === 0 ? 18 : 10
                    radius: width / 2
                    color: face.look[4]
                    opacity: index % 3 === 0 ? 0.9 : 0.5
                    antialiasing: true
                    transform: Rotation {
                        origin.x: tick.width / 2
                        origin.y: face.size * 0.44
                        angle: tick.index * 30
                    }
                }
            }
            Rectangle {
                visible: face.kind === "day"
                x: face.size * 0.78 - width / 2
                y: (face.size - height) / 2
                width: 46
                height: 34
                radius: 10
                color: Colors.primaryContainer

                MText {
                    anchors.centerIn: parent
                    text: root.now.getDate()
                    color: Colors.primaryContainerContent
                    font.pixelSize: 20
                    font.weight: Font.Bold
                    font.features: ({
                            "tnum": 1
                        })
                }
            }

            Hand {
                dial: face.size
                length: face.size * (face.kind === "analog" ? 0.27 : 0.25)
                width: face.kind === "analog" ? 22 : face.kind === "day" ? 20 : 16
                angle: face.hourAngle
                // day: just the outline
                color: face.kind === "day" ? "transparent" : face.look[1]
                border.width: face.kind === "day" ? 4 : 0
                border.color: face.look[1]
            }
            Hand {
                dial: face.size
                length: face.size * (face.kind === "clover" ? 0.31 : 0.38)
                width: face.kind === "analog" ? 14 : 10
                angle: face.minuteAngle
                color: face.look[2]
            }

            // seconds: a dot riding the rim (scallop, clover) or a thin hand
            Item {
                visible: root.seconds && face.dotSeconds
                anchors.fill: parent
                rotation: root.secondShown

                Rectangle {
                    x: (face.size - width) / 2
                    y: face.size * (face.kind === "clover" ? 0.22 : 0.07)
                    width: 14
                    height: 14
                    radius: 7
                    color: face.look[3]
                }
            }
            Hand {
                visible: root.seconds && !face.dotSeconds
                dial: face.size
                length: face.size * 0.42
                width: 3
                color: face.look[3]
                angle: root.secondShown
            }

            Rectangle {
                anchors.centerIn: parent
                width: 14
                height: 14
                radius: 7
                color: face.look[0]
                border.width: 4
                border.color: face.dotSeconds ? face.look[1] : face.look[3]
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
                color: Colors.alpha(Colors.surfaceContainer, 0.85)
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
                    color: major ? Colors.primary : Colors.outline
                }
            }

            Hand {
                dial: dial.size
                length: dial.size * 0.24
                width: 8
                color: Colors.primary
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
