pragma ComponentBehavior: Bound

import QtQuick
import qs.config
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
            id: "visualizer",
            label: "Audio visualizer",
            icon: "graphic_eq"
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
                }))
    ]
    readonly property var sections: ["left", "center", "right"]
    // lets the settings page's "Reset page" reset the bar layout
    readonly property bool isSettingRow: true
    readonly property var keys: ["bar.left", "bar.center", "bar.right"]
    readonly property var used: [...Config.bar.left, ...Config.bar.center, ...Config.bar.right]
    property string adding: "" // section whose add list is open

    function info(id: string): var {
        return catalog.find(m => m.id === id) ?? {
            id,
            label: id,
            icon: "extension"
        };
    }

    function list(section: string): var {
        return Config.bar[section].slice();
    }

    function set(section: string, items: var): void {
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

    function add(section: string, id: string): void {
        set(section, [...list(section), id]);
        adding = "";
    }

    spacing: Style.gapMd

    Repeater {
        model: root.sections

        Rectangle {
            id: sec

            required property string modelData
            readonly property var items: Config.bar[modelData]

            width: root.width
            height: body.implicitHeight + Style.gapMd * 2
            radius: Style.radiusLg
            color: Colors.card

            Behavior on height {
                Anim {
                    kind: "fast"
                }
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
                        text: sec.modelData === "left" ? "Left" : sec.modelData === "center" ? "Center" : "Right"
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

                        Rectangle {
                            id: chip

                            required property string modelData
                            required property int index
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
                                    icon: "close"
                                    contentColor: Colors.softContent
                                    onClicked: root.remove(sec.modelData, chip.index)
                                }
                            }
                        }
                    }
                }

                // modules not on the bar yet
                Flow {
                    visible: root.adding === sec.modelData
                    width: parent.width
                    spacing: Style.gapXs

                    MText {
                        visible: root.catalog.every(m => !m.multi && root.used.includes(m.id))
                        text: "Every module is already on the bar"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }

                    Repeater {
                        model: root.catalog.filter(m => m.multi || !root.used.includes(m.id))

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
