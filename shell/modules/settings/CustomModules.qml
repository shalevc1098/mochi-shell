pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.theme
import qs.components

// Editor for `bar.custom`: your own bar modules made of an icon, text and shell commands.
Column {
    id: root

    readonly property bool isSettingRow: true
    readonly property var keys: ["bar.custom"]
    readonly property var used: [...Config.bar.left, ...Config.bar.center, ...Config.bar.right]

    function list(): var {
        return (Config.bar.custom ?? []).map(c => Object.assign({}, c));
    }
    function update(i: int, key: string, value: var): void {
        const l = list();
        l[i][key] = value;
        Config.bar.custom = l;
    }
    function add(): void {
        const l = list();
        l.push({
            name: `Custom ${l.length + 1}`,
            icon: "terminal",
            text: "",
            command: "",
            rightCommand: "",
            middleCommand: "",
            scrollUpCommand: "",
            scrollDownCommand: "",
            textCommand: "",
            interval: 5
        });
        Config.bar.custom = l;
    }
    // a module's id once number `gone` is removed ("" for that one); "custom:3#2" is a second copy
    function renumbered(id: string, gone: int): string {
        const m = /^custom:(\d+)(.*)$/.exec(id);
        if (!m || Number(m[1]) < gone)
            return id;
        return Number(m[1]) === gone ? "" : `custom:${Number(m[1]) - 1}${m[2]}`;
    }
    // removing one shifts the ones after it, so their places on the bar (the monitors' own bars
    // too) and their settings are renumbered with them
    function remove(i: int): void {
        const l = list();
        l.splice(i, 1);
        const sections = ["left", "center", "right"];
        const fixed = items => Array.from(items).map(id => renumbered(id, i)).filter(id => id !== "");
        for (const section of sections)
            Config.bar[section] = fixed(Config.bar[section]);
        const monitors = JSON.parse(JSON.stringify(Config.bar.monitors ?? {}));
        for (const name in monitors)
            for (const section of sections)
                if (monitors[name][section])
                    monitors[name][section] = fixed(monitors[name][section]);
        Config.bar.monitors = monitors;
        const widgets = {};
        for (const id in Config.bar.widgets ?? {})
            if (renumbered(id, i) !== "")
                widgets[renumbered(id, i)] = Config.bar.widgets[id];
        Config.bar.widgets = widgets;
        Config.bar.custom = l;
    }

    width: parent?.width ?? 400
    spacing: Style.gapSm

    component Field: Column {
        id: field

        required property var editor
        required property int idx
        required property string key
        required property string label
        property string placeholder: ""

        width: parent.width
        spacing: 4

        MText {
            text: field.label
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textXs
        }

        TextSetting {
            width: parent.width
            value: String(Config.bar.custom?.[field.idx]?.[field.key] ?? "")
            placeholder: field.placeholder ? `e.g. ${field.placeholder}` : ""
            onCommitted: v => field.editor.update(field.idx, field.key, field.key === "interval" ? Math.max(1, Number(v) || 5) : v)
        }
    }

    MText {
        width: parent.width
        text: "Your own modules: an icon and/or text, plus shell commands for clicks and scrolling. \"Show output of\" runs a command every few seconds and shows its first line."
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textXs
        wrapMode: Text.Wrap
    }

    // keyed by position: committing a field replaces the whole list, and a plain array model
    // rebuilt every card (the field you had just clicked into lost focus)
    Repeater {
        model: ScriptModel {
            values: (Config.bar.custom ?? []).map((m, i) => i)
        }

        Rectangle {
            id: card

            required property int index
            readonly property bool onBar: root.used.some(id => id.split("#")[0] === `custom:${index}`)

            width: root.width
            height: body.height + Style.gapMd * 2
            radius: Style.radiusLg
            color: "transparent"
            border.width: 1
            border.color: Colors.outlineVariant

            Column {
                id: body

                x: Style.gapMd
                y: Style.gapMd
                width: parent.width - Style.gapMd * 2
                spacing: Style.gapSm

                Item {
                    width: parent.width
                    height: 36

                    Icon {
                        id: preview

                        anchors.verticalCenter: parent.verticalCenter
                        icon: Config.bar.custom?.[card.index]?.icon || "extension"
                        size: 22
                        color: Colors.primary
                    }

                    MText {
                        anchors.left: preview.right
                        anchors.leftMargin: Style.gapSm
                        anchors.right: actions.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: Config.bar.custom?.[card.index]?.name || `Custom ${card.index + 1}`
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }

                    Row {
                        id: actions

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Style.gapXs

                        MButton {
                            visible: !card.onBar
                            text: "Add to bar"
                            icon: "add"
                            variant: "tonal"
                            buttonHeight: 32
                            onClicked: Config.bar.right = [`custom:${card.index}`, ...Config.bar.right]
                        }
                        IconButton {
                            size: 32
                            icon: "delete"
                            onClicked: root.remove(card.index)
                        }
                    }
                }

                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: Style.gapSm
                    rowSpacing: Style.gapSm

                    readonly property real cell: (width - columnSpacing) / 2

                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "name"
                        label: "Name"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "icon"
                        label: "Icon (Material Symbols name)"
                        placeholder: "terminal"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "command"
                        label: "Click runs"
                        placeholder: "kitty"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "text"
                        label: "Text"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "rightCommand"
                        label: "Right click runs"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "middleCommand"
                        label: "Middle click runs"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "scrollUpCommand"
                        label: "Scroll up runs"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "scrollDownCommand"
                        label: "Scroll down runs"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "textCommand"
                        label: "Show output of"
                        placeholder: "date +%H:%M"
                    }
                    Field {
                        width: parent.cell
                        editor: root
                        idx: card.index
                        key: "interval"
                        label: "Every (seconds)"
                        placeholder: "5"
                    }
                }
            }
        }
    }

    MButton {
        text: "Add custom module"
        icon: "add"
        variant: "tonal"
        onClicked: root.add()
    }
}
