import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// A plugin's bar widget ("plugin:<folder>", see services/Plugins.qml). One that doesn't load
// shows as a small warning chip that says why when hovered.
Item {
    id: root

    required property var bar
    required property string pluginId
    property string widgetId: ""
    readonly property var plugin: Plugins.find(pluginId)
    // (not `broken.visible`: that's false while this is hidden, so it would never show)
    readonly property bool failed: !host.item && widgetId !== "" && (host.error !== "" || (Plugins.ready && !plugin?.bar))

    implicitWidth: host.item ? host.implicitWidth : failed ? broken.implicitWidth : 0
    implicitHeight: bar.chipHeight

    PluginLoader {
        id: host

        anchors.verticalCenter: parent.verticalCenter
        // waits for the widget id (the bar sets it right after creating this)
        source: root.widgetId !== "" ? Plugins.url(root.pluginId, "bar") : ""
        initial: ["bar", "widgetId"]
        properties: ({
                bar: root.bar,
                widgetId: root.widgetId,
                plugin: root.plugin,
                options: Config.bar.widgets?.[root.widgetId] ?? ({})
            })
    }

    Chip {
        id: broken

        visible: root.failed
        bar: root.bar
        widgetId: root.widgetId
        anchors.verticalCenter: parent.verticalCenter
        tip: !root.plugin ? `No plugin "${root.pluginId}" in ${Plugins.dir}` : root.plugin.error ? root.plugin.error : !root.plugin.bar ? `${root.plugin.name} has no bar widget` : `${root.plugin.name}: ${host.error}`

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: "extension_off"
            size: root.bar.iconSize
            color: Colors.error
        }
    }
}
