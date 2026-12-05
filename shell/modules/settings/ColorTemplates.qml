pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.theme
import qs.components

// Editor for `theme.templates`: your own files filled in with the shell's colors
// (services/AppColors.qml does the filling).
Column {
    id: root

    function list(): var {
        return (Config.theme.templates ?? []).map(t => Object.assign({}, t));
    }
    function update(i: int, key: string, value: string): void {
        const l = list();
        l[i][key] = value;
        Config.theme.templates = l;
    }

    width: parent?.width ?? 400
    spacing: Style.gapSm

    MText {
        width: parent.width
        text: "{{primary}}, {{on_primary}}, {{surface_container}}... (any color role), {{color0}} to {{color15}} (terminal colors) and {{mode}} are filled in; add .strip for no #, .rgb for \"r, g, b\". Rewritten whenever the colors change, and the \"colors\" hook runs after."
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textXs
        wrapMode: Text.Wrap
    }

    // keyed by position: committing a field replaces the whole list, and a plain array model
    // rebuilt every row (the field you had just clicked into lost focus)
    Repeater {
        model: ScriptModel {
            values: (Config.theme.templates ?? []).map((t, i) => i)
        }

        Row {
            id: entry

            required property int index
            readonly property real field: (width - remove.width - spacing * 2) / 2

            width: root.width
            spacing: Style.gapSm

            TextSetting {
                width: entry.field
                value: Config.theme.templates?.[entry.index]?.input ?? ""
                placeholder: "Template, e.g. ~/.config/app/colors.tmpl"
                onCommitted: v => root.update(entry.index, "input", v.trim())
            }

            TextSetting {
                width: entry.field
                value: Config.theme.templates?.[entry.index]?.output ?? ""
                placeholder: "Write to, e.g. ~/.config/app/colors.conf"
                onCommitted: v => root.update(entry.index, "output", v.trim())
            }

            IconButton {
                id: remove

                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: "delete"
                onClicked: {
                    const l = root.list();
                    l.splice(entry.index, 1);
                    Config.theme.templates = l;
                }
            }
        }
    }

    MButton {
        text: "Add template"
        icon: "add"
        variant: "tonal"
        buttonHeight: 32
        onClicked: Config.theme.templates = [...root.list(), {
                input: "",
                output: ""
            }]
    }
}
