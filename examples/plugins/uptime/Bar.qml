import QtQuick
import qs.theme
import qs.components
import qs.modules.bar

// A mochi plugin's bar widget. It's built on the bar's own Chip, so it looks and moves like the
// others and its clicks and scrolls can be set in Settings > Layout. mochi hands it:
//   bar       the bar (bar.iconSize, bar.textSmall, bar.toggle(panel, item), bar.opt(...))
//   widgetId  its id on the bar ("plugin:uptime", or "plugin:uptime#2" for a second one)
//   plugin    its plugin.json, plus `dir`
//   options   its settings (the "options" in plugin.json, set in Settings > Layout)
Chip {
    id: root

    property var plugin
    property var options: ({})

    tip: `On for ${uptime.format(true)}`
    onClicked: bar.toggle("system", root)

    Uptime {
        id: uptime
    }

    Row {
        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: root.plugin?.icon ?? "timer"
            size: root.bar.iconSize
            color: Colors.surfaceVariantContent
        }
        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: `${root.options.label || "Up"} ${uptime.format(root.options.long === true)}`
            font.pixelSize: root.bar.textSmall
        }
    }
}
