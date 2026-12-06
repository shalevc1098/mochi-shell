import QtQuick
import qs.services
import qs.theme
import qs.components

// Days until (or since) a date.
WCard {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }

    color: root.look.card

    readonly property date target: new Date(`${widget.date || "2027-01-01"}T00:00:00`)
    readonly property int days: {
        const today = Time.now;
        const start = new Date(today.getFullYear(), today.getMonth(), today.getDate());
        return Math.round((target - start) / 86400000);
    }

    RollText {
        text: isNaN(root.days) ? "?" : root.days === 0 ? "Today" : String(Math.abs(root.days))
        color: root.look.accent
        font.pixelSize: 72
        font.weight: Font.Black
        font.features: ({
                "tnum": 1
            })
    }
    MText {
        width: Math.max(200, implicitWidth)
        text: isNaN(root.days) ? "Set a date in settings (yyyy-mm-dd)" : root.days === 0 ? (root.widget.title || "") : root.days > 0 ? `${root.days === 1 ? "day" : "days"} until ${root.widget.title || "the day"}` : `${root.days === -1 ? "day" : "days"} since ${root.widget.title || "the day"}`
        color: Colors.surfaceContent
        font.pixelSize: Style.textLg
        font.weight: Font.Medium
    }
    MText {
        visible: !isNaN(root.days)
        text: Qt.formatDate(root.target, "dddd, d MMMM yyyy")
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
    }
}
