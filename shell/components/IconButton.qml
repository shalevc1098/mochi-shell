import QtQuick
import qs.theme

// Round icon button. Squishes on press and springs back; when toggled it morphs into a
// rounded square and fills its icon (Material 3 Expressive shape morph).
Rectangle {
    id: root

    property string icon
    property bool toggled: false
    property string variant: "standard" // standard | tonal | filled
    // the filled / toggled colors: the theme's primary, or a player's cover colors
    property color accent: Colors.primary
    property color accentContent: Colors.primaryContent
    property real size: 36
    property real iconSize: Math.round(size * 0.55)
    property bool morph: true
    property alias hovered: area.containsMouse
    property alias pressed: area.pressed
    // crisp style: hovering fills the button with the hover color instead of a faint overlay;
    // off for buttons whose color means something (a player's cover colors), which keep it
    property bool solidHover: Colors.crisp
    readonly property bool hot: solidHover && area.containsMouse && enabled && !toggled

    property color baseColor: {
        if (hot)
            return Colors.hover;
        if (toggled)
            return accent;
        if (variant === "filled")
            return accent;
        if (variant === "tonal")
            return Colors.soft;
        return Colors.alpha(accent, 0);
    }
    // the icon's resting color (may be overridden); hovering always switches to hoverContent so the
    // icon stays readable on the solid hover fill
    property color contentColor: {
        if (toggled || variant === "filled")
            return accentContent;
        if (variant === "tonal")
            return Colors.softContent;
        return Colors.surfaceVariantContent;
    }

    readonly property color drawColor: hot ? Colors.hoverContent : contentColor

    // disabled looks it (Material's dimmed state); buttons that set their own opacity keep theirs
    opacity: enabled ? 1 : 0.4

    signal clicked
    signal rightClicked
    signal middleClicked

    implicitWidth: size
    implicitHeight: size
    radius: toggled && morph ? Math.min(height / 2, Style.radiusMd * 0.8) : height / 2
    color: baseColor
    border.width: variant === "tonal" && !toggled && !hot ? Colors.lineWidth : 0
    border.color: Colors.line
    scale: area.held ? 0.86 : 1

    Icon {
        // the squish is for the button's shape: the icon stays at full size, since anything drawn
        // scaled (smaller or bigger) looks blurry
        scale: 1 / root.scale
        anchors.centerIn: parent
        icon: root.icon
        size: root.iconSize
        color: root.drawColor
        fill: root.toggled ? 1 : 0
    }

    StateLayer {
        id: area

        color: root.drawColor
        hoverOpacity: root.solidHover ? 0 : 0.08
        enabled: root.enabled
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked();
            else if (mouse.button === Qt.MiddleButton)
                root.middleClicked();
            else
                root.clicked();
        }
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
