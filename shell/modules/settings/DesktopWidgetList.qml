pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// The placed desktop widgets with their options, and buttons to add more.
Column {
    id: root

    readonly property bool isSettingRow: true
    readonly property var keys: ["desktop.widgets"]

    width: parent?.width ?? 400
    spacing: Style.gapSm

    component Field: Column {
        id: field

        required property var widget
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
            value: String(field.widget[field.key] ?? "")
            placeholder: field.placeholder
            onCommitted: v => {
                const changes = {};
                changes[field.key] = field.key === "minutes" ? Math.max(1, Number(v) || 10) : v;
                Desktop.update(field.widget.id, changes);
            }
        }
    }

    // keyed by widget id: every change replaces Config.desktop.widgets, and a plain array model
    // rebuilt every card (a Size drag stopped after one step, a clicked field lost focus)
    Repeater {
        model: ScriptModel {
            values: Config.desktop.widgets ?? []
            objectProp: "id"
        }

        Rectangle {
            id: card

            required property var modelData
            readonly property var meta: Desktop.info(modelData)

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
                    height: 32

                    Icon {
                        id: icon

                        anchors.verticalCenter: parent.verticalCenter
                        icon: card.meta.icon
                        size: 22
                        color: Colors.primary
                    }
                    MText {
                        anchors.left: icon.right
                        anchors.leftMargin: Style.gapSm
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.modelData.type === "clock" ? "Clock" : card.meta.label
                        font.weight: Font.Medium
                    }
                    IconButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        size: 32
                        icon: "delete"
                        onClicked: Desktop.remove(card.modelData.id)
                    }
                }

                // clock face
                Flow {
                    visible: card.modelData.type === "clock"
                    width: parent.width
                    spacing: Style.gapXs

                    Repeater {
                        model: Desktop.clockStyles

                        MButton {
                            required property var modelData

                            text: modelData.label
                            icon: card.modelData.style === modelData.value ? "check" : ""
                            variant: card.modelData.style === modelData.value ? "filled" : "outlined"
                            buttonHeight: 30
                            onClicked: Desktop.update(card.modelData.id, {
                                style: modelData.value
                            })
                        }
                    }
                }

                Choice {
                    visible: card.modelData.type === "clock" && !Desktop.dialStyles.includes(card.modelData.style ?? "stacked")
                    value: Desktop.solid(card.modelData) ? "solid" : "transparent"
                    options: [
                        {
                            value: "solid",
                            label: "Solid"
                        },
                        {
                            value: "transparent",
                            label: "Transparent"
                        }
                    ]
                    onPicked: v => Desktop.update(card.modelData.id, {
                        background: v
                    })
                }

                // the card's shape: Google's pill or a rounded rectangle
                Choice {
                    visible: card.modelData.type === "clock" && ["stacked", "digital"].includes(card.modelData.style ?? "stacked") && Desktop.solid(card.modelData)
                    value: card.modelData.shape ?? "pill"
                    options: [
                        {
                            value: "pill",
                            label: "Pill"
                        },
                        {
                            value: "rounded",
                            label: "Rounded"
                        }
                    ]
                    onPicked: v => Desktop.update(card.modelData.id, {
                        shape: v
                    })
                }

                Item {
                    visible: card.modelData.type === "clock" && Desktop.dialStyles.includes(card.modelData.style ?? "stacked")
                    width: parent.width
                    height: 36

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Seconds"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    MSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: card.modelData.seconds !== false
                        onToggled: Desktop.update(card.modelData.id, {
                            seconds: card.modelData.seconds === false
                        })
                    }
                }

                Item {
                    visible: card.modelData.type === "clock" && card.modelData.style === "analog"
                    width: parent.width
                    height: 36

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Date on the rim"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    MSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: card.modelData.date === true
                        onToggled: Desktop.update(card.modelData.id, {
                            date: card.modelData.date !== true
                        })
                    }
                }

                Item {
                    visible: card.modelData.type === "weather"
                    width: parent.width
                    height: 36

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Show the city"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    MSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        checked: card.modelData.city === true
                        onToggled: Desktop.update(card.modelData.id, {
                            city: card.modelData.city !== true
                        })
                    }
                }

                Field {
                    visible: card.modelData.type === "note"
                    widget: card.modelData
                    key: "text"
                    label: "Text"
                }

                Grid {
                    visible: card.modelData.type === "countdown" || card.modelData.type === "photo"
                    width: parent.width
                    columns: 2
                    columnSpacing: Style.gapSm
                    rowSpacing: Style.gapSm

                    readonly property real cell: (width - columnSpacing) / 2

                    Field {
                        visible: card.modelData.type === "countdown"
                        width: parent.cell
                        widget: card.modelData
                        key: "title"
                        label: "Counting down to"
                        placeholder: "New Year"
                    }
                    Field {
                        visible: card.modelData.type === "countdown"
                        width: parent.cell
                        widget: card.modelData
                        key: "date"
                        label: "Date (yyyy-mm-dd)"
                        placeholder: "2027-01-01"
                    }
                    Field {
                        visible: card.modelData.type === "photo"
                        width: parent.cell
                        widget: card.modelData
                        key: "dir"
                        label: "Folder"
                        placeholder: "~/Pictures"
                    }
                    Field {
                        visible: card.modelData.type === "photo"
                        width: parent.cell
                        widget: card.modelData
                        key: "minutes"
                        label: "Next photo every (minutes)"
                        placeholder: "10"
                    }
                }

                Choice {
                    visible: card.modelData.type === "photo"
                    value: card.modelData.shape ?? "rounded"
                    options: [
                        {
                            value: "rounded",
                            label: "Rounded"
                        },
                        {
                            value: "circle",
                            label: "Circle"
                        },
                        {
                            value: "arch",
                            label: "Arch"
                        },
                        {
                            value: "pill",
                            label: "Pill"
                        },
                        {
                            value: "clover",
                            label: "Clover"
                        }
                    ]
                    onPicked: v => Desktop.update(card.modelData.id, {
                        shape: v
                    })
                }

                // a plugin's own options (its plugin.json)
                Repeater {
                    model: String(card.modelData.type ?? "").startsWith("plugin:") ? (Plugins.find(card.modelData.type.slice(7))?.options ?? []).filter(o => o?.key) : []

                    Column {
                        id: opt

                        required property var modelData

                        width: parent.width
                        spacing: 4

                        Field {
                            visible: !opt.modelData.choices
                            widget: card.modelData
                            key: opt.modelData.key
                            label: opt.modelData.label ?? opt.modelData.key
                            placeholder: opt.modelData.placeholder ?? ""
                        }
                        MText {
                            visible: !!opt.modelData.choices
                            text: opt.modelData.label ?? opt.modelData.key
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                        Choice {
                            visible: !!opt.modelData.choices
                            value: card.modelData[opt.modelData.key] ?? ""
                            options: (opt.modelData.choices ?? []).map(c => ({
                                        value: c[0],
                                        label: c[1]
                                    }))
                            onPicked: v => {
                                const changes = {};
                                changes[opt.modelData.key] = v;
                                Desktop.update(card.modelData.id, changes);
                            }
                        }
                    }
                }

                // its own colors (the sticky note's paper is its accent)
                Item {
                    visible: Desktop.hasAccent(card.modelData)
                    width: parent.width
                    height: 36

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: card.modelData.type === "note" ? "Paper" : "Accent"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    Choice {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        value: String(card.modelData.accent ?? "").startsWith("#") ? "custom" : card.modelData.accent || (card.modelData.type === "note" ? "tertiary" : "primary")
                        options: [
                            {
                                value: "primary",
                                label: "Primary"
                            },
                            {
                                value: "secondary",
                                label: "Secondary"
                            },
                            {
                                value: "tertiary",
                                label: "Tertiary"
                            },
                            {
                                value: "custom",
                                label: "Custom"
                            }
                        ]
                        // a custom color starts from the one it had
                        onPicked: v => Desktop.update(card.modelData.id, {
                            accent: v === "custom" ? String(Colors.primary) : v
                        })
                    }
                }

                Row {
                    visible: String(card.modelData.accent ?? "").startsWith("#")
                    width: parent.width
                    spacing: Style.gapSm

                    Rectangle {
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 4
                        width: 28
                        height: 28
                        radius: 14
                        color: /^#[0-9a-fA-F]{6}$/.test(card.modelData.accent ?? "") ? card.modelData.accent : "transparent"
                        border.width: 1
                        border.color: Colors.outlineVariant
                    }
                    Field {
                        width: parent.width - 28 - Style.gapSm
                        widget: card.modelData
                        key: "accent"
                        label: "Color (#rrggbb)"
                        placeholder: "#a8c7fa"
                    }
                }

                Item {
                    visible: Desktop.hasCard(card.modelData) && card.modelData.type !== "note"
                    width: parent.width
                    height: 36

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Background"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    Choice {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        value: card.modelData.cardColor ?? (card.modelData.style === "dots" ? "neutral" : "bar")
                        options: [
                            {
                                value: "bar",
                                label: "Bar"
                            },
                            {
                                value: "dark",
                                label: "Dark"
                            },
                            {
                                value: "tinted",
                                label: "Tinted"
                            },
                            {
                                value: "neutral",
                                label: "Neutral"
                            }
                        ]
                        // Bar means "match the bar": an opacity of the widget's own would keep it apart
                        onPicked: v => Desktop.update(card.modelData.id, v === "bar" ? {
                            cardColor: v,
                            opacity: undefined
                        } : {
                            cardColor: v
                        })
                    }
                }

                Item {
                    visible: Desktop.hasCard(card.modelData)
                    width: parent.width
                    height: 36

                    MText {
                        id: opacityLabel

                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        text: "Opacity"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    ValueSlider {
                        anchors.left: opacityLabel.right
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        value: {
                            const w = card.modelData;
                            const kind = w.cardColor ?? (w.style === "dots" ? "neutral" : "bar");
                            return Math.round((w.opacity ?? (kind === "bar" ? Config.bar.opacity : w.style === "dots" ? 0.85 : 1)) * 100);
                        }
                        from: 10
                        to: 100
                        step: 5
                        decimals: 0
                        suffix: "%"
                        onMoved: v => Desktop.update(card.modelData.id, {
                            opacity: Math.round(v) / 100
                        })
                    }
                }

                Item {
                    width: parent.width
                    height: 36

                    MText {
                        id: sizeLabel

                        anchors.verticalCenter: parent.verticalCenter
                        width: 60
                        text: "Size"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                    ValueSlider {
                        anchors.left: sizeLabel.right
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        value: card.modelData.scale ?? 1
                        from: 0.3
                        to: 3
                        step: 0.05
                        decimals: 2
                        suffix: "x"
                        onMoved: v => Desktop.update(card.modelData.id, {
                            scale: Math.round(v * 100) / 100
                        })
                    }
                }

                Choice {
                    visible: Quickshell.screens.length > 1
                    value: card.modelData.screen ?? ""
                    options: [
                        {
                            value: "",
                            label: "Every monitor"
                        },
                        ...Quickshell.screens.map(s => ({
                                    value: s.name,
                                    label: s.name
                                }))
                    ]
                    onPicked: v => Desktop.update(card.modelData.id, {
                        screen: v
                    })
                }
            }
        }
    }

    MText {
        topPadding: Style.gapSm
        text: "Add"
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
        font.weight: Font.Medium
    }

    Flow {
        width: parent.width
        spacing: Style.gapXs

        Repeater {
            model: Desktop.catalog

            MButton {
                required property var modelData

                text: modelData.label
                icon: modelData.icon
                variant: "tonal"
                buttonHeight: 32
                onClicked: Desktop.add(modelData, "")
            }
        }
    }
}
