import QtQuick
import qs.config
import qs.theme
import qs.components

// A sticky note.
Rectangle {
    required property var widget

    implicitWidth: Config.desktop.noteWidth
    implicitHeight: Math.max(120, note.implicitHeight + Style.gapXl * 2)
    radius: Style.radiusXl
    color: Colors.tertiaryContainer

    Icon {
        x: parent.width - width - Style.gapMd
        y: Style.gapMd
        icon: "push_pin"
        size: 20
        fill: 1
        color: Colors.tertiaryContainerContent
        opacity: 0.6
    }

    MText {
        id: note

        x: Style.gapXl
        y: Style.gapXl
        width: parent.width - Style.gapXl * 2 - 20
        text: parent.widget.text ?? ""
        wrapMode: Text.Wrap
        color: Colors.tertiaryContainerContent
        font.pixelSize: 18
        font.weight: Font.Medium
        lineHeight: 1.1
    }
}
