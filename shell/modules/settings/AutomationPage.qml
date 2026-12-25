pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Settings -> Automation: rules that change things by themselves (services/Rules.qml) and
// commands on events (services/Hooks.qml).
Column {
    id: page

    readonly property var rules: Config.automation.rules ?? []
    property string editing: "" // id of the rule being edited
    // (a rule written by hand may have no id: its place stands in for one)
    readonly property var ids: rules.map((r, i) => idOf(r, i))
    function idOf(r: var, i: int): string {
        return r.id ? String(r.id) : `#${i}`;
    }

    readonly property var templates: [
        {
            name: "Gaming",
            icon: "sports_esports",
            when: {
                fullscreen: true
            },
            then: {
                gameMode: true,
                dnd: true,
                powerProfile: "performance"
            }
        },
        {
            name: "Night",
            icon: "bedtime",
            when: {
                sun: "night"
            },
            then: {
                theme: "dark",
                nightLight: true
            }
        },
        {
            name: "Focus hours",
            icon: "do_not_disturb_on",
            when: {
                time: "09:00-17:00"
            },
            then: {
                dnd: true
            }
        },
        {
            name: "On battery",
            icon: "battery_alert",
            when: {
                battery: "battery"
            },
            then: {
                powerProfile: "power-saver"
            }
        },
        {
            name: "While music plays",
            icon: "music_note",
            when: {
                media: "playing"
            },
            then: {
                keepAwake: true
            }
        },
        {
            name: "New rule",
            icon: "add",
            when: {},
            then: {}
        }
    ]

    function copy(): var {
        return JSON.parse(JSON.stringify(rules));
    }
    function indexOf(id: string): int {
        return ids.indexOf(id);
    }
    function update(id: string, change: var): void {
        const list = copy();
        const i = indexOf(id);
        if (i < 0)
            return;
        list[i] = Object.assign(list[i], change);
        Config.automation.rules = list;
    }
    // one condition or effect; undefined or "" removes it
    function setPart(id: string, part: string, key: string, value: var): void {
        const list = copy();
        const r = list[indexOf(id)];
        if (!r)
            return;
        const obj = r[part] ?? {};
        if (value === undefined || value === "" || value === false && part === "then")
            delete obj[key];
        else
            obj[key] = value;
        r[part] = obj;
        Config.automation.rules = list;
    }
    function add(t: var): void {
        const id = `r${Date.now().toString(36)}`;
        Config.automation.rules = [...copy(), {
                id,
                name: t.name,
                enabled: true,
                when: JSON.parse(JSON.stringify(t.when)),
                then: JSON.parse(JSON.stringify(t.then))
            }];
        editing = id;
    }
    function remove(id: string): void {
        Config.automation.rules = copy().filter((r, i) => idOf(r, i) !== id);
        if (editing === id)
            editing = "";
    }

    // "When a window is fullscreen -> Game mode, Do not disturb"
    function summary(r: var): string {
        const w = r.when ?? {}, t = r.then ?? {};
        const conds = [];
        if (w.fullscreen !== undefined)
            conds.push(w.fullscreen ? "a window is fullscreen" : "nothing is fullscreen");
        if (w.app)
            conds.push(`the app is ${w.app}`);
        if (w.battery)
            conds.push(w.battery === "plugged" ? "plugged in" : w.battery === "battery" ? "on battery" : `battery under ${w.battery.slice(6)}%`);
        if (w.media)
            conds.push(w.media === "playing" ? "music plays" : "nothing plays");
        if (w.time)
            conds.push(w.time);
        if (w.sun)
            conds.push(w.sun === "night" ? "it's night" : "it's day");
        if (w.workspace)
            conds.push(`workspace ${w.workspace}`);
        const effects = [];
        if (t.gameMode)
            effects.push("game mode");
        if (t.dnd)
            effects.push("Do not disturb");
        if (t.keepAwake)
            effects.push("keep awake");
        if (t.nightLight)
            effects.push("night light");
        if (t.hideBar)
            effects.push("hide the bar");
        if (t.theme)
            effects.push(`${t.theme} theme`);
        if (t.powerProfile)
            effects.push(t.powerProfile.replace("-", " "));
        if (t.onEnter || t.onExit)
            effects.push("commands");
        if (conds.length === 0)
            return "No conditions yet: it never applies";
        return `When ${conds.join(" and ")}` + (effects.length ? ` → ${effects.join(", ")}` : " → nothing yet");
    }

    spacing: Style.gapLg

    // the settings panel keeps its page between openings: start it closed up again
    Connections {
        target: Ui

        function onPanelChanged(): void {
            if (Ui.panel !== "settings")
                page.editing = "";
        }
    }

    Section {
        width: parent.width
        title: "Rules"
        icon: "auto_mode"

        MText {
            width: parent.width
            text: "A rule changes things while all of its conditions hold, and undoes them after."
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
            wrapMode: Text.WordWrap
            bottomPadding: Style.gapSm
        }

        // keyed by rule id: plain arrays rebuilt every card on each edit (a field lost its text
        // focus, rows read a missing parent)
        Repeater {
            model: ScriptModel {
                values: page.ids
            }

            Rectangle {
                id: card

                required property string modelData // the rule's id
                readonly property var rule: page.rules[page.indexOf(modelData)] ?? ({})
                readonly property bool open: page.editing === modelData
                readonly property bool applying: Rules.active[page.indexOf(modelData)] ?? false
                readonly property var when: rule.when ?? ({})
                readonly property var then: rule.then ?? ({})

                width: parent?.width ?? 0
                height: cardBody.implicitHeight + Style.gapMd * 2
                radius: Style.radiusLg
                color: Colors.alpha(Colors.surfaceContent, 0.04)
                border.width: applying ? 2 : 0
                border.color: Colors.primary

                Column {
                    id: cardBody

                    x: Style.gapMd
                    y: Style.gapMd
                    width: parent.width - Style.gapMd * 2
                    spacing: Style.gapXs

                    Item {
                        width: parent.width
                        height: 36

                        Column {
                            anchors.left: parent.left
                            anchors.right: controls.left
                            anchors.rightMargin: Style.gapSm
                            anchors.verticalCenter: parent.verticalCenter

                            MText {
                                width: parent.width
                                text: (card.rule.name || "Unnamed rule") + (card.applying ? "  ·  applying now" : "")
                                font.weight: Font.DemiBold
                                color: card.applying ? Colors.primary : Colors.surfaceContent
                            }
                            MText {
                                width: parent.width
                                text: page.summary(card.rule)
                                color: Colors.surfaceVariantContent
                                font.pixelSize: Style.textSm
                            }
                        }

                        Row {
                            id: controls

                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Style.gapXs

                            MSwitch {
                                anchors.verticalCenter: parent.verticalCenter
                                checked: card.rule.enabled !== false
                                onToggled: page.update(card.modelData, {
                                    enabled: !checked
                                })
                            }
                            IconButton {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: card.open ? "expand_less" : "edit"
                                onClicked: page.editing = card.open ? "" : card.modelData
                            }
                            IconButton {
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "delete"
                                onClicked: page.remove(card.modelData)
                            }
                        }
                    }

                    // the editor
                    Column {
                        visible: card.open
                        width: parent.width
                        spacing: 0
                        topPadding: Style.gapSm

                        TextSetting {
                            width: parent.width
                            value: card.rule.name ?? ""
                            placeholder: "Name"
                            onCommitted: v => page.update(card.modelData, {
                                name: v.trim()
                            })
                        }

                        MText {
                            text: "When (all of these)"
                            color: Colors.primary
                            font.weight: Font.Medium
                            topPadding: Style.gapMd
                            bottomPadding: Style.gapXs
                        }

                        SettingRow {
                            width: parent.width
                            label: "A window is fullscreen"

                            Choice {
                                value: card.when.fullscreen ?? ""
                                options: [
                                    {
                                        value: "",
                                        label: "Any"
                                    },
                                    {
                                        value: true,
                                        label: "Yes"
                                    },
                                    {
                                        value: false,
                                        label: "No"
                                    }
                                ]
                                onPicked: v => page.setPart(card.modelData, "when", "fullscreen", v)
                            }
                        }
                        SettingRow {
                            width: parent.width
                            label: "Battery"

                            Choice {
                                value: card.when.battery ?? ""
                                options: [
                                    {
                                        value: "",
                                        label: "Any"
                                    },
                                    {
                                        value: "battery",
                                        label: "On battery"
                                    },
                                    {
                                        value: "plugged",
                                        label: "Plugged in"
                                    },
                                    {
                                        value: "below:20",
                                        label: "Under 20%"
                                    }
                                ]
                                onPicked: v => page.setPart(card.modelData, "when", "battery", v)
                            }
                        }
                        SettingRow {
                            width: parent.width
                            label: "Music"

                            Choice {
                                value: card.when.media ?? ""
                                options: [
                                    {
                                        value: "",
                                        label: "Any"
                                    },
                                    {
                                        value: "playing",
                                        label: "Playing"
                                    },
                                    {
                                        value: "stopped",
                                        label: "Not playing"
                                    }
                                ]
                                onPicked: v => page.setPart(card.modelData, "when", "media", v)
                            }
                        }
                        SettingRow {
                            width: parent.width
                            label: "Day or night"
                            description: "From the weather's sunrise and sunset"

                            Choice {
                                value: card.when.sun ?? ""
                                options: [
                                    {
                                        value: "",
                                        label: "Any"
                                    },
                                    {
                                        value: "day",
                                        label: "Day"
                                    },
                                    {
                                        value: "night",
                                        label: "Night"
                                    }
                                ]
                                onPicked: v => page.setPart(card.modelData, "when", "sun", v)
                            }
                        }
                        Repeater {
                            model: [["time", "Between", "e.g. 22:00-07:00"], ["app", "Focused app", "name or title, e.g. steam_app|lutris"], ["workspace", "Workspace", "e.g. 3 4"]]

                            Item {
                                id: textCond

                                required property var modelData

                                width: parent?.width ?? 0
                                height: 46

                                MText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: textCond.modelData[1]
                                }
                                TextSetting {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width * 0.6
                                    value: card.when[textCond.modelData[0]] ?? ""
                                    placeholder: textCond.modelData[2]
                                    onCommitted: v => page.setPart(card.modelData, "when", textCond.modelData[0], v.trim())
                                }
                            }
                        }

                        MText {
                            text: "Then (while it applies)"
                            color: Colors.primary
                            font.weight: Font.Medium
                            topPadding: Style.gapMd
                            bottomPadding: Style.gapXs
                        }

                        Repeater {
                            model: [["gameMode", "Game mode", "Hyprland's animations, blur, shadows and gaps off"], ["dnd", "Do not disturb", ""], ["keepAwake", "Keep awake", ""], ["nightLight", "Night light", ""], ["hideBar", "Hide the bar", ""]]

                            SettingRow {
                                id: effect

                                required property var modelData

                                width: parent?.width ?? 0
                                label: modelData[1]
                                description: modelData[2]

                                MSwitch {
                                    checked: card.then[effect.modelData[0]] === true
                                    onToggled: page.setPart(card.modelData, "then", effect.modelData[0], !checked)
                                }
                            }
                        }
                        SettingRow {
                            width: parent.width
                            label: "Theme"

                            Choice {
                                value: card.then.theme ?? ""
                                options: [
                                    {
                                        value: "",
                                        label: "Same"
                                    },
                                    {
                                        value: "dark",
                                        label: "Dark"
                                    },
                                    {
                                        value: "light",
                                        label: "Light"
                                    }
                                ]
                                onPicked: v => page.setPart(card.modelData, "then", "theme", v)
                            }
                        }
                        SettingRow {
                            width: parent.width
                            label: "Power mode"

                            Choice {
                                value: card.then.powerProfile ?? ""
                                options: [
                                    {
                                        value: "",
                                        label: "Same"
                                    },
                                    {
                                        value: "performance",
                                        label: "Performance"
                                    },
                                    {
                                        value: "balanced",
                                        label: "Balanced"
                                    },
                                    {
                                        value: "power-saver",
                                        label: "Saver"
                                    }
                                ]
                                onPicked: v => page.setPart(card.modelData, "then", "powerProfile", v)
                            }
                        }
                        Repeater {
                            model: [["onEnter", "When it starts, run"], ["onExit", "When it ends, run"]]

                            Item {
                                id: cmdRow

                                required property var modelData

                                width: parent?.width ?? 0
                                height: 46

                                MText {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: cmdRow.modelData[1]
                                }
                                TextSetting {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width * 0.6
                                    value: card.then[cmdRow.modelData[0]] ?? ""
                                    placeholder: "a command"
                                    onCommitted: v => page.setPart(card.modelData, "then", cmdRow.modelData[0], v.trim())
                                }
                            }
                        }
                    }
                }
            }
        }

        MText {
            text: page.rules.length ? "Add another" : "Start from"
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
            topPadding: Style.gapSm
        }

        Flow {
            width: parent.width
            spacing: Style.gapXs

            Repeater {
                model: page.templates

                MButton {
                    required property var modelData

                    text: modelData.name
                    icon: modelData.icon
                    variant: "outlined"
                    buttonHeight: 32
                    onClicked: page.add(modelData)
                }
            }
        }
    }

    Section {
        width: parent.width
        title: "Hooks"
        icon: "bolt"

        MText {
            width: parent.width
            text: "Commands to run when something happens. They get $MOCHI_EVENT and $MOCHI_VALUE (the wallpaper's path, the workspace, dark or light...)."
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
            wrapMode: Text.WordWrap
            bottomPadding: Style.gapSm
        }

        Repeater {
            model: [["startup", "mochi starts"], ["lock", "The screen locks"], ["unlock", "The screen unlocks"], ["wallpaper", "The wallpaper changes"], ["colors", "New colors are on screen"], ["theme", "Dark / light changes"], ["battery", "Unplugged"], ["plugged", "Plugged in"], ["batteryLow", "The battery runs low"], ["monitorAdded", "A monitor is plugged in"], ["monitorRemoved", "A monitor is unplugged"], ["workspace", "The workspace changes"], ["dnd", "Do not disturb turns on or off"]]

            Item {
                id: hook

                required property var modelData

                width: parent?.width ?? 0
                height: 46

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.38
                    text: hook.modelData[1]
                    elide: Text.ElideRight
                }
                TextSetting {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width * 0.6
                    value: Config.automation.hooks?.[hook.modelData[0]] ?? ""
                    placeholder: "a command"
                    onCommitted: v => {
                        const all = JSON.parse(JSON.stringify(Config.automation.hooks ?? {}));
                        if (v.trim())
                            all[hook.modelData[0]] = v.trim();
                        else
                            delete all[hook.modelData[0]];
                        Config.automation.hooks = all;
                    }
                }
            }
        }

        SettingRow {
            label: "Battery runs low under"
            description: "For the hook above"
            keys: ["automation.batteryLow"]

            Stepper {
                value: Config.automation.batteryLow
                from: 1
                to: 60
                step: 1
                suffix: "%"
                onMoved: v => Config.automation.batteryLow = v
            }
        }
    }
}
