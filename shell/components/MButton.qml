import QtQuick
import qs.theme

// Text button with optional icon. variant: filled | tonal | text | outlined
Rectangle {
    id: root

    property string text
    property string icon
    property string variant: "tonal"
    property real buttonHeight: 36

    readonly property bool hot: Colors.crisp && area.containsMouse
    readonly property color contentColor: hot ? Colors.hoverContent : variant === "filled" ? Colors.primaryContent : variant === "tonal" ? Colors.softContent : Colors.primary

    signal clicked

    implicitHeight: buttonHeight
    implicitWidth: row.implicitWidth + (variant === "text" ? Style.gapMd : Style.gapLg) * 2
    radius: area.held ? Math.min(height / 2, Style.radiusSm) : height / 2
    color: hot ? Colors.hover : variant === "filled" ? Colors.primary : variant === "tonal" ? Colors.soft : Colors.alpha(Colors.primary, 0)
    border.width: hot ? 0 : variant === "outlined" ? 1 : variant === "tonal" ? Colors.lineWidth : 0
    border.color: variant === "outlined" ? Colors.outlineVariant : Colors.line
    scale: area.held ? 0.94 : 1

    IconLabel {
        id: row

        // the squish is for the button's shape: its label stays at full size (scaled text blurs)
        scale: 1 / root.scale
        anchors.centerIn: parent
        icon: root.icon
        iconSize: 18
        // a text button reads as a label; buttons with a shape keep their own gap
        gap: root.variant === "text" ? Style.labelGap : Style.inkGap
        text: root.text
        color: root.contentColor
        font.pixelSize: Style.textSm
        font.weight: Font.Medium
    }

    StateLayer {
        id: area

        color: root.contentColor
        hoverOpacity: Colors.crisp ? 0 : 0.08
        onClicked: root.clicked()
    }

    Behavior on scale {
        Anim {
            kind: "press"
        }
    }
    Behavior on radius {
        Anim {
            kind: "fast"
        }
    }
    Behavior on color {
        CAnim {}
    }
}
