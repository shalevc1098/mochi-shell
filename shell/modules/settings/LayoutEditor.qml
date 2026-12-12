pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Edit which modules sit in each bar section. Arrows move a module (across sections at the
// ends), the cross removes it, "Add" lists the modules that aren't on the bar yet.
Column {
    id: root

    readonly property var catalog: [
        {
            id: "launcher",
            label: "Launcher",
            icon: "apps"
        },
        {
            id: "avatar",
            label: "Avatar",
            icon: "account_circle"
        },
        {
            id: "workspaces",
            label: "Workspaces",
            icon: "view_week"
        },
        {
            id: "window",
            label: "Window title",
            icon: "web_asset"
        },
        {
            id: "clock",
            label: "Clock",
            icon: "schedule"
        },
        {
            id: "weather",
            label: "Weather",
            icon: "partly_cloudy_day"
        },
        {
            id: "media",
            label: "Media",
            icon: "music_note"
        },
        {
            id: "tray",
            label: "Tray",
            icon: "widgets"
        },
        {
            id: "system",
            label: "CPU & RAM",
            icon: "monitoring"
        },
        {
            id: "cpu",
            label: "CPU",
            icon: "developer_board"
        },
        {
            id: "memory",
            label: "Memory",
            icon: "memory"
        },
        {
            id: "gpu",
            label: "GPU",
            icon: "videogame_asset"
        },
        {
            id: "temperature",
            label: "CPU temperature",
            icon: "thermostat"
        },
        {
            id: "disk",
            label: "Disk",
            icon: "hard_drive"
        },
        {
            id: "keyboard",
            label: "Keyboard layout",
            icon: "keyboard"
        },
        {
            id: "clipboard",
            label: "Clipboard",
            icon: "content_paste"
        },
        {
            id: "notes",
            label: "To-do & notes",
            icon: "checklist"
        },
        {
            id: "caffeine",
            label: "Keep awake",
            icon: "coffee"
        },
        {
            id: "privacy",
            label: "Privacy & recording",
            icon: "privacy_tip"
        },
        {
            id: "status",
            label: "Status icons",
            icon: "wifi"
        },
        {
            id: "power",
            label: "Power",
            icon: "power_settings_new"
        },
        {
            id: "taskbar",
            label: "Running apps",
            icon: "apps"
        },
        {
            id: "netspeed",
            label: "Network speed",
            icon: "swap_vert"
        },
        {
            id: "volume",
            label: "Volume",
            icon: "volume_up"
        },
        {
            id: "brightness",
            label: "Brightness",
            icon: "brightness_medium"
        },
        {
            id: "bluetooth",
            label: "Bluetooth",
            icon: "bluetooth"
        },
        {
            id: "notifications",
            label: "Notifications",
            icon: "notifications"
        },
        {
            id: "vpn",
            label: "VPN",
            icon: "vpn_lock"
        },
        {
            id: "battery",
            label: "Battery",
            icon: "battery_full"
        },
        {
            id: "lockkeys",
            label: "Caps / Num Lock",
            icon: "keyboard_capslock"
        },
        {
            id: "lyrics",
            label: "Lyrics",
            icon: "lyrics"
        },
        {
            id: "submap",
            label: "Key mode (submap)",
            icon: "keyboard_command_key"
        },
        {
            id: "visualizer",
            label: "Audio visualizer",
            icon: "graphic_eq"
        },
        {
            id: "screentime",
            label: "Screen time",
            icon: "hourglass_bottom"
        },
        {
            id: "nightlight",
            label: "Night light",
            icon: "nightlight"
        },
        {
            id: "theme",
            label: "Dark / light",
            icon: "contrast"
        },
        {
            id: "powerprofile",
            label: "Power mode",
            icon: "bolt"
        },
        {
            id: "screenshot",
            label: "Screenshot",
            icon: "screenshot_region"
        },
        {
            id: "colorpicker",
            label: "Color picker",
            icon: "colorize"
        },
        {
            id: "wallpaper",
            label: "Wallpaper",
            icon: "wallpaper"
        },
        {
            id: "recognize",
            label: "What's this song",
            icon: "graphic_eq"
        },
        {
            id: "osk",
            label: "On-screen keyboard",
            icon: "keyboard"
        },
        {
            id: "ai",
            label: "AI chat",
            icon: "auto_awesome"
        },
        {
            id: "settings",
            label: "Settings",
            icon: "settings"
        },
        {
            id: "spacer",
            label: "Spacer",
            icon: "space_bar",
            multi: true
        },
        {
            id: "separator",
            label: "Separator",
            icon: "more_vert",
            multi: true
        },
        ...(Config.bar.custom ?? []).map((c, i) => ({
                    id: `custom:${i}`,
                    label: c?.name || `Custom ${i + 1}`,
                    icon: c?.icon || "extension"
                })),
        ...Plugins.barPlugins.map(p => ({
                    id: `plugin:${p.id}`,
                    label: p.name,
                    icon: p.icon
                }))
    ]
    readonly property var sections: ["left", "center", "right"]
    // a monitor with its own layout (bar.monitors) to edit instead of the shared one
    property string monitor: ""
    readonly property bool vertical: ["left", "right"].includes((monitor !== "" ? Config.bar.monitors?.[monitor]?.position : undefined) ?? Config.bar.position)
    // lets the settings page's "Reset page" reset the bar layout
    readonly property bool isSettingRow: true
    readonly property var keys: ["bar.left", "bar.center", "bar.right"]
    readonly property var used: [...source("left"), ...source("center"), ...source("right")]

    function source(section: string): var {
        return (monitor !== "" ? Config.bar.monitors?.[monitor]?.[section] : undefined) ?? Config.bar[section];
    }
    property string adding: "" // section whose add list is open
    property string editing: "" // the widget whose clicks and scrolls are being set

    // the settings panel keeps its page between openings: start it closed up again
    Connections {
        target: Ui

        function onPanelChanged(): void {
            if (Ui.panel !== "settings") {
                root.editing = "";
                root.adding = "";
            }
        }
    }

    function info(id: string): var {
        // "clock#2" is a second clock
        const [base, n] = id.split("#");
        const m = catalog.find(c => c.id === base) ?? (base.startsWith("plugin:") ? {
                id: base,
                label: `${base.slice(7)} (missing)`,
                icon: "extension_off"
            } : {
                id: base,
                label: base,
                icon: "extension"
            });
        return n ? Object.assign({}, m, {
            label: `${m.label} ${n}`
        }) : m;
    }

    function list(section: string): var {
        return source(section).slice();
    }

    function set(section: string, items: var): void {
        if (monitor !== "")
            Config.setBarOverride(monitor, section, items);
        else
            Config.bar[section] = items;
    }

    function move(section: string, index: int, dir: int): void {
        const items = list(section);
        const target = index + dir;
        if (target >= 0 && target < items.length) {
            [items[index], items[target]] = [items[target], items[index]];
            set(section, items);
            return;
        }
        // past the end: hop into the neighbouring section
        const si = sections.indexOf(section) + dir;
        if (si < 0 || si >= sections.length)
            return;
        const [name] = items.splice(index, 1);
        const other = list(sections[si]);
        if (dir > 0)
            other.unshift(name);
        else
            other.push(name);
        set(section, items);
        set(sections[si], other);
    }

    function remove(section: string, index: int): void {
        const items = list(section);
        items.splice(index, 1);
        set(section, items);
    }

    // With separate pills, neighbours in the same group (bar.widgets.<id>.group) share a pill.
    // A group is a name rather than "joined to the next one", so moving a module out of it
    // doesn't pull in whichever module slides into its place.
    function groupOf(id: string): string {
        return String(Config.bar.widgets?.[id]?.group ?? "");
    }
    function joined(section: string, index: int): bool {
        const items = source(section);
        return index + 1 < items.length && groupOf(items[index]) !== "" && groupOf(items[index]) === groupOf(items[index + 1]);
    }
    // join the modules either side of the gap after `index` into one pill, or split them there
    function toggleJoin(section: string, index: int): void {
        const items = list(section);
        const all = JSON.parse(JSON.stringify(Config.bar.widgets ?? {}));
        const g = id => String(all[id]?.group ?? "");
        const setGroup = (id, v) => {
            const w = all[id] ?? {};
            if (v)
                w.group = v;
            else
                delete w.group;
            if (Object.keys(w).length > 0)
                all[id] = w;
            else
                delete all[id];
        };
        // the neighbours of items[from] in its group, going one way
        const run = (from, dir) => {
            const out = [];
            const grp = g(items[from]);
            for (let i = from; i >= 0 && i < items.length && (i === from || (grp !== "" && g(items[i]) === grp)); i += dir)
                out.push(items[i]);
            return out;
        };
        const taken = Object.values(all).map(w => String(w?.group ?? ""));
        const fresh = () => {
            let n = 1;
            while (taken.includes(`g${n}`))
                n++;
            taken.push(`g${n}`);
            return `g${n}`;
        };
        const a = items[index];
        const b = items[index + 1];
        const left = run(index, -1);
        const right = run(index + 1, 1);
        if (joined(section, index)) {
            // a part left on its own is out of the group; the right part is a group of its own
            if (left.length === 1)
                setGroup(a, "");
            const other = right.length > 1 ? fresh() : "";
            for (const id of right)
                setGroup(id, other);
        } else {
            const target = g(a) || g(b) || fresh();
            for (const id of [...left, ...right])
                setGroup(id, target);
        }
        Config.bar.widgets = all;
    }

    // one already on the bar comes in as another one ("clock#2"), with settings of its own
    function add(section: string, id: string): void {
        let name = id;
        for (let n = 2; used.includes(name); n++)
            name = `${id}#${n}`;
        set(section, [...list(section), name]);
        adding = "";
    }

    spacing: Style.gapMd

    Repeater {
        model: root.sections

        Rectangle {
            id: sec

            required property string modelData
            readonly property var items: root.source(modelData)

            width: root.width
            height: body.implicitHeight + Style.gapMd * 2
            radius: Style.radiusLg
            color: Colors.card

            Spring on height {
                kind: "fast"
            }

            Column {
                id: body

                x: Style.gapMd
                y: Style.gapMd
                width: parent.width - Style.gapMd * 2
                spacing: Style.gapSm

                Item {
                    width: parent.width
                    height: 32

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        // (top / middle / bottom on a bar down the side of the screen)
                        text: root.vertical ? ({
                                    left: "Top",
                                    center: "Middle",
                                    right: "Bottom"
                                })[sec.modelData] : ({
                                    left: "Left",
                                    center: "Center",
                                    right: "Right"
                                })[sec.modelData]
                        color: Colors.primary
                        font.weight: Font.DemiBold
                    }

                    MButton {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.adding === sec.modelData ? "Done" : "Add"
                        icon: root.adding === sec.modelData ? "check" : "add"
                        variant: "text"
                        buttonHeight: 30
                        onClicked: root.adding = root.adding === sec.modelData ? "" : sec.modelData
                    }
                }

                MText {
                    visible: sec.items.length === 0
                    text: "Empty"
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                }

                Flow {
                    width: parent.width
                    spacing: Style.gapXs

                    Repeater {
                        model: sec.items

                        // a module, and with separate pills the link to the next one
                        Row {
                            id: cell

                            required property string modelData
                            required property int index

                            spacing: Style.gapXs

                            Rectangle {
                                id: chip

                                readonly property string modelData: cell.modelData
                                readonly property int index: cell.index
                                readonly property var meta: root.info(modelData)

                                height: 36
                                width: row.implicitWidth + Style.gapSm * 2
                                radius: height / 2
                                color: Colors.soft

                                Row {
                                    id: row

                                    anchors.centerIn: parent
                                    spacing: 2

                                    IconButton {
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 26
                                        icon: "chevron_left"
                                        contentColor: Colors.softContent
                                        enabled: !(sec.modelData === "left" && chip.index === 0)
                                        opacity: enabled ? 1 : 0.3
                                        onClicked: root.move(sec.modelData, chip.index, -1)
                                    }

                                    Icon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        icon: chip.meta.icon
                                        size: 18
                                        color: Colors.softContent
                                    }

                                    MText {
                                        anchors.verticalCenter: parent.verticalCenter
                                        leftPadding: 4
                                        rightPadding: 2
                                        text: chip.meta.label
                                        font.pixelSize: Style.textSm
                                        font.weight: Font.Medium
                                        color: Colors.softContent
                                    }

                                    IconButton {
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 26
                                        icon: "chevron_right"
                                        contentColor: Colors.softContent
                                        enabled: !(sec.modelData === "right" && chip.index === sec.items.length - 1)
                                        opacity: enabled ? 1 : 0.3
                                        onClicked: root.move(sec.modelData, chip.index, 1)
                                    }

                                    IconButton {
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 26
                                        icon: "tune"
                                        // lit: it has settings of its own (its group is shown by the link instead)
                                        contentColor: root.editing === chip.modelData || Object.keys(Config.bar.widgets?.[chip.modelData] ?? {}).some(k => k !== "group") ? Colors.primary : Colors.softContent
                                        onClicked: root.editing = root.editing === chip.modelData ? "" : chip.modelData
                                    }

                                    IconButton {
                                        anchors.verticalCenter: parent.verticalCenter
                                        size: 26
                                        icon: "close"
                                        contentColor: Colors.softContent
                                        onClicked: root.remove(sec.modelData, chip.index)
                                    }
                                }
                            }

                            // lit: these two share a pill (a group)
                            IconButton {
                                visible: Config.bar.pills && cell.index < sec.items.length - 1
                                anchors.verticalCenter: parent.verticalCenter
                                size: 28
                                icon: "link"
                                toggled: root.joined(sec.modelData, cell.index)
                                onClicked: root.toggleJoin(sec.modelData, cell.index)
                            }
                        }
                    }
                }

                // the chosen widget's clicks and scrolls. Both of these are made only while open:
                // hidden, every section kept its own, and the page took seconds to open, and
                // closing a widget's settings took as long
                Loader {
                    active: sec.items.includes(root.editing)
                    visible: active // (an emptied Loader keeps its last height)
                    width: parent.width

                    sourceComponent: WidgetActions {
                        widgetId: root.editing
                        title: root.info(root.editing).label
                        topPadding: Style.gapSm
                    }
                }

                // modules to add (one already on the bar comes in as another one)
                Loader {
                    active: root.adding === sec.modelData
                    visible: active
                    width: parent.width

                    sourceComponent: Flow {
                        spacing: Style.gapXs

                        Repeater {
                            model: root.catalog

                            MButton {
                                required property var modelData

                                text: modelData.label
                                icon: modelData.icon
                                variant: "outlined"
                                buttonHeight: 32
                                onClicked: root.add(sec.modelData, modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
