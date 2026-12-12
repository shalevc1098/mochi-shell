pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// What one bar widget's clicks and scrolls do (bar.widgets.<id>.actions). Each row shows the
// current choice; clicking it lists the choices: the widget's own behavior, nothing, any of
// Actions.list, or a command of your own.
Column {
    id: root

    required property string widgetId
    required property string title
    property string picking: "" // the trigger whose choices are open
    readonly property var triggers: [
        ["left", "Left click"],
        ["middle", "Middle click"],
        ["right", "Right click"],
        ["scrollUp", "Scroll up"],
        ["scrollDown", "Scroll down"]
    ]
    readonly property var actions: Config.bar.widgets?.[widgetId]?.actions ?? ({})
    readonly property var own: Config.bar.widgets?.[widgetId] ?? ({})
    readonly property string type: widgetId.split("#")[0]
    readonly property var plugin: type.startsWith("plugin:") ? Plugins.find(type.slice(7)) : null
    // widgets with their own click handling (not a chip): no click / scroll actions
    readonly property bool hasActions: !["workspaces", "window", "taskbar", "tray", "spacer", "separator"].includes(type)
    // what each kind of widget lets you choose about what it shows
    readonly property var optionDefs: {
        const iconOnly = [
            {
                key: "showValue",
                label: "Value",
                choices: [["", "Show"], [false, "Icon only"]]
            }
        ];
        // a plugin's, from its plugin.json
        if (plugin)
            return plugin.options.filter(o => o?.key);
        return {
            clock: [
                {
                    key: "timeFormat",
                    label: "Time format",
                    placeholder: "Same, or e.g. HH:mm:ss, h:mm AP"
                },
                {
                    key: "dateFormat",
                    label: "Date format",
                    placeholder: "Same, or e.g. ddd d MMM"
                },
                {
                    key: "showDate",
                    label: "Date",
                    choices: [["", "Same"], [true, "Show"], [false, "Hide"]]
                }
            ],
            cpu: iconOnly,
            memory: iconOnly,
            gpu: iconOnly,
            temperature: iconOnly,
            disk: iconOnly,
            weather: [
                {
                    key: "showTemp",
                    label: "Temperature",
                    choices: [["", "Show"], [false, "Icon only"]]
                }
            ],
            workspaces: [
                {
                    key: "style",
                    label: "Style",
                    choices: [["", "Same"], ["numbers", "Numbers"], ["dots", "Dots"], ["pills", "Pills"]]
                }
            ]
        }[type] ?? [];
    }

    // its own size and spacing, over the bar's (what each module has; the fallback is what it
    // uses now)
    readonly property var sizeDefs: {
        if (["spacer", "separator"].includes(type))
            return [];
        const iconOnly = ["caffeine", "clipboard", "power", "notes", "media", "nightlight", "theme", "powerprofile", "screenshot", "colorpicker", "wallpaper", "settings"].includes(type);
        const wide = ["clock", "weather", "status", "system"].includes(type);
        const pad = ({
                avatar: Config.bar.avatarPadding,
                window: Config.bar.windowPadding,
                tray: Config.bar.trayPadding,
                workspaces: -1
            })[type] ?? (iconOnly ? Config.bar.iconPadding : wide ? Config.bar.widePadding : Config.bar.modulePadding);
        const gap = ({
                clock: Config.bar.clockGap,
                status: Config.bar.status.gap,
                tray: Config.bar.trayGap,
                taskbar: Config.bar.taskbarGap,
                window: Config.bar.windowGap,
                media: Config.bar.mediaGap,
                visualizer: Config.bar.visualizer.gap,
                workspaces: -1
            })[type] ?? Config.bar.iconGap;
        return [
            {
                key: "padding",
                label: "Padding",
                fallback: pad,
                from: 0,
                to: 40,
                step: 1,
                suffix: "px"
            },
            {
                key: "gap",
                label: type === "clock" ? "Time to date" : ["status", "tray", "taskbar"].includes(type) ? "Between icons" : type === "visualizer" ? "Between bars" : "Icon to text",
                fallback: gap,
                from: 0,
                to: 32,
                step: 1,
                suffix: "px"
            },
            {
                key: "iconSize",
                label: "Icon size",
                fallback: type === "workspaces" ? -1 : Config.bar.iconSize,
                from: 8,
                to: 48,
                step: 1,
                suffix: "px"
            },
            {
                key: "textScale",
                label: "Text size",
                fallback: 1,
                from: 0.5,
                to: 2,
                step: 0.05,
                suffix: "×"
            }
        ].filter(d => d.fallback >= 0);
    }

    function choose(trigger: string, value: string): void {
        Config.setWidgetAction(widgetId, trigger, value);
        picking = "";
    }

    spacing: Style.gapXs

    MText {
        text: root.title
        font.weight: Font.DemiBold
        color: Colors.primary
        bottomPadding: Style.gapXs
    }

    // what it shows
    Repeater {
        model: root.optionDefs

        Item {
            id: optRow

            required property var modelData

            width: root.width
            height: modelData.choices ? 40 : field.height + 6

            MText {
                anchors.verticalCenter: parent.verticalCenter
                text: optRow.modelData.label
                color: Colors.surfaceVariantContent
            }

            Choice {
                visible: !!optRow.modelData.choices
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                value: root.own[optRow.modelData.key] ?? ""
                options: (optRow.modelData.choices ?? []).map(c => ({
                            value: c[0],
                            label: c[1]
                        }))
                onPicked: v => Config.setWidgetOption(root.widgetId, optRow.modelData.key, v)
            }

            TextSetting {
                id: field

                visible: !optRow.modelData.choices
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * 0.62
                value: root.own[optRow.modelData.key] ?? ""
                placeholder: optRow.modelData.placeholder ?? ""
                onCommitted: v => Config.setWidgetOption(root.widgetId, optRow.modelData.key, v.trim())
            }
        }
    }

    // size and spacing: the bar's unless set here
    Repeater {
        model: root.sizeDefs

        Item {
            id: sizeRow

            required property var modelData
            readonly property bool own: root.own[modelData.key] !== undefined

            width: root.width
            height: 40

            MText {
                id: sizeLabel

                anchors.verticalCenter: parent.verticalCenter
                text: sizeRow.modelData.label
                color: Colors.surfaceVariantContent
            }

            // set for this widget: back to the bar's
            IconButton {
                anchors.left: sizeLabel.right
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                visible: sizeRow.own
                size: 28
                icon: "undo"
                onClicked: Config.setWidgetOption(root.widgetId, sizeRow.modelData.key, undefined)
            }

            Stepper {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                value: sizeRow.own ? Number(root.own[sizeRow.modelData.key]) : sizeRow.modelData.fallback
                from: sizeRow.modelData.from
                to: sizeRow.modelData.to
                step: sizeRow.modelData.step
                decimals: sizeRow.modelData.step < 1 ? 2 : 0
                suffix: sizeRow.modelData.suffix
                onMoved: v => Config.setWidgetOption(root.widgetId, sizeRow.modelData.key, v)
            }
        }
    }

    MText {
        visible: !root.hasActions
        text: "This widget handles its own clicks"
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
    }

    Repeater {
        model: root.hasActions ? root.triggers : []

        Column {
            id: row

            required property var modelData
            readonly property string trigger: modelData[0]
            readonly property string current: root.actions[trigger] ?? "default"
            readonly property bool open: root.picking === trigger

            width: root.width
            spacing: Style.gapXs

            Item {
                width: parent.width
                height: 36

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData[1]
                    color: Colors.surfaceVariantContent
                }

                MButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, root.width * 0.6)
                    text: Actions.describe(row.current)
                    icon: row.open ? "expand_less" : "expand_more"
                    variant: row.current === "default" ? "outlined" : "tonal"
                    buttonHeight: 32
                    onClicked: root.picking = row.open ? "" : row.trigger
                }
            }

            // made only while open: five lists of every action, made for every section's
            // panel, took more than a second to build
            Loader {
                active: row.open
                visible: active // (an emptied Loader keeps its last height)
                width: parent.width

                sourceComponent: Flow {
                    spacing: Style.gapXs
                    bottomPadding: Style.gapSm

                    MButton {
                        text: "Default"
                        icon: "restart_alt"
                        variant: row.current === "default" ? "filled" : "outlined"
                        buttonHeight: 30
                        onClicked: root.choose(row.trigger, "default")
                    }
                    MButton {
                        text: "Nothing"
                        icon: "block"
                        variant: row.current === "none" ? "filled" : "outlined"
                        buttonHeight: 30
                        onClicked: root.choose(row.trigger, "none")
                    }

                    Repeater {
                        model: Actions.list

                        MButton {
                            required property var modelData

                            text: modelData.label
                            icon: modelData.icon
                            variant: row.current === modelData.id ? "filled" : "outlined"
                            buttonHeight: 30
                            onClicked: root.choose(row.trigger, modelData.id)
                        }
                    }

                    // a command of your own; Enter keeps it
                    TextSetting {
                        width: parent.width
                        value: row.current.startsWith("cmd:") ? row.current.slice(4) : ""
                        placeholder: "Or run a command, e.g. kitty -e btop"
                        onCommitted: v => {
                            if (v.trim())
                                root.choose(row.trigger, `cmd:${v.trim()}`);
                        }
                    }
                }
            }
        }
    }
}
