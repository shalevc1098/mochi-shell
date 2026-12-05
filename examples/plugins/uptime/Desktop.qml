import QtQuick
import qs.theme
import qs.components
import qs.modules.desktop

// A mochi plugin's desktop widget, on the same card as mochi's own. mochi hands it:
//   widget   its settings (desktop.widgets: the plugin.json "options" plus its place and size)
//   editing  true while widgets are being arranged
//   plugin   its plugin.json, plus `dir`
// Set `shown: false` to hide it while it has nothing to show.
WCard {
    id: root

    property var widget: ({})
    property var plugin
    property bool editing: false

    Uptime {
        id: uptime
    }

    MText {
        text: root.widget.label || "Up for"
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textLg
    }
    MText {
        text: uptime.format(root.widget.long === true)
        color: Colors.primary
        font.pixelSize: 40
        font.weight: Font.Bold
    }
}
