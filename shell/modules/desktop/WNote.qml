import QtQuick
import qs.config
import qs.theme
import qs.components

// A sticky note.
Rectangle {
    id: root

    required property var widget
    // a sticky note's paper is the accent's container color (tertiary unless it picks another)
    readonly property Look look: Look {
        widget: root.widget
        fallback: "tertiary"
    }

    implicitWidth: Config.desktop.noteWidth
    implicitHeight: Math.max(120, note.implicitHeight + Style.gapXl * 2)
    radius: Style.radiusXl
    color: Colors.alpha(root.look.accentContainer, root.look.opacity)

    Icon {
        x: parent.width - width - Style.gapMd
        y: Style.gapMd
        icon: "push_pin"
        size: 20
        fill: 1
        color: root.look.accentContainerContent
        opacity: 0.6
    }

    MText {
        id: note

        x: Style.gapXl
        y: Style.gapXl
        width: parent.width - Style.gapXl * 2 - 20
        text: parent.widget.text ?? ""
        wrapMode: Text.Wrap
        color: root.look.accentContainerContent
        font.pixelSize: 18
        font.weight: Font.Medium
        lineHeight: 1.1
    }
}
