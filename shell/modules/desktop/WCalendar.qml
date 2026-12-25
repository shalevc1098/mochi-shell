pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.theme
import qs.components

// This month, today in a filled circle.
WCard {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }

    color: root.look.card

    // changes once a day: following Time.now itself remade every day cell on each tick (every
    // second with a clock that shows them)
    readonly property string dayKey: Qt.formatDate(Time.now, "yyyy-MM-dd")
    readonly property date today: new Date(`${dayKey}T12:00:00`)
    readonly property int weekStart: Qt.locale().firstDayOfWeek % 7
    readonly property var days: {
        const first = new Date(today.getFullYear(), today.getMonth(), 1);
        const offset = (first.getDay() - weekStart + 7) % 7;
        const out = [];
        for (let i = 0; i < 42; i++)
            out.push(new Date(today.getFullYear(), today.getMonth(), 1 - offset + i));
        // drop a trailing week that's entirely next month
        return out[35].getMonth() !== today.getMonth() ? out.slice(0, 35) : out;
    }

    MText {
        text: Qt.formatDate(root.today, "MMMM yyyy")
        color: root.look.accent
        font.pixelSize: Style.textXl
        font.weight: Font.DemiBold
    }

    Grid {
        columns: 7
        columnSpacing: 2
        rowSpacing: 2

        Repeater {
            model: 7

            MText {
                required property int index

                width: 40
                horizontalAlignment: Text.AlignHCenter
                text: Qt.locale().dayName((root.weekStart + index) % 7, 1).slice(0, 2)
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
                font.weight: Font.Medium
            }
        }

        Repeater {
            model: root.days

            Rectangle {
                id: day

                required property date modelData
                readonly property bool isToday: modelData.toDateString() === root.today.toDateString()
                readonly property bool inMonth: modelData.getMonth() === root.today.getMonth()

                width: 40
                height: 36
                radius: height / 2
                color: isToday ? root.look.accent : "transparent"

                MText {
                    anchors.centerIn: parent
                    text: day.modelData.getDate()
                    color: day.isToday ? root.look.accentContent : day.inMonth ? Colors.surfaceContent : Colors.outline
                    font.pixelSize: Style.textMd
                    font.weight: day.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }
}
