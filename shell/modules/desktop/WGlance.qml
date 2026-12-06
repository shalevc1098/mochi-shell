import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Pixel's "At a glance" on one line: the date and the weather, or, when an event is on or starts
// within two hours, the event and how soon.
Row {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }
    readonly property var event: Agenda.upcoming(Time.now.getTime(), 2)

    spacing: Style.gapLg

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.gapSm

        Icon {
            visible: parent.parent.event !== null
            anchors.verticalCenter: parent.verticalCenter
            icon: "event"
            size: 30
            fill: 1
            color: root.look.accent
        }
        RollText {
            anchors.verticalCenter: parent.verticalCenter
            // a long event title ends in "..." like Pixel's, instead of stretching across the screen
            width: Math.min(implicitWidth, 560)
            text: parent.parent.event ? parent.parent.event.title : Time.format("dddd, MMM d")
            color: Colors.surfaceContent
            font.pixelSize: 30
            font.weight: Font.Medium
        }
        RollText {
            visible: parent.parent.event !== null
            anchors.verticalCenter: parent.verticalCenter
            text: parent.parent.event ? Agenda.relative(parent.parent.event, Time.now.getTime()) : ""
            color: root.look.accent
            font.pixelSize: 30
            font.weight: Font.Medium
        }
    }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        visible: Config.weather.enabled && Weather.ready
        spacing: Style.gapXs

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Weather.icon
            size: 32
            fill: 1
            color: root.look.accent
        }
        RollText {
            anchors.verticalCenter: parent.verticalCenter
            text: `${Math.round(Weather.temp)}${Weather.unit}`
            color: Colors.surfaceContent
            font.pixelSize: 30
            font.weight: Font.Medium
        }
    }
}
