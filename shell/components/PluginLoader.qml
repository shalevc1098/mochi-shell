import QtQuick

// Loads a plugin's QML file (services/Plugins.qml) and keeps it showing. The `properties` named
// in `initial` are set as it's created (a plugin must declare those, and may make them
// required); the rest only if it declares them. All follow their changes. A file that doesn't
// load leaves `item` null and says why in `error`.
Item {
    id: root

    property string source: ""
    property var properties: ({})
    property var initial: []
    property Item item: null
    property string error: ""

    implicitWidth: item?.implicitWidth ?? 0
    implicitHeight: item?.implicitHeight ?? 0

    // the new one replaces the old in one step (going through nothing in between flickered)
    function swap(o: Item): void {
        const old = item;
        item = o;
        old?.destroy();
    }

    function load(): void {
        error = "";
        if (!source) {
            swap(null);
            return;
        }
        const c = Qt.createComponent(source);
        if (c.status === Component.Error) {
            swap(null);
            // the first line is enough for a tooltip; the log has the rest
            // "file:///…/Bar.qml?v=3:23:9: Cannot …" -> "Bar.qml:23:9: Cannot …"
            const why = c.errorString().trim().replace(/\?v=\d+/g, "");
            error = why.split("\n")[0].replace(/^file:\/\/.*\/([^/]+:\d+)/, "$1");
            console.warn(`[mochi] plugin: ${why}`);
            return;
        }
        const props = {};
        for (const k of initial)
            props[k] = properties[k];
        const o = c.createObject(root, props);
        if (!o) {
            swap(null);
            error = "It couldn't start (see the log)";
            return;
        }
        for (const k in properties)
            if (!initial.includes(k) && k in o)
                o[k] = properties[k];
        swap(o);
    }

    // whatever the plugin declares of `properties` follows them
    onPropertiesChanged: {
        if (!item)
            return;
        for (const k in properties)
            if (k in item && item[k] !== properties[k])
                item[k] = properties[k];
    }
    onSourceChanged: Qt.callLater(load)
    Component.onCompleted: Qt.callLater(load)
    Component.onDestruction: item?.destroy()
}
