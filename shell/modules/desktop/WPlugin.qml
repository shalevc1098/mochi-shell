import QtQuick
import qs.services
import qs.theme
import qs.components

// A plugin's desktop widget (type "plugin:<folder>", see services/Plugins.qml). One that doesn't
// load shows a card that says why.
Item {
    id: root

    required property var widget
    property bool editing: false
    readonly property string pluginId: String(widget.type ?? "").slice(7)
    readonly property var plugin: Plugins.find(pluginId)
    readonly property bool failed: !host.item && (host.error !== "" || (Plugins.ready && !plugin?.desktop))
    // a plugin may hide itself while it has nothing to show
    readonly property bool shown: host.item ? (host.item.shown ?? true) : failed

    implicitWidth: host.item ? host.implicitWidth : failed ? card.implicitWidth : 0
    implicitHeight: host.item ? host.implicitHeight : failed ? card.implicitHeight : 0

    PluginLoader {
        id: host

        source: Plugins.url(root.pluginId, "desktop")
        initial: ["widget"]
        properties: ({
                widget: root.widget,
                editing: root.editing,
                plugin: root.plugin
            })
    }

    WCard {
        id: card

        visible: root.failed

        IconLabel {
            icon: "extension_off"
            iconSize: 22
            iconColor: Colors.error
            text: root.plugin?.name ?? root.pluginId
            font.weight: Font.Medium
        }
        MText {
            width: Math.min(implicitWidth, 320)
            wrapMode: Text.Wrap
            text: !root.plugin ? `No plugin "${root.pluginId}" in ${Plugins.dir}` : root.plugin.error ? root.plugin.error : !root.plugin.desktop ? "This plugin has no desktop widget" : host.error
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }
    }
}
