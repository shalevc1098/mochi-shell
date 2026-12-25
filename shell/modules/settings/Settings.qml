pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.theme
import qs.components
import qs.modules.snip
import "SearchWords.js" as SearchWords

// Live settings with a navigation rail. Every change applies instantly and is saved to
// ~/.config/mochi-shell/config.json (which can also be edited by hand; it hot-reloads).
Popout {
    id: root

    readonly property real pad: Style.gapLg
    readonly property var seeds: ["#a47f42", "#c2185b", "#7b5ea7", "#3f6fd8", "#00897b", "#5f8f3a", "#e0703a", "#8d6e63"]
    // the pages in sidebar order; ones with a parent are its sub-pages
    readonly property var pages: [
        {
            id: "colors",
            label: "Colors",
            icon: "palette",
            parent: "appearance",
            group: "",
            hint: "You, theme, palette",
            aliases: ["look", "appearance"],
            advanced: false
        },
        {
            id: "shape",
            label: "Shape and size",
            icon: "rounded_corner",
            parent: "appearance",
            group: "",
            hint: "Roundness, text, spacing",
            aliases: [],
            advanced: false
        },
        {
            id: "panels",
            label: "Panels",
            icon: "web_asset",
            parent: "appearance",
            group: "",
            hint: "Where panels sit, their sizes",
            aliases: [],
            advanced: true
        },
        {
            id: "motion",
            label: "Motion",
            icon: "animation",
            parent: "",
            group: "",
            hint: "Bounce, speed, timing",
            aliases: [],
            advanced: false
        },
        {
            id: "wallpaper",
            label: "Wallpaper",
            icon: "wallpaper",
            parent: "",
            group: "",
            hint: "Folder, how it's set",
            aliases: [],
            advanced: false
        },
        {
            id: "desktop",
            label: "Desktop widgets",
            icon: "widgets",
            parent: "",
            group: "",
            hint: "Clocks, notes, photos",
            aliases: [],
            advanced: false
        },
        {
            id: "bar",
            label: "General",
            icon: "toolbar",
            parent: "bar",
            group: "Bar",
            hint: "Position, look, shadow",
            aliases: [],
            advanced: false
        },
        {
            id: "barSpacing",
            label: "Spacing",
            icon: "width",
            parent: "bar",
            group: "Bar",
            hint: "Gaps and padding",
            aliases: [],
            advanced: true
        },
        {
            id: "modules",
            label: "Modules",
            icon: "view_module",
            parent: "bar",
            group: "Bar",
            hint: "What modules show",
            aliases: [],
            advanced: false
        },
        {
            id: "layout",
            label: "Layout",
            icon: "dashboard_customize",
            parent: "bar",
            group: "Bar",
            hint: "Widgets, per monitor",
            aliases: [],
            advanced: false
        },
        {
            id: "plugins",
            label: "Plugins",
            icon: "extension",
            parent: "",
            group: "Bar",
            hint: "Your own widgets",
            aliases: [],
            advanced: false
        },
        {
            id: "notifications",
            label: "General",
            icon: "notifications",
            parent: "notifications",
            group: "Panels and alerts",
            hint: "Popups, history",
            aliases: ["alerts"],
            advanced: false
        },
        {
            id: "apps",
            label: "Per app",
            icon: "app_badging",
            parent: "notifications",
            group: "Panels and alerts",
            hint: "Quiet or mute apps",
            aliases: [],
            advanced: false
        },
        {
            id: "osd",
            label: "On-screen display",
            icon: "call_to_action",
            parent: "",
            group: "Panels and alerts",
            hint: "Volume, brightness, toggles",
            aliases: [],
            advanced: false
        },
        {
            id: "control",
            label: "Control center",
            icon: "toggle_on",
            parent: "",
            group: "Panels and alerts",
            hint: "Quick settings tiles",
            aliases: ["tiles", "quick settings"],
            advanced: false
        },
        {
            id: "dock",
            label: "Dock",
            icon: "dock_to_bottom",
            parent: "",
            group: "Panels and alerts",
            hint: "Pinned apps, hiding",
            aliases: [],
            advanced: false
        },
        {
            id: "launcher",
            label: "Launcher",
            icon: "rocket_launch",
            parent: "",
            group: "Panels and alerts",
            hint: "Results, search",
            aliases: [],
            advanced: false
        },
        {
            id: "switcher",
            label: "Window switcher",
            icon: "select_window",
            parent: "",
            group: "Panels and alerts",
            hint: "Alt + Tab",
            aliases: [],
            advanced: false
        },
        {
            id: "music",
            label: "Music",
            icon: "music_note",
            parent: "",
            group: "Panels and alerts",
            hint: "Cover colors, lyrics, what's this song",
            aliases: ["media", "player", "shazam", "recognize", "identify"],
            advanced: false
        },
        {
            id: "ai",
            label: "AI chat",
            icon: "auto_awesome",
            parent: "",
            group: "Panels and alerts",
            hint: "Provider, model, API key",
            aliases: ["assistant", "claude", "chatgpt", "openai", "gemini", "ollama", "llm"],
            advanced: false
        },
        {
            id: "osk",
            label: "On-screen keyboard",
            icon: "keyboard_onscreen",
            parent: "",
            group: "Panels and alerts",
            hint: "Typing by tapping",
            aliases: ["virtual keyboard", "touch", "tablet"],
            advanced: false
        },
        {
            id: "alarms",
            label: "Alarms and timers",
            icon: "alarm",
            parent: "clock",
            group: "Panels and alerts",
            hint: "Sound, snooze",
            aliases: ["clock"],
            advanced: false
        },
        {
            id: "calendars",
            label: "Calendars",
            icon: "calendar_month",
            parent: "clock",
            group: "Panels and alerts",
            hint: "Events, reminders",
            aliases: [],
            advanced: false
        },
        {
            id: "weather",
            label: "Weather",
            icon: "partly_cloudy_day",
            parent: "clock",
            group: "Panels and alerts",
            hint: "Place, units",
            aliases: [],
            advanced: false
        },
        {
            id: "automation",
            label: "Automation",
            icon: "auto_mode",
            parent: "",
            group: "System",
            hint: "Rules and hooks",
            aliases: [],
            advanced: false
        },
        {
            id: "lockScreen",
            label: "Lock screen",
            icon: "lock",
            parent: "lock",
            group: "System",
            hint: "Locker, look",
            aliases: ["lock"],
            advanced: false
        },
        {
            id: "idle",
            label: "When idle",
            icon: "bedtime",
            parent: "lock",
            group: "System",
            hint: "Lock, screen off, sleep",
            aliases: [],
            advanced: false
        },
        {
            id: "polkit",
            label: "Password prompts",
            icon: "admin_panel_settings",
            parent: "lock",
            group: "System",
            hint: "Admin prompts",
            aliases: [],
            advanced: false
        },
        {
            id: "power",
            label: "Power menu",
            icon: "power_settings_new",
            parent: "lock",
            group: "System",
            hint: "Suspend, restart, shut down commands",
            aliases: ["session"],
            advanced: false
        },
        {
            id: "displays",
            label: "Displays",
            icon: "monitor",
            parent: "",
            group: "System",
            hint: "Monitors, brightness",
            aliases: [],
            advanced: false
        },
        {
            id: "capture",
            label: "Screenshots and recording",
            icon: "screenshot_region",
            parent: "",
            group: "System",
            hint: "Screenshots, recording, replay, text on the screen",
            aliases: ["tools", "screenshots", "recording", "replay"],
            advanced: false
        },
        {
            id: "profiles",
            label: "Profiles",
            icon: "style",
            parent: "",
            group: "System",
            hint: "Save and switch whole setups",
            aliases: [],
            advanced: false
        },
        {
            id: "system",
            label: "System",
            icon: "settings",
            parent: "",
            group: "System",
            hint: "Volume, screen time, hot corners, start over",
            aliases: [],
            advanced: false
        }
    ]
    readonly property var parents: ({
            "appearance": {
                label: "Appearance",
                icon: "palette"
            },
            "bar": {
                label: "Bar",
                icon: "toolbar"
            },
            "notifications": {
                label: "Notifications",
                icon: "notifications"
            },
            "lock": {
                label: "Lock and idle",
                icon: "lock"
            },
            "clock": {
                label: "Clock and weather",
                icon: "schedule"
            }
        })
    property int page: 0
    // this page's advanced sections shown by its own "Advanced options" button (each page starts
    // without them; the Advanced switch shows them everywhere)
    property bool pageAdvanced: false
    readonly property int pageAdvancedCount: index.filter(e => e.page === pages[page]?.id && e.advanced && !e.isSection).length
    onPageChanged: pageAdvanced = false
    property bool confirmReset: false
    readonly property var components: [colorsPage, shapePage, panelsPage, motionPage, wallpaperPage, desktopPage, barPage, barSpacingPage, modulesPage, layoutPage, pluginsPage, notificationsPage, appsPage, osdPage, controlPage, dockPage, launcherPage, switcherPage, musicPage, aiPage, oskPage, alarmsPage, calendarsPage, weatherPage, automationPage, lockScreenPage, idlePage, polkitPage, powerPage, displaysPage, capturePage, profilesPage, systemPage]

    // the power menu's buttons keep their order whatever is switched on or off
    function toggleSessionButton(id: string): void {
        const order = ["lock", "sleep", "logout", "restart", "shutdown", "firmware"];
        const on = Config.session.buttons.slice();
        Config.session.buttons = order.filter(b => b === id ? !on.includes(b) : on.includes(b));
    }

    // "controlled by" notes: monitors whose bar sets this for itself / bar widgets that do
    function barOwn(key: string): string {
        const own = Object.keys(Config.bar.monitors ?? {}).filter(m => Config.bar.monitors[m]?.[key] !== undefined);
        return own.length === 0 ? "" : `${own.join(", ")} ${own.length === 1 ? "sets its own" : "set their own"} (Bar › Layout › Monitors)`;
    }
    function widgetOwn(key: string): string {
        const own = Object.keys(Config.bar.widgets ?? {}).filter(w => Config.bar.widgets[w]?.[key] !== undefined);
        return own.length === 0 ? "" : `The ${own.join(", ")} ${own.length === 1 ? "widget sets its own" : "widgets set their own"} (its tune button in Bar › Layout)`;
    }

    // the Bar size presets (Bar page): "Comfortable" is the defaults
    readonly property var barDensityKeys: ["height", "padding", "spacing", "chipInset", "iconSize", "modulePadding", "iconPadding", "widePadding", "iconGap"]
    readonly property var barDensities: ({
            Compact: [32, 3, 1, 3, 16, 2, 2, 2, 3],
            Comfortable: barDensityKeys.map(k => Config.defaultOf(`bar.${k}`)),
            Spacious: [48, 6, 4, 5, 20, 8, 8, 8, 6]
        })
    // the preset the bar's sizes match ("" once one is changed by hand)
    readonly property string barDensity: Object.keys(barDensities).find(n => barDensityKeys.every((k, i) => Config.bar[k] === barDensities[n][i])) ?? ""
    function setBarDensity(name: string): void {
        barDensityKeys.forEach((k, i) => Config.bar[k] = barDensities[name][i]);
    }
    // the on-screen keyboard's Size presets: [height, width]
    readonly property var oskSizes: ({
            Small: [240, 900],
            Medium: [Config.defaultOf("osk.height"), Config.defaultOf("osk.width")],
            Large: [360, 1400]
        })
    readonly property string oskSize: Object.keys(oskSizes).find(n => Config.osk.height === oskSizes[n][0] && Config.osk.width === oskSizes[n][1]) ?? ""

    function pageIndex(id: string): int {
        return pages.findIndex(p => p.id === id || p.aliases.includes(id));
    }
    // "Bar  ›  Spacing"
    function pathOf(i: int): string {
        const p = pages[i];
        return !p ? "" : p.parent ? `${parents[p.parent].label}  ›  ${p.label}` : p.label;
    }

    // what the sidebar lists: the pages, and each parent with its sub-pages (shown while open)
    readonly property var nav: {
        const out = [];
        const seen = {};
        pages.forEach((p, i) => {
            if (p.advanced && !Config.appearance.advancedSettings)
                return;
            if (p.parent && !seen[p.parent]) {
                seen[p.parent] = true;
                out.push({
                    kind: "parent",
                    id: p.parent,
                    label: parents[p.parent].label,
                    icon: parents[p.parent].icon,
                    group: p.group,
                    page: i
                });
            }
            out.push({
                kind: p.parent ? "child" : "page",
                id: p.id,
                label: p.label,
                icon: p.icon,
                group: p.group,
                parent: p.parent,
                page: i
            });
        });
        return out;
    }

    // an advanced page left open when advanced settings go away: back to its first sibling
    Connections {
        target: Config.appearance

        function onAdvancedSettingsChanged(): void {
            const p = root.pages[root.page];
            if (p?.advanced && !Config.appearance.advancedSettings)
                root.page = Math.max(0, root.pages.findIndex(q => q.parent === p.parent && !q.advanced));
        }
    }

    // --- search: every setting's name and description, read from this file's own text (rows
    // made while running, like the list of apps, aren't in it; their page's hint still is) ---
    property string query: ""
    property var index: []
    readonly property var results: {
        const words = query.trim().toLowerCase().split(/\s+/).filter(w => w);
        if (words.length === 0)
            return [];
        const label = id => pathOf(pageIndex(id));
        const all = [...pages.map(p => ({
                        page: p.id,
                        section: "",
                        label: p.label,
                        description: p.hint,
                        advanced: p.advanced,
                        isPage: true
                    })), ...index];
        // one result per name on a page (the Dock page, its Dock section and its Dock switch)
        const seen = new Set();
        return all.filter(e => {
            // a page by its name; a setting when a word is its own (the page's name can add to it:
            // "dock padding")
            const own = `${e.label} ${e.description} ${e.section}`.toLowerCase();
            const hay = `${own} ${label(e.page)}`.toLowerCase();
            const key = `${e.page}|${e.label.toLowerCase()}`;
            // (a word also matches the words people use for the same thing: SearchWords.js)
            if (!words.every(w => SearchWords.has(hay, w)) || !(e.isPage || words.some(w => SearchWords.has(own, w))) || seen.has(key))
                return false;
            seen.add(key);
            return true;
        });
    }
    readonly property var shownResults: results.filter(e => !e.advanced || Config.appearance.advancedSettings)
    // whole pages whose name matches, as links
    readonly property var pageLinks: shownResults.filter(e => e.isPage).map(e => pageIndex(e.page))
    // pages with matching settings, shown with just those (as they are there, and working)
    readonly property var livePages: {
        const out = [];
        for (const e of shownResults)
            if (!e.isPage) {
                const i = pageIndex(e.page);
                if (i >= 0 && !out.includes(i))
                    out.push(i);
            }
        return out.sort((a, b) => a - b);
    }
    // typing settles before the result pages are built
    property string settledQuery: ""
    onQueryChanged: {
        settle.restart();
        if (query !== "")
            indexWanted = true;
    }
    // read once the panel is open, not when it's made (it took ~20 ms of the first opening). The
    // pages' "Advanced options" buttons count from it too: read on the first search only, they
    // were missing until then.
    property bool indexWanted: false
    onReadyChanged: if (ready)
        indexWanted = true
    Timer {
        id: settle

        interval: root.query === "" ? 0 : 180
        onTriggered: root.settledQuery = root.query
    }
    // whether a page built for the results kept anything
    function anyShown(item: var): bool {
        return Array.from(item?.children ?? []).some(c => c.searchHidden === false && c.visible);
    }

    function clearSearch(): void {
        search.text = "";
        query = "";
    }

    function buildIndex(src: string): var {
        const out = [];
        const lines = src.split("\n");
        let page = "", section = "", advanced = false;
        for (let i = 0; i < lines.length; i++) {
            const l = lines[i];
            let m = /^        id: (\w+)Page$/.exec(l);
            if (m) {
                page = m[1];
                section = "";
                continue;
            }
            if (l === "            Section {") {
                section = "";
                advanced = false;
                continue;
            }
            m = /^                title: "([^"]+)"$/.exec(l);
            if (m) {
                section = m[1];
                out.push({
                    page,
                    section: "",
                    label: section,
                    description: "",
                    advanced: false,
                    isSection: true
                });
                continue;
            }
            if (l === "                advanced: true" && section) {
                advanced = true;
                out[out.length - 1].advanced = true;
                continue;
            }
            m = /^\s+label: "([^"]+)"$/.exec(l);
            // a row's own name (not a choice's: those sit in lists)
            if (m && section && lines.slice(Math.max(0, i - 3), i).some(p => p.trim() === "SettingRow {")) {
                const d = /^\s+description: "([^"]+)"$/.exec(lines[i + 1] ?? "");
                out.push({
                    page,
                    section,
                    label: m[1],
                    description: d ? d[1] : "",
                    advanced
                });
            }
        }
        return out;
    }

    FileView {
        path: root.indexWanted ? `${Quickshell.shellDir}/modules/settings/Settings.qml` : ""
        onLoaded: root.index = root.buildIndex(text())
    }

    // go to a page, and to one setting on it (found by its name once the page is there)
    property string jumpLabel: ""
    function goTo(i: int, label: string): void {
        clearSearch();
        jumpLabel = label;
        if (page === i && pageLoader.item)
            jumpTimer.restart();
        page = i;
    }
    function findRow(item: var, label: string): var {
        if (!item)
            return null;
        if ((item.isSettingRow && item.label === label) || (item.title === label && item.rows !== undefined))
            return item;
        for (const c of item.children ?? []) {
            const r = findRow(c, label);
            if (r)
                return r;
        }
        return null;
    }
    Timer {
        id: jumpTimer

        // after the page has laid itself out
        interval: 60
        onTriggered: {
            const row = root.findRow(pageLoader.item, root.jumpLabel);
            root.jumpLabel = "";
            root.showItem(row);
        }
    }
    // scroll to something on the page and make it glow
    function showItem(row: var): void {
        if (!row || !row.visible)
            return;
        const p = row.mapToItem(pageLoader, 0, 0);
        flick.contentY = Math.max(0, Math.min(p.y - Style.gapXl, flick.contentHeight - flick.height));
        flash.x = p.x - Style.gapSm;
        flash.y = p.y - 2;
        flash.width = row.width + Style.gapSm * 2;
        flash.height = row.height + 4;
        flashAnim.restart();
    }
    // the page's advanced sections just showed up (they sit among the others): go to the first
    Timer {
        id: advancedTimer

        interval: 60
        onTriggered: root.showItem(Array.from(pageLoader.item?.children ?? []).find(c => c.advanced === true && c.visible) ?? null)
    }

    // every config path the current page edits (rows mark themselves with isSettingRow)
    function pageKeys(item: var): var {
        if (!item)
            return [];
        let out = item.isSettingRow ? item.keys.slice() : [];
        for (const c of item.children ?? [])
            out = out.concat(pageKeys(c));
        return out;
    }
    readonly property var currentKeys: pageKeys(pageLoader.item)
    readonly property bool pageEdited: currentKeys.length > 0 && Config.anyChanged(currentKeys.filter(k => !Config.fromNix([k])))

    Timer {
        id: confirmTimer

        interval: 4000
        onTriggered: root.confirmReset = false
    }

    name: "settings"
    align: "middle"
    // always start on the first page, unless a page was asked for (mochi ipc call settings open bar)
    onOpened: {
        page = Math.max(0, pageIndex(Ui.settingsPage));
        clearSearch();
        if (Ui.settingsQuery !== "") {
            search.text = Ui.settingsQuery;
            query = Ui.settingsQuery;
            Ui.settingsQuery = "";
        }
        Ui.settingsPage = "";
        flick.contentY = 0; // the same page as last time isn't reloaded, so its scroll would stay
    }

    // asked for a page while already open: go there
    Connections {
        target: Ui

        function onSettingsPageChanged(): void {
            const i = root.pageIndex(Ui.settingsPage);
            if (root.open && i >= 0) {
                root.page = i;
                Ui.settingsPage = "";
            }
        }
    }
    scrim: true
    contentWidth: Config.panels.settingsWidth
    contentHeight: Config.panels.settingsHeight

    // the pages in groups, a search over every setting, and the switch for advanced settings
    Item {
        id: rail

        width: 224
        height: parent.height

        Rectangle {
            id: searchBox

            x: root.pad
            y: root.pad
            width: rail.width - root.pad - Style.gapSm
            height: 40
            radius: height / 2
            color: Colors.field
            border.width: search.activeFocus ? 2 : 0
            border.color: Colors.primary

            Icon {
                id: searchIcon

                x: Style.gapMd
                anchors.verticalCenter: parent.verticalCenter
                icon: "search"
                size: 18
                color: Colors.surfaceVariantContent
            }

            TextInput {
                id: search

                anchors.left: searchIcon.right
                anchors.leftMargin: Style.gapSm
                anchors.right: clearSearchButton.left
                anchors.verticalCenter: parent.verticalCenter
                color: Colors.surfaceContent
                selectionColor: Colors.primary
                selectedTextColor: Colors.primaryContent
                font.family: Style.font
                font.pixelSize: Style.textMd
                clip: true
                selectByMouse: true
                onTextEdited: root.query = text
                // Esc clears the search first, then closes as usual
                Keys.onEscapePressed: event => {
                    event.accepted = text !== "";
                    root.clearSearch();
                }

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text === ""
                    text: "Search settings"
                    color: Colors.surfaceVariantContent
                }
            }

            IconButton {
                id: clearSearchButton

                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                visible: search.text !== ""
                size: 30
                icon: "close"
                onClicked: root.clearSearch()
            }
        }

        Flickable {
            id: railFlick

            anchors.top: searchBox.bottom
            anchors.topMargin: Style.gapSm
            anchors.bottom: advancedRow.top
            width: rail.width
            contentHeight: railColumn.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            WheelScroll {
                flickable: railFlick
            }

            Column {
                id: railColumn

                width: rail.width

                Repeater {
                    model: root.nav

                    Column {
                        id: tab

                        required property var modelData
                        required property int index
                        readonly property string kind: modelData.kind
                        readonly property string openParent: root.pages[root.page]?.parent ?? ""
                        readonly property bool expanded: kind === "parent" && openParent === modelData.id
                        readonly property bool shown: kind !== "child" || openParent === modelData.parent
                        readonly property bool current: kind !== "parent" && root.page === modelData.page && root.query === ""
                        readonly property bool startsGroup: index > 0 && modelData.group !== root.nav[index - 1].group

                        width: railColumn.width

                        MText {
                            visible: tab.startsGroup
                            x: root.pad + Style.gapMd
                            topPadding: Style.gapMd
                            bottomPadding: Style.gapXs
                            text: tab.modelData.group
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                            font.weight: Font.DemiBold
                        }

                        Item {
                            width: parent.width
                            height: tab.shown ? (tab.kind === "child" ? 34 : 38) : 0
                            visible: height > 0.5
                            clip: true

                            Behavior on height {
                                Anim {
                                    kind: "effect"
                                }
                            }

                            Rectangle {
                                x: root.pad + (tab.kind === "child" ? 22 : 0)
                                width: parent.width - x - Style.gapSm
                                height: (tab.kind === "child" ? 34 : 38) - 2
                                anchors.verticalCenter: parent.verticalCenter
                                radius: height / 2
                                color: tab.current ? Colors.selected : Colors.alpha(Colors.surfaceContent, hit.containsMouse ? 0.07 : 0)

                                Behavior on color {
                                    CAnim {}
                                }
                            }

                            IconLabel {
                                x: root.pad + Style.gapMd + (tab.kind === "child" ? 22 : 0)
                                anchors.verticalCenter: parent.verticalCenter
                                icon: tab.modelData.icon
                                iconSize: tab.kind === "child" ? 18 : 20
                                iconFill: tab.current || tab.expanded ? 1 : 0
                                slot: 22
                                gap: Style.gapMd
                                text: tab.modelData.label
                                color: tab.current ? Colors.selectedContent : Colors.surfaceContent
                                font.weight: tab.current || tab.expanded ? Font.DemiBold : Font.Medium
                                font.pixelSize: tab.kind === "child" ? Style.textSm : Style.textMd
                            }

                            // a parent's arrow: its sub-pages open below it
                            Icon {
                                visible: tab.kind === "parent"
                                anchors.right: parent.right
                                anchors.rightMargin: Style.gapSm + Style.gapMd
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "expand_more"
                                size: 18
                                color: Colors.surfaceVariantContent
                                rotation: tab.expanded ? 180 : 0

                                Spring on rotation {
                                    kind: "fast"
                                }
                            }

                            MouseArea {
                                id: hit

                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // a parent opens its first sub-page
                                onClicked: root.goTo(tab.modelData.page, "")
                            }
                        }
                    }
                }
            }
        }

        Item {
            id: advancedRow

            anchors.bottom: parent.bottom
            anchors.bottomMargin: root.pad
            x: root.pad
            width: rail.width - root.pad - Style.gapSm
            height: 44

            IconLabel {
                x: Style.gapMd
                anchors.verticalCenter: parent.verticalCenter
                icon: "construction"
                iconSize: 20
                slot: 22
                gap: Style.gapMd
                text: "Advanced"
                color: Colors.surfaceVariantContent
                font.weight: Font.Medium
            }

            // applied right away: showing or hiding every advanced section takes a frame or two
            // (~20 ms), which the switch rides out (its thumb slides on its own animation)
            MSwitch {
                id: advancedSwitch

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Config.appearance.advancedSettings
                onToggled: Config.appearance.advancedSettings = !Config.appearance.advancedSettings
            }
        }
    }

    Item {
        id: header

        anchors.left: rail.right
        y: root.pad
        width: parent.width - rail.width - root.pad
        height: 44

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.query !== "" ? "Search" : root.pathOf(root.page)
            font.pixelSize: Style.textXl
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.gapXs

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Config.undoValues !== null
                text: "Undo reset"
                icon: "redo"
                variant: "tonal"
                onClicked: Config.undoReset()
            }

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.pageEdited && Config.undoValues === null && root.query === ""
                text: "Reset page"
                icon: "undo"
                variant: "text"
                onClicked: Config.resetMany(root.currentKeys)
            }

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                text: "Edit file"
                icon: "edit_document"
                variant: "text"
                onClicked: {
                    Quickshell.execDetached(["xdg-open", Config.path]);
                    Ui.close();
                }
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                variant: "tonal"
                onClicked: Ui.close()
            }
        }
    }

    Flickable {
        id: flick

        anchors.top: header.bottom
        anchors.topMargin: Style.gapMd
        anchors.bottom: parent.bottom
        anchors.left: rail.right
        width: parent.width - rail.width - root.pad
        contentHeight: (pageLoader.item?.implicitHeight ?? 0) + root.pad + (advancedFold.visible ? advancedFold.height + Style.gapLg : 0)
        clip: true
        boundsBehavior: Flickable.DragOverBounds
        visible: root.query === ""

        WheelScroll {
            flickable: flick
        }

        Loader {
            id: pageLoader

            width: flick.width
            sourceComponent: root.components[root.page]
            // (read by the page's advanced sections)
            property bool showAdvanced: root.pageAdvanced
            // the hop moves the page in whole pixels: icons (native rendering) snap to the pixel
            // grid on their own and labels don't, so at a fraction of a pixel the icons sat a pixel
            // off their labels until the hop ended, then jumped back
            property real hop: 0
            readonly property real dpr: Window.window?.devicePixelRatio ?? 1

            y: Math.round(hop * dpr) / dpr

            onLoaded: {
                flick.contentY = 0;
                if (root.jumpLabel !== "")
                    jumpTimer.restart();
                if (root.ready) {
                    enter.restart();
                } else { // opening (back on the first page): the panel's own growing is enough
                    enter.stop();
                    pageLoader.hop = 0;
                    pageLoader.opacity = 1;
                }
            }

            // each page hops in from below (switching pages)
            ParallelAnimation {
                id: enter

                Anim {
                    target: pageLoader
                    property: "hop"
                    from: 24
                    to: 0
                    kind: "fast"
                }
                Anim {
                    target: pageLoader
                    property: "opacity"
                    from: 0
                    to: 1
                    kind: "effect"
                }
            }
        }

        // the page's advanced settings, without the switch that shows them on every page
        MButton {
            id: advancedFold

            x: Math.round((flick.width - width) / 2)
            y: pageLoader.y + (pageLoader.item?.implicitHeight ?? 0) + Style.gapLg
            visible: root.pageAdvancedCount > 0 && !Config.appearance.advancedSettings
            opacity: pageLoader.opacity
            text: root.pageAdvanced ? "Hide advanced options" : `Advanced options (${root.pageAdvancedCount})`
            icon: root.pageAdvanced ? "expand_less" : "tune"
            variant: "tonal"
            onClicked: {
                root.pageAdvanced = !root.pageAdvanced;
                if (root.pageAdvanced)
                    advancedTimer.restart();
            }
        }
    }

    // where a search result led: a soft glow on the setting that fades out
    Rectangle {
        id: flash

        parent: pageLoader
        z: -1
        radius: Style.radiusMd
        color: Colors.alpha(Colors.primary, 0.16)
        opacity: 0

        SequentialAnimation {
            id: flashAnim

            Anim {
                target: flash
                property: "opacity"
                to: 1
                kind: "effectFast"
            }
            PauseAnimation {
                duration: 700
            }
            Anim {
                target: flash
                property: "opacity"
                to: 0
                kind: "effectSlow"
            }
        }
    }

    // search results, in place of the page: links to pages whose name matches, then each page
    // with matching settings showing just those, working as they do there
    Flickable {
        id: resultsFlick

        visible: root.query !== ""
        anchors.top: header.bottom
        anchors.topMargin: Style.gapMd
        anchors.bottom: parent.bottom
        anchors.left: rail.right
        width: parent.width - rail.width - root.pad
        contentHeight: resultsColumn.height + root.pad
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        WheelScroll {
            flickable: resultsFlick
        }

        Column {
            id: resultsColumn

            width: parent.width
            spacing: Style.gapLg

            Flow {
                visible: root.pageLinks.length > 0
                width: parent.width
                spacing: Style.gapXs

                Repeater {
                    model: root.pageLinks

                    MButton {
                        required property int modelData

                        text: root.pathOf(modelData)
                        icon: root.pages[modelData]?.icon ?? "settings"
                        variant: "tonal"
                        buttonHeight: 32
                        onClicked: root.goTo(modelData, "")
                    }
                }
            }

            Repeater {
                // a new list on every search: the pages are built again with the new filter
                model: root.settledQuery === "" ? [] : root.livePages.map(i => ({
                            page: i,
                            query: root.settledQuery
                        }))

                Column {
                    id: block

                    required property var modelData
                    property bool empty: false

                    visible: !empty
                    width: resultsColumn.width
                    spacing: Style.gapSm

                    Item {
                        width: parent.width
                        height: 30

                        IconLabel {
                            x: Style.gapXs
                            anchors.verticalCenter: parent.verticalCenter
                            icon: root.pages[block.modelData.page]?.icon ?? "settings"
                            iconSize: 18
                            text: root.pathOf(block.modelData.page)
                            color: Colors.surfaceVariantContent
                            font.weight: Font.DemiBold
                        }

                        MButton {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            variant: "text"
                            buttonHeight: 28
                            text: "Open page"
                            icon: "arrow_forward"
                            onClicked: root.goTo(block.modelData.page, "")
                        }
                    }

                    // carries the search to the sections inside (Section.qml looks for it)
                    Item {
                        readonly property string searchQuery: block.modelData.query
                        readonly property string searchContext: root.pathOf(block.modelData.page)

                        width: parent.width
                        height: built.item?.implicitHeight ?? 0

                        Item {
                            id: putAside

                            visible: false
                        }

                        Loader {
                            id: built

                            width: parent.width
                            sourceComponent: root.components[block.modelData.page]
                            onLoaded: {
                                // what isn't a section (a page's own editor) stays out of the results
                                for (const c of Array.from(item.children))
                                    if (c.searchHidden === undefined)
                                        c.parent = putAside;
                                Qt.callLater(() => block.empty = !root.anyShown(built.item));
                            }
                        }
                    }
                }
            }

            MText {
                visible: root.shownResults.length === 0
                topPadding: Style.gapMd
                text: "Nothing found"
                color: Colors.surfaceVariantContent
            }

            // what's behind the advanced switch
            MButton {
                visible: root.results.length > root.shownResults.length
                variant: "text"
                text: `${root.results.length - root.shownResults.length} more in advanced settings`
                icon: "construction"
                onClicked: Config.appearance.advancedSettings = true
            }
        }
    }

    Component {
        id: colorsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "You"
                icon: "account_circle"

                SettingRow {
                    label: "Your picture"
                    description: "A picture of you for the lock screen and the bar (a file path)"
                    keys: ["appearance.avatar"]
                    wide: true

                    Row {
                        width: parent.width
                        spacing: Style.gapMd

                        Avatar {
                            size: 40
                        }

                        TextSetting {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 40 - Style.gapMd
                            value: Config.appearance.avatar
                            placeholder: "~/.face"
                            onCommitted: v => Config.appearance.avatar = v
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Colors"
                icon: "palette"

                SettingRow {
                    label: "Color style"
                    description: "Neutral: plain surfaces, solid accents, outlines. Tinted: Material 3's tinted containers."
                    keys: ["theme.palette"]

                    Choice {
                        value: Config.theme.palette
                        options: [
                            {
                                value: "crisp",
                                label: "Neutral"
                            },
                            {
                                value: "tonal",
                                label: "Tinted"
                            }
                        ]
                        onPicked: v => Config.theme.palette = v
                    }
                }

                SettingRow {
                    label: "Dark theme"
                    description: "Dark or light colors for the whole shell"
                    note: Rules.theme !== "" ? "An automation rule picks the theme right now" : Config.theme.modeFile !== "" ? "Your theme file decides it (below)" : ""
                    keys: ["theme.mode"]

                    MSwitch {
                        checked: Colors.dark
                        onToggled: Config.theme.mode = Colors.dark ? "light" : "dark"
                    }
                }

                SettingRow {
                    label: "Apps follow dark / light"
                    description: "Command run on every switch; {mode} becomes dark or light"
                    keys: ["theme.modeCommand"]
                    wide: true

                    TextSetting {
                        value: Config.theme.modeCommand
                        onCommitted: v => Config.theme.modeCommand = v
                    }
                }

                SettingRow {
                    label: "Follow dark / light from a file"
                    description: "A file holding dark or light, written by your own theme script. Empty = off."
                    keys: ["theme.modeFile"]
                    wide: true

                    TextSetting {
                        value: Config.theme.modeFile
                        placeholder: "~/.local/state/theme-mode.txt"
                        onCommitted: v => Config.theme.modeFile = v
                    }
                }

                SettingRow {
                    label: "Color source"
                    description: Config.theme.source === "wallpaper" ? (Colors.wallpaper.replace(new RegExp(`^${Quickshell.env("HOME")}(?=/)`), "~") || "No wallpaper found") : Config.theme.source === "preset" ? "Pick a theme below" : "Pick a seed color below"
                    keys: ["theme.source"]
                    // ~ for home, like the other paths on this page

                    Choice {
                        value: Config.theme.source
                        options: [
                            {
                                value: "wallpaper",
                                label: "Wallpaper"
                            },
                            {
                                value: "color",
                                label: "Color"
                            },
                            {
                                value: "preset",
                                label: "Theme"
                            }
                        ]
                        onPicked: v => Config.theme.source = v
                    }
                }

                SettingRow {
                    visible: Config.theme.source === "color"
                    label: "Seed color"
                    description: "The color the palette is built from"
                    keys: ["theme.seedColor"]

                    Row {
                        spacing: Style.gapXs

                        Repeater {
                            model: root.seeds

                            Rectangle {
                                id: swatch

                                required property string modelData
                                readonly property bool chosen: Config.theme.seedColor.toLowerCase() === modelData

                                width: 28
                                height: 28
                                radius: chosen ? Style.radiusXs * 1.4 : 14
                                color: modelData
                                border.width: chosen ? 2 : 0
                                border.color: Colors.surfaceContent
                                scale: swatchHit.pressed ? 0.8 : 1

                                MouseArea {
                                    id: swatchHit

                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Config.theme.seedColor = swatch.modelData
                                }

                                Behavior on radius {
                                    Anim {
                                        kind: "fast"
                                    }
                                }
                                Behavior on scale {
                                    Anim {
                                        kind: "press"
                                    }
                                }
                            }
                        }
                    }
                }

                SettingRow {
                    visible: Config.theme.source === "preset"
                    label: "Theme"
                    description: "A ready-made color theme, in its dark or light version"
                    keys: ["theme.preset"]
                    wide: true

                    ThemePicker {}
                }

                SettingRow {
                    visible: Config.theme.source !== "preset"
                    label: "Palette style"
                    description: "How the colors are drawn from the source: calm, vivid, playful..."
                    keys: ["theme.scheme"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["scheme-tonal-spot", "Tonal"], ["scheme-content", "Content"], ["scheme-expressive", "Expressive"], ["scheme-vibrant", "Vibrant"], ["scheme-fidelity", "Fidelity"], ["scheme-rainbow", "Rainbow"], ["scheme-fruit-salad", "Fruit salad"], ["scheme-neutral", "Neutral"], ["scheme-monochrome", "Mono"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                variant: Config.theme.scheme === modelData[0] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.theme.scheme = modelData[0]
                            }
                        }
                    }
                }

                SettingRow {
                    visible: Config.theme.source !== "preset"
                    label: "Contrast"
                    description: "Higher makes text and outlines stand out more"
                    keys: ["theme.contrast"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.theme.contrast
                        from: -1
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.theme.contrast = v
                    }
                }

                SettingRow {
                    visible: Config.theme.source === "wallpaper"
                    label: "Colors from this picture"
                    description: "Empty: from the wallpaper you have on"
                    keys: ["theme.wallpaper"]
                    wide: true

                    TextSetting {
                        value: Config.theme.wallpaper
                        placeholder: "The wallpaper"
                        onCommitted: v => Config.theme.wallpaper = v.trim()
                    }
                }
            }

            Section {
                width: parent.width
                title: "Other apps"
                icon: "format_paint"

                SettingRow {
                    label: "Color other apps"
                    description: "GTK, Qt and terminals get the shell's colors. You add one line to each app's own config, once."
                    keys: ["theme.apps"]
                    wide: true

                    AppColorList {}
                }
            }

            Section {
                width: parent.width
                title: "Color templates"
                icon: "description"
                advanced: true

                SettingRow {
                    label: "Your own templates"
                    description: "Any text file with color names in it, written out with the shell's colors"
                    keys: ["theme.templates"]
                    wide: true

                    ColorTemplates {}
                }
            }
        }
    }

    Component {
        id: shapePage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Shape & size"
                icon: "rounded_corner"

                SettingRow {
                    label: "Roundness"
                    description: "How round every corner is: panels, cards, buttons"
                    keys: ["appearance.rounding"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.rounding
                        from: 0
                        to: 1.6
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.appearance.rounding = v
                    }
                }

                SettingRow {
                    label: "Text size"
                    description: "Scales all text in the shell"
                    keys: ["appearance.fontScale"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.fontScale
                        from: 0.8
                        to: 1.4
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.appearance.fontScale = v
                    }
                }

                SettingRow {
                    label: "Interface size"
                    description: "How roomy everything is: the space in and between panels, cards and rows"
                    keys: ["appearance.spacing"]

                    Choice {
                        options: [
                            {
                                value: 0.85,
                                label: "Compact"
                            },
                            {
                                value: 1,
                                label: "Comfortable"
                            },
                            {
                                value: 1.15,
                                label: "Spacious"
                            }
                        ]
                        value: Config.appearance.spacing
                        onPicked: v => Config.appearance.spacing = v
                    }
                }

                SettingRow {
                    label: "Panel opacity"
                    description: "Panels, popups, dock and the on-screen display. The bar has its own opacity on the Bar page."
                    keys: ["appearance.panelOpacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.panelOpacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.appearance.panelOpacity = v
                    }
                }

                SettingRow {
                    label: "Blur behind the shell"
                    description: "Hyprland blurs what's behind the bar and panels when they're see-through"
                    keys: ["appearance.blur"]

                    MSwitch {
                        checked: Config.appearance.blur
                        onToggled: Config.appearance.blur = !Config.appearance.blur
                    }
                }

                SettingRow {
                    label: "Panel shadows"
                    description: "A soft shadow under panels and popups"
                    keys: ["appearance.shadows"]

                    MSwitch {
                        checked: Config.appearance.shadows
                        onToggled: Config.appearance.shadows = !Config.appearance.shadows
                    }
                }

                SettingRow {
                    label: "Rounded screen corners"
                    description: "Rounds off your screen's corners; 0 turns them off"
                    keys: ["appearance.screenCorners"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.screenCorners
                        from: 0
                        to: 40
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.appearance.screenCorners = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Font"
                    description: "Any installed font; empty is Google Sans Flex, which comes with mochi"
                    keys: ["appearance.fontFamily"]
                    wide: true

                    TextSetting {
                        value: Config.appearance.fontFamily
                        placeholder: `Auto: ${Style.font}`
                        onCommitted: v => Config.appearance.fontFamily = v.trim()
                    }
                }

                SettingRow {
                    label: "Monospace font"
                    description: "For paths, commands and code"
                    keys: ["appearance.monoFamily"]
                    wide: true

                    TextSetting {
                        value: Config.appearance.monoFamily
                        placeholder: `Auto: ${Style.mono}`
                        onCommitted: v => Config.appearance.monoFamily = v.trim()
                    }
                }
            }

            Section {
                width: parent.width
                title: "Exact values"
                icon: "tune"
                advanced: true

                SettingRow {
                    label: "Spacing"
                    description: "Scales the room around and between things, everywhere"
                    keys: ["appearance.spacing"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.spacing
                        from: 0.6
                        to: 1.6
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.appearance.spacing = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Blur details"
                icon: "blur_on"
                advanced: true

                SettingRow {
                    label: "Bar blurs only the wallpaper"
                    description: "Faster: the bar blurs your wallpaper, not the windows behind it. Applies after mochi restarts."
                    keys: ["appearance.barXray"]

                    MSwitch {
                        checked: Config.appearance.barXray
                        onToggled: Config.appearance.barXray = !Config.appearance.barXray
                    }
                }

                SettingRow {
                    label: "Panels blur only the wallpaper"
                    description: "Off: panels blur the windows behind them. Applies to panels opened after the change."
                    keys: ["appearance.panelXray"]

                    MSwitch {
                        checked: Config.appearance.panelXray
                        onToggled: Config.appearance.panelXray = !Config.appearance.panelXray
                    }
                }
            }

            Section {
                width: parent.width
                title: "Text sizes"
                icon: "format_size"
                advanced: true

                SettingRow {
                    label: "Extra small"
                    description: "Captions, hints, badges"
                    keys: ["appearance.text.xs"]

                    Stepper {
                        value: Config.appearance.text.xs
                        from: 6
                        to: 24
                        step: 0.5
                        suffix: "px"
                        onMoved: v => Config.appearance.text.xs = v
                    }
                }

                SettingRow {
                    label: "Small"
                    description: "Secondary text"
                    keys: ["appearance.text.sm"]

                    Stepper {
                        value: Config.appearance.text.sm
                        from: 6
                        to: 26
                        step: 0.5
                        suffix: "px"
                        onMoved: v => Config.appearance.text.sm = v
                    }
                }

                SettingRow {
                    label: "Medium"
                    description: "Most text"
                    keys: ["appearance.text.md"]

                    Stepper {
                        value: Config.appearance.text.md
                        from: 8
                        to: 30
                        step: 0.5
                        suffix: "px"
                        onMoved: v => Config.appearance.text.md = v
                    }
                }

                SettingRow {
                    label: "Large"
                    description: "Card titles"
                    keys: ["appearance.text.lg"]

                    Stepper {
                        value: Config.appearance.text.lg
                        from: 8
                        to: 36
                        step: 0.5
                        suffix: "px"
                        onMoved: v => Config.appearance.text.lg = v
                    }
                }

                SettingRow {
                    label: "Extra large"
                    description: "Panel titles"
                    keys: ["appearance.text.xl"]

                    Stepper {
                        value: Config.appearance.text.xl
                        from: 10
                        to: 48
                        step: 0.5
                        suffix: "px"
                        onMoved: v => Config.appearance.text.xl = v
                    }
                }

                SettingRow {
                    label: "Huge"
                    description: "Big numbers"
                    keys: ["appearance.text.xxl"]

                    Stepper {
                        value: Config.appearance.text.xxl
                        from: 12
                        to: 64
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.text.xxl = v
                    }
                }

                SettingRow {
                    label: "Giant"
                    description: "Clocks"
                    keys: ["appearance.text.huge"]

                    Stepper {
                        value: Config.appearance.text.huge
                        from: 16
                        to: 96
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.text.huge = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Gaps"
                icon: "width"
                advanced: true

                SettingRow {
                    label: "Extra small"
                    description: "Between tightly packed things, like an icon and its badge"
                    keys: ["appearance.gaps.xs"]

                    Stepper {
                        value: Config.appearance.gaps.xs
                        from: 0
                        to: 16
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.xs = v
                    }
                }

                SettingRow {
                    label: "Small"
                    description: "Between related items in a row"
                    keys: ["appearance.gaps.sm"]

                    Stepper {
                        value: Config.appearance.gaps.sm
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.sm = v
                    }
                }

                SettingRow {
                    label: "Medium"
                    description: "Most padding inside panels and cards"
                    keys: ["appearance.gaps.md"]

                    Stepper {
                        value: Config.appearance.gaps.md
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.md = v
                    }
                }

                SettingRow {
                    label: "Large"
                    description: "Between cards and groups"
                    keys: ["appearance.gaps.lg"]

                    Stepper {
                        value: Config.appearance.gaps.lg
                        from: 0
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.lg = v
                    }
                }

                SettingRow {
                    label: "Extra large"
                    description: "Panel edges"
                    keys: ["appearance.gaps.xl"]

                    Stepper {
                        value: Config.appearance.gaps.xl
                        from: 0
                        to: 56
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.xl = v
                    }
                }

                SettingRow {
                    label: "Button icon to its text"
                    description: "In buttons with an icon and a label"
                    keys: ["appearance.gaps.buttonIcon"]

                    Stepper {
                        value: Config.appearance.gaps.buttonIcon
                        from: 0
                        to: 16
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.buttonIcon = v
                    }
                }

                SettingRow {
                    label: "Title icon to its text"
                    description: "Section titles, menu rows"
                    keys: ["appearance.gaps.titleIcon"]

                    Stepper {
                        value: Config.appearance.gaps.titleIcon
                        from: 0
                        to: 16
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.titleIcon = v
                    }
                }

                SettingRow {
                    label: "App icon to its name"
                    description: "Rows with app icons"
                    keys: ["appearance.gaps.appIcon"]

                    Stepper {
                        value: Config.appearance.gaps.appIcon
                        from: 0
                        to: 16
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.appIcon = v
                    }
                }

                SettingRow {
                    label: "Tile icon to its text"
                    description: "Control center tiles"
                    keys: ["appearance.gaps.tileIcon"]

                    Stepper {
                        value: Config.appearance.gaps.tileIcon
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.tileIcon = v
                    }
                }

                SettingRow {
                    label: "Launcher icon to its name"
                    description: "In the launcher's results"
                    keys: ["appearance.gaps.launcherIcon"]

                    Stepper {
                        value: Config.appearance.gaps.launcherIcon
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.gaps.launcherIcon = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Corners"
                icon: "rounded_corner"
                advanced: true

                SettingRow {
                    label: "Extra small"
                    description: "Tiny badges"
                    keys: ["appearance.corners.xs"]

                    Stepper {
                        value: Config.appearance.corners.xs
                        from: 0
                        to: 30
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.corners.xs = v
                    }
                }

                SettingRow {
                    label: "Small"
                    description: "Fields, small buttons"
                    keys: ["appearance.corners.sm"]

                    Stepper {
                        value: Config.appearance.corners.sm
                        from: 0
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.corners.sm = v
                    }
                }

                SettingRow {
                    label: "Medium"
                    description: "Tiles, list rows"
                    keys: ["appearance.corners.md"]

                    Stepper {
                        value: Config.appearance.corners.md
                        from: 0
                        to: 50
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.corners.md = v
                    }
                }

                SettingRow {
                    label: "Large"
                    description: "Cards"
                    keys: ["appearance.corners.lg"]

                    Stepper {
                        value: Config.appearance.corners.lg
                        from: 0
                        to: 60
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.corners.lg = v
                    }
                }

                SettingRow {
                    label: "Extra large"
                    description: "Big cards, the dock"
                    keys: ["appearance.corners.xl"]

                    Stepper {
                        value: Config.appearance.corners.xl
                        from: 0
                        to: 80
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.appearance.corners.xl = v
                    }
                }
            }
        }
    }

    Component {
        id: panelsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Panels"
                icon: "web_asset"
                advanced: true

                SettingRow {
                    label: "Distance from the bar"
                    description: "Gap between the bar and a panel that opens from it"
                    keys: ["panels.gap"]

                    Stepper {
                        value: Config.panels.gap
                        from: 0
                        to: 60
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.panels.gap = v
                    }
                }

                SettingRow {
                    label: "Distance from the screen edge"
                    description: "Panels never come closer to the screen's edges than this"
                    keys: ["panels.edge"]

                    Stepper {
                        value: Config.panels.edge
                        from: 0
                        to: 60
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.panels.edge = v
                    }
                }

                SettingRow {
                    label: "Corner radius"
                    description: "How round the panels' corners are"
                    keys: ["panels.radius"]

                    Stepper {
                        value: Config.panels.radius
                        from: 0
                        to: 80
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.panels.radius = v
                    }
                }

                SettingRow {
                    label: "Control center width"
                    description: "How wide the control center opens"
                    keys: ["panels.controlWidth"]

                    Stepper {
                        value: Config.panels.controlWidth
                        from: 320
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.controlWidth = v
                    }
                }

                SettingRow {
                    label: "Calendar width"
                    description: "How wide the calendar opens"
                    keys: ["panels.calendarWidth"]

                    Stepper {
                        value: Config.panels.calendarWidth
                        from: 300
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.calendarWidth = v
                    }
                }

                SettingRow {
                    label: "Weather width"
                    description: "How wide the weather panel opens"
                    keys: ["panels.weatherWidth"]

                    Stepper {
                        value: Config.panels.weatherWidth
                        from: 300
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.weatherWidth = v
                    }
                }

                SettingRow {
                    label: "Media player width"
                    description: "How wide the media player opens"
                    keys: ["panels.mediaWidth"]

                    Stepper {
                        value: Config.panels.mediaWidth
                        from: 320
                        to: 900
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.mediaWidth = v
                    }
                }

                SettingRow {
                    label: "System monitor width"
                    description: "How wide the CPU and memory panel opens"
                    keys: ["panels.systemWidth"]

                    Stepper {
                        value: Config.panels.systemWidth
                        from: 400
                        to: 1200
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.systemWidth = v
                    }
                }

                SettingRow {
                    label: "System monitor height"
                    description: "How tall the CPU and memory panel opens"
                    keys: ["panels.systemHeight"]

                    Stepper {
                        value: Config.panels.systemHeight
                        from: 400
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.systemHeight = v
                    }
                }

                SettingRow {
                    label: "Settings width"
                    description: "How wide this window is"
                    keys: ["panels.settingsWidth"]

                    Stepper {
                        value: Config.panels.settingsWidth
                        from: 700
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.settingsWidth = v
                    }
                }

                SettingRow {
                    label: "Settings height"
                    description: "How tall this window is"
                    keys: ["panels.settingsHeight"]

                    Stepper {
                        value: Config.panels.settingsHeight
                        from: 500
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.settingsHeight = v
                    }
                }

                SettingRow {
                    label: "Notes width"
                    description: "How wide the to-do and notes panel opens"
                    keys: ["panels.notesWidth"]

                    Stepper {
                        value: Config.panels.notesWidth
                        from: 320
                        to: 900
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.notesWidth = v
                    }
                }

                SettingRow {
                    label: "Notes height"
                    description: "The tallest the to-do and notes panel grows"
                    keys: ["panels.notesHeight"]

                    Stepper {
                        value: Config.panels.notesHeight
                        from: 400
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.notesHeight = v
                    }
                }

                SettingRow {
                    label: "Keybinds width"
                    description: "How wide the keybind cheat sheet opens"
                    keys: ["panels.keybindsWidth"]

                    Stepper {
                        value: Config.panels.keybindsWidth
                        from: 500
                        to: 1800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.keybindsWidth = v
                    }
                }

                SettingRow {
                    label: "Keybinds height"
                    description: "How tall the keybind cheat sheet opens"
                    keys: ["panels.keybindsHeight"]

                    Stepper {
                        value: Config.panels.keybindsHeight
                        from: 400
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.keybindsHeight = v
                    }
                }

                SettingRow {
                    label: "Welcome width"
                    description: "How wide the welcome steps open"
                    keys: ["panels.welcomeWidth"]

                    Stepper {
                        value: Config.panels.welcomeWidth
                        from: 480
                        to: 1200
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.welcomeWidth = v
                    }
                }

                SettingRow {
                    label: "Welcome height"
                    description: "How tall the welcome steps open"
                    keys: ["panels.welcomeHeight"]

                    Stepper {
                        value: Config.panels.welcomeHeight
                        from: 400
                        to: 1000
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.welcomeHeight = v
                    }
                }

                SettingRow {
                    label: "Tray menu width"
                    description: "How wide tray icons' menus open"
                    keys: ["panels.trayMenuWidth"]

                    Stepper {
                        value: Config.panels.trayMenuWidth
                        from: 180
                        to: 600
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.trayMenuWidth = v
                    }
                }

                SettingRow {
                    label: "Keyboard layouts width"
                    description: "How wide the keyboard layout list opens"
                    keys: ["panels.layoutsWidth"]

                    Stepper {
                        value: Config.panels.layoutsWidth
                        from: 180
                        to: 600
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.layoutsWidth = v
                    }
                }

                SettingRow {
                    label: "Screen time width"
                    description: "How wide the screen time panel opens"
                    keys: ["panels.screenTimeWidth"]

                    Stepper {
                        value: Config.panels.screenTimeWidth
                        from: 320
                        to: 900
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.screenTimeWidth = v
                    }
                }

                SettingRow {
                    label: "Screen time height"
                    description: "The tallest the screen time panel grows"
                    keys: ["panels.screenTimeHeight"]

                    Stepper {
                        value: Config.panels.screenTimeHeight
                        from: 300
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.screenTimeHeight = v
                    }
                }

                SettingRow {
                    label: "Screen text width"
                    description: "How wide the screen tools' read and translate panel opens"
                    keys: ["panels.snipWidth"]

                    Stepper {
                        value: Config.panels.snipWidth
                        from: 400
                        to: 1200
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.snipWidth = v
                    }
                }
            }
        }
    }

    Component {
        id: motionPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Animations"
                icon: "animation"

                MotionPreview {
                    width: parent.width
                }

                SettingRow {
                    label: "Animations"
                    description: "Off: everything appears and disappears at once"
                    keys: ["animation.enabled"]

                    MSwitch {
                        checked: Config.animation.enabled
                        onToggled: Config.animation.enabled = !Config.animation.enabled
                    }
                }

                SettingRow {
                    label: "Bounce"
                    description: "How much things overshoot and settle: panels, the workspace pill, buttons"
                    keys: ["animation.bounce"]

                    Choice {
                        options: [
                            {
                                value: 0.5,
                                label: "Calm"
                            },
                            {
                                value: 1.2,
                                label: "Balanced"
                            },
                            {
                                value: 2,
                                label: "Playful"
                            }
                        ]
                        value: Config.animation.bounce
                        onPicked: v => Config.animation.bounce = v
                    }
                }

                SettingRow {
                    label: "Speed"
                    description: "How quickly everything moves"
                    keys: ["animation.speed"]

                    Choice {
                        options: [
                            {
                                value: 0.75,
                                label: "Slower"
                            },
                            {
                                value: 1,
                                label: "Normal"
                            },
                            {
                                value: 1.35,
                                label: "Faster"
                            }
                        ]
                        value: Config.animation.speed
                        onPicked: v => Config.animation.speed = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Exact values"
                icon: "tune"
                advanced: true

                SettingRow {
                    label: "Bounciness"
                    description: "0 is calm, 1 is Material 3 Expressive, 2 and up is pure jelly"
                    keys: ["animation.bounce"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.animation.bounce
                        from: 0
                        to: 3
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.animation.bounce = v
                    }
                }

                SettingRow {
                    label: "Speed multiplier"
                    description: "Above 1 is faster, below 1 slower"
                    keys: ["animation.speed"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.animation.speed
                        from: 0.4
                        to: 2.5
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.animation.speed = v
                    }
                }

                SettingRow {
                    label: "Longest bounce"
                    description: "The farthest anything swings past where it stops, so long moves don't fling"
                    keys: ["animation.overshoot"]

                    Stepper {
                        value: Config.animation.overshoot
                        from: 0
                        to: 100
                        step: 1
                        suffix: " px"
                        onMoved: v => Config.animation.overshoot = v
                    }
                }

                SettingRow {
                    label: "Scroll per wheel notch"
                    description: "How far a list moves for each click of the mouse wheel"
                    keys: ["animation.scrollStep"]

                    Stepper {
                        value: Config.animation.scrollStep
                        from: 8
                        to: 400
                        step: 4
                        suffix: " px"
                        onMoved: v => Config.animation.scrollStep = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Timing"
                icon: "timer"
                advanced: true

                SettingRow {
                    label: "Quick moves"
                    description: "Hover, toggles, small things"
                    keys: ["animation.timing.fast"]

                    Stepper {
                        value: Config.animation.timing.fast
                        from: 0
                        to: 2000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.fast = v
                    }
                }

                SettingRow {
                    label: "Moves"
                    description: "Panels opening"
                    keys: ["animation.timing.normal"]

                    Stepper {
                        value: Config.animation.timing.normal
                        from: 0
                        to: 2000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.normal = v
                    }
                }

                SettingRow {
                    label: "Slow moves"
                    description: "Big moves, the workspace pill"
                    keys: ["animation.timing.slow"]

                    Stepper {
                        value: Config.animation.timing.slow
                        from: 0
                        to: 3000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.slow = v
                    }
                }

                SettingRow {
                    label: "Panels closing"
                    description: "How long a panel takes to shrink away"
                    keys: ["animation.timing.close"]

                    Stepper {
                        value: Config.animation.timing.close
                        from: 0
                        to: 1500
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.close = v
                    }
                }

                SettingRow {
                    label: "Popups closing"
                    description: "Notifications and the on-screen display going away"
                    keys: ["animation.timing.exit"]

                    Stepper {
                        value: Config.animation.timing.exit
                        from: 0
                        to: 1500
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.exit = v
                    }
                }

                SettingRow {
                    label: "Emphasized moves"
                    description: "Big entrances, like the dock's launch hop"
                    keys: ["animation.timing.emphasized"]

                    Stepper {
                        value: Config.animation.timing.emphasized
                        from: 0
                        to: 2000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.emphasized = v
                    }
                }

                SettingRow {
                    label: "Press squish"
                    description: "How quickly buttons squish when pressed"
                    keys: ["animation.timing.press"]

                    Stepper {
                        value: Config.animation.timing.press
                        from: 0
                        to: 1000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.press = v
                    }
                }

                SettingRow {
                    label: "Quick fades"
                    description: "Small things fading in and out"
                    keys: ["animation.timing.fadeFast"]

                    Stepper {
                        value: Config.animation.timing.fadeFast
                        from: 0
                        to: 1000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.fadeFast = v
                    }
                }

                SettingRow {
                    label: "Fades"
                    description: "Colors, opacity"
                    keys: ["animation.timing.fade"]

                    Stepper {
                        value: Config.animation.timing.fade
                        from: 0
                        to: 1000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.fade = v
                    }
                }

                SettingRow {
                    label: "Slow fades"
                    description: "Large fades, like backdrops"
                    keys: ["animation.timing.fadeSlow"]

                    Stepper {
                        value: Config.animation.timing.fadeSlow
                        from: 0
                        to: 1500
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.animation.timing.fadeSlow = v
                    }
                }
            }
        }
    }

    Component {
        id: wallpaperPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Wallpaper"
                icon: "wallpaper"

                SettingRow {
                    label: "Folder"
                    description: "Where the wallpaper picker looks for pictures"
                    keys: ["wallpaper.dir"]
                    wide: true

                    TextSetting {
                        value: Config.wallpaper.dir
                        onCommitted: v => Config.wallpaper.dir = v
                    }
                }

                SettingRow {
                    label: "Each screen its own"
                    description: "The picker sets the picture on the screen it's open on, not on all of them"
                    keys: ["wallpaper.perMonitor"]

                    MSwitch {
                        checked: Config.wallpaper.perMonitor
                        onToggled: Config.wallpaper.perMonitor = !Config.wallpaper.perMonitor
                    }
                }

                SettingRow {
                    label: "Set command"
                    description: "{path} becomes the picture"
                    keys: ["wallpaper.command"]
                    wide: true

                    TextSetting {
                        value: Config.wallpaper.command
                        onCommitted: v => Config.wallpaper.command = v
                    }
                }

                SettingRow {
                    label: "Set command for one screen"
                    description: "Used when each screen has its own: {monitor} becomes the screen's name"
                    keys: ["wallpaper.monitorCommand"]
                    visible: Config.wallpaper.perMonitor
                    wide: true

                    TextSetting {
                        value: Config.wallpaper.monitorCommand
                        onCommitted: v => Config.wallpaper.monitorCommand = v
                    }
                }

                SettingRow {
                    label: "Picker columns"
                    description: "Pictures per row in the wallpaper picker"
                    keys: ["wallpaper.columns"]

                    Stepper {
                        value: Config.wallpaper.columns
                        from: 2
                        to: 8
                        step: 1
                        suffix: ""
                        onMoved: v => Config.wallpaper.columns = v
                    }
                }

                SettingRow {
                    label: "Current wallpaper file"
                    description: "A file holding the current wallpaper's path, if your wallpaper tool writes one"
                    keys: ["theme.wallpaperFile"]
                    wide: true

                    TextSetting {
                        value: Config.theme.wallpaperFile
                        placeholder: "~/.local/state/wallpaper.txt"
                        onCommitted: v => Config.theme.wallpaperFile = v.trim()
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Picker width"
                    description: "How wide the wallpaper picker opens"
                    keys: ["wallpaper.pickerWidth"]

                    Stepper {
                        value: Config.wallpaper.pickerWidth
                        from: 500
                        to: 2000
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.wallpaper.pickerWidth = v
                    }
                }

                SettingRow {
                    label: "Picker height"
                    description: "How tall the wallpaper picker opens"
                    keys: ["wallpaper.pickerHeight"]

                    Stepper {
                        value: Config.wallpaper.pickerHeight
                        from: 400
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.wallpaper.pickerHeight = v
                    }
                }
            }
        }
    }

    Component {
        id: desktopPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Desktop widgets"
                icon: "widgets"

                SettingRow {
                    label: "Desktop widgets"
                    description: "Clocks, weather, calendar and more on the wallpaper, under your windows"
                    keys: ["desktop.enabled"]

                    MSwitch {
                        checked: Config.desktop.enabled
                        onToggled: Config.desktop.enabled = !Config.desktop.enabled
                    }
                }

                SettingRow {
                    visible: Config.desktop.enabled
                    label: "Arrange on the desktop"
                    description: "Widgets float above your windows: drag to move, scroll to resize"

                    MButton {
                        text: "Arrange"
                        icon: "drag_pan"
                        variant: "filled"
                        onClicked: {
                            Ui.close();
                            Desktop.editing = true;
                        }
                    }
                }

                SettingRow {
                    visible: Config.desktop.enabled
                    label: "Widgets"
                    description: "The widgets on your desktop: add, remove and set them up"
                    keys: ["desktop.widgets"]
                    wide: true

                    DesktopWidgetList {}
                }

                SettingRow {
                    visible: Config.desktop.enabled
                    label: "Snap to a grid of"
                    description: "While arranging, widgets move in steps of this size"
                    keys: ["desktop.grid"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.desktop.grid
                        from: 1
                        to: 64
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.desktop.grid = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Note width"
                    description: "Before each widget's own scale"
                    keys: ["desktop.noteWidth"]

                    Stepper {
                        value: Config.desktop.noteWidth
                        from: 160
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.desktop.noteWidth = v
                    }
                }

                SettingRow {
                    label: "To-do width"
                    description: "Before each widget's own scale"
                    keys: ["desktop.todoWidth"]

                    Stepper {
                        value: Config.desktop.todoWidth
                        from: 160
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.desktop.todoWidth = v
                    }
                }

                SettingRow {
                    label: "Weather width"
                    description: "Before each widget's own scale"
                    keys: ["desktop.weatherWidth"]

                    Stepper {
                        value: Config.desktop.weatherWidth
                        from: 160
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.desktop.weatherWidth = v
                    }
                }

                SettingRow {
                    label: "Media width"
                    description: "Before each widget's own scale"
                    keys: ["desktop.mediaWidth"]

                    Stepper {
                        value: Config.desktop.mediaWidth
                        from: 200
                        to: 900
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.desktop.mediaWidth = v
                    }
                }

                SettingRow {
                    label: "Visualizer width"
                    description: "Before each widget's own scale"
                    keys: ["desktop.visualizerWidth"]

                    Stepper {
                        value: Config.desktop.visualizerWidth
                        from: 160
                        to: 1200
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.desktop.visualizerWidth = v
                    }
                }

                SettingRow {
                    label: "Visualizer height"
                    description: "Before each widget's own scale"
                    keys: ["desktop.visualizerHeight"]

                    Stepper {
                        value: Config.desktop.visualizerHeight
                        from: 40
                        to: 600
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.desktop.visualizerHeight = v
                    }
                }
            }
        }
    }

    Component {
        id: barPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Shape"
                icon: "toolbar"

                SettingRow {
                    label: "Style"
                    description: "Islands: groups of modules. Floating: one bar off the edge. Solid: edge to edge"
                    note: root.barOwn("style")
                    keys: ["bar.style"]

                    Choice {
                        value: Config.bar.style
                        options: [
                            {
                                value: "islands",
                                label: "Islands"
                            },
                            {
                                value: "floating",
                                label: "Floating"
                            },
                            {
                                value: "solid",
                                label: "Solid"
                            }
                        ]
                        onPicked: v => Config.bar.style = v
                    }
                }

                SettingRow {
                    label: "Separate pills"
                    description: "Each module in a pill of its own (a small island each on an islands bar); the links in the bar layout join neighbours into one"
                    keys: ["bar.pills"]

                    MSwitch {
                        checked: Config.bar.pills
                        onToggled: Config.bar.pills = !Config.bar.pills
                    }
                }

                SettingRow {
                    label: "Position"
                    description: "The screen edge it sits on; on the left or right the modules stack"
                    note: root.barOwn("position")
                    keys: ["bar.position"]

                    Choice {
                        value: Config.bar.position
                        options: [
                            {
                                value: "top",
                                label: "Top"
                            },
                            {
                                value: "bottom",
                                label: "Bottom"
                            },
                            {
                                value: "left",
                                label: "Left"
                            },
                            {
                                value: "right",
                                label: "Right"
                            }
                        ]
                        onPicked: v => Config.bar.position = v
                    }
                }

                SettingRow {
                    label: "Bar size"
                    description: "How roomy the bar is: its height, icons and the space around modules"
                    note: root.barOwn("height")
                    keys: root.barDensityKeys.map(k => `bar.${k}`)

                    Choice {
                        options: ["Compact", "Comfortable", "Spacious"].map(n => ({
                                    value: n,
                                    label: n
                                }))
                        value: root.barDensity
                        onPicked: v => root.setBarDensity(v)
                    }
                }

                SettingRow {
                    label: "Distance from the edge"
                    description: "Gap between the bar and the screen's edge (islands and floating)"
                    note: root.barOwn("margin")
                    keys: ["bar.margin"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.margin
                        from: 0
                        to: 24
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.margin = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Fully rounded"
                    description: "Round ends, like a pill"
                    keys: ["bar.radius"]

                    MSwitch {
                        checked: Config.bar.radius < 0
                        onToggled: Config.bar.radius = Config.bar.radius < 0 ? 12 : -1
                    }
                }

                SettingRow {
                    visible: Config.bar.radius >= 0
                    label: "Corner radius"
                    description: "How round the corners are"
                    keys: ["bar.radius"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Math.max(0, Config.bar.radius)
                        from: 0
                        to: 30
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.radius = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Exact sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Height"
                    description: "How thick the bar is"
                    note: root.barOwn("height")
                    keys: ["bar.height"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.height
                        from: 28
                        to: 60
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.height = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Space inside the bar"
                    description: "Between the bar's (or an island's) ends and its first and last module"
                    keys: ["bar.padding"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.padding
                        from: 0
                        to: 16
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.padding = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Space between modules"
                    description: "Gap between neighbouring modules"
                    keys: ["bar.spacing"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.spacing
                        from: 0
                        to: 16
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.spacing = Math.round(v)
                    }
                }

                SettingRow {
                    visible: Config.bar.pills
                    label: "Space between pills"
                    description: "Gap between the modules' own pills"
                    keys: ["bar.pillGap"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.pillGap
                        from: 0
                        to: 16
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.pillGap = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Space around module pills"
                    description: "Above and below each module's background; more makes the pills slimmer"
                    keys: ["bar.chipInset"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.chipInset
                        from: 0
                        to: 10
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.chipInset = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Look"
                icon: "format_paint"

                SettingRow {
                    label: "Background"
                    description: "The bar's color: a theme color or your own"
                    keys: ["bar.background"]
                    wide: true

                    Choice {
                        value: Config.bar.background
                        options: [
                            {
                                value: "surface",
                                label: "Surface"
                            },
                            {
                                value: "surfaceContainer",
                                label: "Container"
                            },
                            {
                                value: "surfaceContainerHighest",
                                label: "High"
                            },
                            {
                                value: "secondaryContainer",
                                label: "Tinted"
                            },
                            {
                                value: "primaryContainer",
                                label: "Accent"
                            }
                        ]
                        onPicked: v => Config.bar.background = v
                    }
                }

                SettingRow {
                    label: "Background opacity"
                    description: "0 hides it (see-through), 1 is solid"
                    keys: ["bar.opacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.opacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.bar.opacity = v
                    }
                }

                SettingRow {
                    visible: Config.bar.pills
                    label: "Pill color"
                    description: "The separate pills' color: Auto follows the bar"
                    keys: ["bar.pillColor"]
                    wide: true

                    Choice {
                        value: Config.bar.pillColor
                        options: [
                            {
                                value: "",
                                label: "Auto"
                            },
                            {
                                value: "surface",
                                label: "Surface"
                            },
                            {
                                value: "surfaceContainer",
                                label: "Container"
                            },
                            {
                                value: "surfaceContainerHighest",
                                label: "High"
                            },
                            {
                                value: "secondaryContainer",
                                label: "Tinted"
                            },
                            {
                                value: "primaryContainer",
                                label: "Accent"
                            }
                        ]
                        onPicked: v => Config.bar.pillColor = v
                    }
                }

                SettingRow {
                    visible: Config.bar.pills
                    label: "Pill opacity"
                    description: "0 hides the pills (see-through), 1 is solid"
                    keys: ["bar.pillOpacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.pillOpacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.bar.pillOpacity = v
                    }
                }

                SettingRow {
                    label: "Icon color"
                    description: "Tints every icon on the bar; warnings stay red and switched-on ones stay accent"
                    keys: ["bar.iconColor"]
                    wide: true

                    Choice {
                        value: Config.bar.iconColor
                        options: [
                            {
                                value: "",
                                label: "Auto"
                            },
                            {
                                value: "primary",
                                label: "Accent"
                            },
                            {
                                value: "secondary",
                                label: "Secondary"
                            },
                            {
                                value: "tertiary",
                                label: "Tertiary"
                            }
                        ]
                        onPicked: v => Config.bar.iconColor = v
                    }
                }

                SettingRow {
                    label: "Border width"
                    description: "An outline around the bar; 0 is none"
                    keys: ["bar.border.width"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.border.width
                        from: 0
                        to: 4
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.border.width = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Icon size"
                    description: "Icons in the bar's modules"
                    note: root.widgetOwn("iconSize")
                    keys: ["bar.iconSize"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.iconSize
                        from: 12
                        to: 28
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.iconSize = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Text size"
                    description: "Text in the bar's modules"
                    note: root.widgetOwn("textScale")
                    keys: ["bar.fontScale"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.fontScale
                        from: 0.7
                        to: 1.5
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.bar.fontScale = v
                    }
                }

                SettingRow {
                    visible: Config.bar.border.width > 0
                    label: "Border color"
                    description: "A color role (outline, primary...) or #rrggbb; empty: outline variant"
                    keys: ["bar.border.color"]
                    wide: true

                    TextSetting {
                        value: Config.bar.border.color
                        placeholder: "outlineVariant"
                        onCommitted: v => Config.bar.border.color = v.trim()
                    }
                }
            }

            Section {
                width: parent.width
                title: "Shadow"
                icon: "shadow"

                SettingRow {
                    label: "Bar shadow"
                    description: "A soft shadow under the bar"
                    keys: ["bar.shadow.enabled"]

                    MSwitch {
                        checked: Config.bar.shadow.enabled
                        onToggled: Config.bar.shadow.enabled = !Config.bar.shadow.enabled
                    }
                }

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Strength"
                    description: "How dark the shadow is"
                    keys: ["bar.shadow.opacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.shadow.opacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.bar.shadow.opacity = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Shadow shape"
                icon: "blur_medium"
                advanced: true

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Softness"
                    description: "How blurry its edge is"
                    keys: ["bar.shadow.blur"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.shadow.blur
                        from: 2
                        to: 40
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.shadow.blur = Math.round(v)
                    }
                }

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Distance"
                    description: "How far down it falls"
                    keys: ["bar.shadow.offsetY"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.shadow.offsetY
                        from: 0
                        to: 12
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.shadow.offsetY = Math.round(v)
                    }
                }

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Size"
                    description: "How far it reaches past the bar's edges"
                    keys: ["bar.shadow.spread"]

                    Stepper {
                        value: Config.bar.shadow.spread
                        from: -10
                        to: 20
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.shadow.spread = v
                    }
                }
            }
        }
    }

    Component {
        id: barSpacingPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Spacing"
                icon: "width"
                advanced: true

                SettingRow {
                    label: "Icon to text"
                    description: "Inside a module: its icon and its value"
                    note: root.widgetOwn("gap")
                    keys: ["bar.iconGap"]

                    Stepper {
                        value: Config.bar.iconGap
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.iconGap = v
                    }
                }

                SettingRow {
                    label: "Module padding"
                    description: "At each end of a module with text"
                    note: root.widgetOwn("padding")
                    keys: ["bar.modulePadding"]

                    Stepper {
                        value: Config.bar.modulePadding
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.modulePadding = v
                    }
                }

                SettingRow {
                    label: "Icon module padding"
                    description: "At each end of an icon-only module"
                    note: root.widgetOwn("padding")
                    keys: ["bar.iconPadding"]

                    Stepper {
                        value: Config.bar.iconPadding
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.iconPadding = v
                    }
                }

                SettingRow {
                    label: "Clock and status padding"
                    description: "Clock, weather, status icons, system usage"
                    note: root.widgetOwn("padding")
                    keys: ["bar.widePadding"]

                    Stepper {
                        value: Config.bar.widePadding
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.widePadding = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Inside modules"
                icon: "view_column"
                advanced: true

                SettingRow {
                    label: "Clock: time to date"
                    description: "Between the time and the date"
                    keys: ["bar.clockGap"]

                    Stepper {
                        value: Config.bar.clockGap
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.clockGap = v
                    }
                }

                SettingRow {
                    label: "Status icons: between icons"
                    description: "Between the network, Bluetooth, volume... icons"
                    keys: ["bar.status.gap"]

                    Stepper {
                        value: Config.bar.status.gap
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.status.gap = v
                    }
                }

                SettingRow {
                    label: "Tray: between icons"
                    description: "Between the tray's app icons"
                    keys: ["bar.trayGap"]

                    Stepper {
                        value: Config.bar.trayGap
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.trayGap = v
                    }
                }

                SettingRow {
                    label: "Tray: padding"
                    description: "At the tray's ends"
                    keys: ["bar.trayPadding"]

                    Stepper {
                        value: Config.bar.trayPadding
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.trayPadding = v
                    }
                }

                SettingRow {
                    label: "Window title: icon to title"
                    description: "Between the app icon and the window's title"
                    keys: ["bar.windowGap"]

                    Stepper {
                        value: Config.bar.windowGap
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.windowGap = v
                    }
                }

                SettingRow {
                    label: "Window title: padding"
                    description: "At the module's ends"
                    keys: ["bar.windowPadding"]

                    Stepper {
                        value: Config.bar.windowPadding
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.windowPadding = v
                    }
                }

                SettingRow {
                    label: "Now playing: cover to title"
                    description: "Between the album cover and the song"
                    keys: ["bar.mediaGap"]

                    Stepper {
                        value: Config.bar.mediaGap
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.mediaGap = v
                    }
                }

                SettingRow {
                    label: "System usage: CPU to memory"
                    description: "Between the CPU and memory readings"
                    keys: ["bar.system.gap"]

                    Stepper {
                        value: Config.bar.system.gap
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.system.gap = v
                    }
                }

                SettingRow {
                    label: "Network speed: down to up"
                    description: "Between the download and upload speeds"
                    keys: ["bar.netSpeed.gap"]

                    Stepper {
                        value: Config.bar.netSpeed.gap
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.netSpeed.gap = v
                    }
                }

                SettingRow {
                    label: "Caps / Num Lock: between keys"
                    description: "Between the Caps and Num indicators"
                    keys: ["bar.lockKeys.gap"]

                    Stepper {
                        value: Config.bar.lockKeys.gap
                        from: 0
                        to: 32
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.lockKeys.gap = v
                    }
                }

                SettingRow {
                    label: "Taskbar: between apps"
                    description: "Between running apps' icons"
                    keys: ["bar.taskbarGap"]

                    Stepper {
                        value: Config.bar.taskbarGap
                        from: 0
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.taskbarGap = v
                    }
                }

                SettingRow {
                    label: "Visualizer: between bars"
                    description: "Between the audio visualizer's bars"
                    keys: ["bar.visualizer.gap"]

                    Stepper {
                        value: Config.bar.visualizer.gap
                        from: 0
                        to: 12
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.visualizer.gap = v
                    }
                }

                SettingRow {
                    label: "Your picture: padding"
                    description: "Around your picture in the bar"
                    keys: ["bar.avatarPadding"]

                    Stepper {
                        value: Config.bar.avatarPadding
                        from: 0
                        to: 16
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.avatarPadding = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Workspaces"
                icon: "view_week"
                advanced: true

                SettingRow {
                    label: "Space per workspace"
                    description: "Auto: as wide as the bar's modules are tall"
                    keys: ["bar.workspaces.slotWidth"]

                    Stepper {
                        value: Config.bar.workspaces.slotWidth
                        from: 0
                        to: 80
                        step: 1
                        suffix: "px"
                        zeroText: "Auto"
                        onMoved: v => Config.bar.workspaces.slotWidth = v
                    }
                }

                SettingRow {
                    label: "Space around the active pill"
                    description: "Between the active pill and its slot's edges"
                    keys: ["bar.workspaces.inset"]

                    Stepper {
                        value: Config.bar.workspaces.inset
                        from: 0
                        to: 12
                        step: 0.5
                        suffix: "px"
                        onMoved: v => Config.bar.workspaces.inset = v
                    }
                }

                SettingRow {
                    label: "Dot size"
                    description: "Each dot's size (dots style)"
                    keys: ["bar.workspaces.dotSize"]

                    Stepper {
                        value: Config.bar.workspaces.dotSize
                        from: 2
                        to: 24
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.workspaces.dotSize = v
                    }
                }

                SettingRow {
                    label: "Pill width"
                    description: "Each pill's width (pills style)"
                    keys: ["bar.workspaces.pillWidth"]

                    Stepper {
                        value: Config.bar.workspaces.pillWidth
                        from: 4
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.workspaces.pillWidth = v
                    }
                }

                SettingRow {
                    label: "Pill height"
                    description: "Each pill's height (pills style)"
                    keys: ["bar.workspaces.pillHeight"]

                    Stepper {
                        value: Config.bar.workspaces.pillHeight
                        from: 2
                        to: 20
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.workspaces.pillHeight = v
                    }
                }

                SettingRow {
                    label: "Active pill height"
                    description: "The current workspace's pill (pills style)"
                    keys: ["bar.workspaces.activeHeight"]

                    Stepper {
                        value: Config.bar.workspaces.activeHeight
                        from: 2
                        to: 30
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.workspaces.activeHeight = v
                    }
                }

                SettingRow {
                    label: "Bounce distance"
                    description: "How far the active pill may swing past the workspace it lands on; 0 is none"
                    keys: ["bar.workspaces.overshoot"]

                    Stepper {
                        value: Config.bar.workspaces.overshoot
                        from: 0
                        to: 20
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.bar.workspaces.overshoot = v
                    }
                }
            }
        }
    }

    Component {
        id: modulesPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Modules"
                icon: "view_module"

                SettingRow {
                    label: "Launcher icon"
                    description: "What the launcher button shows: mochi, your distro's logo, an icon or a picture"
                    keys: ["bar.launcherIcon", "bar.launcherSymbol", "bar.launcherImage", "bar.launcherTint"]

                    Choice {
                        value: Config.bar.launcherIcon
                        options: [
                            {
                                value: "mochi",
                                label: "Mochi"
                            },
                            {
                                value: "distro",
                                label: "Distro logo"
                            },
                            {
                                value: "symbol",
                                label: "Icon"
                            },
                            {
                                value: "image",
                                label: "Image"
                            }
                        ]
                        onPicked: v => Config.bar.launcherIcon = v
                    }
                }

                SettingRow {
                    visible: Config.bar.launcherIcon === "symbol"
                    label: "Icon"
                    description: "Pick one, or type any Material Symbols name (fonts.google.com/icons)"
                    keys: ["bar.launcherSymbol"]
                    wide: true

                    Column {
                        width: parent.width
                        spacing: Style.gapSm

                        Flow {
                            width: parent.width
                            spacing: Style.gapXs

                            Repeater {
                                model: ["apps", "grid_view", "rocket_launch", "bubble_chart", "cookie", "pets", "eco", "spa", "star", "bolt", "favorite", "explore", "terminal", "blur_on"]

                                IconButton {
                                    required property string modelData

                                    icon: modelData
                                    toggled: Config.bar.launcherSymbol === modelData
                                    onClicked: Config.bar.launcherSymbol = modelData
                                }
                            }
                        }

                        TextSetting {
                            width: parent.width
                            value: Config.bar.launcherSymbol
                            onCommitted: v => Config.bar.launcherSymbol = v.trim()
                        }
                    }
                }

                SettingRow {
                    visible: Config.bar.launcherIcon === "image"
                    label: "Image file"
                    description: "A PNG or SVG (~ works). Until it's set, or if it can't be read, the mochi shows."
                    keys: ["bar.launcherImage"]
                    wide: true

                    TextSetting {
                        value: Config.bar.launcherImage
                        placeholder: "~/Pictures/logo.svg"
                        onCommitted: v => Config.bar.launcherImage = v.trim()
                    }
                }

                SettingRow {
                    visible: Config.bar.launcherIcon === "distro" || Config.bar.launcherIcon === "image"
                    label: "Theme color"
                    description: "Draw it in the theme color instead of its own colors"
                    keys: ["bar.launcherTint"]

                    MSwitch {
                        checked: Config.bar.launcherTint
                        onToggled: Config.bar.launcherTint = !Config.bar.launcherTint
                    }
                }

                SettingRow {
                    label: "Workspaces"
                    description: "How workspaces look: numbers, dots or pills"
                    note: root.widgetOwn("style")
                    keys: ["bar.workspaces.style"]

                    Choice {
                        value: Config.bar.workspaces.style
                        options: [
                            {
                                value: "numbers",
                                label: "Numbers"
                            },
                            {
                                value: "dots",
                                label: "Dots"
                            },
                            {
                                value: "pills",
                                label: "Pills"
                            }
                        ]
                        onPicked: v => Config.bar.workspaces.style = v
                    }
                }

                SettingRow {
                    label: "Workspaces shown at most"
                    description: "Past the last slot the strip slides along"
                    keys: ["bar.workspaces.max"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.workspaces.max
                        from: 3
                        to: 20
                        step: 1
                        decimals: 0
                        onMoved: v => Config.bar.workspaces.max = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Clock"
                    description: "24-hour time, seconds and the date"
                    keys: ["clock.use24h", "clock.showSeconds", "clock.showDate"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["use24h", "24-hour"], ["showSeconds", "Seconds"], ["showDate", "Date"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.clock[modelData[0]] ? "check" : ""
                                variant: Config.clock[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.clock[modelData[0]] = !Config.clock[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Status icons"
                    description: "Which icons the status module shows"
                    keys: ["bar.status.network", "bar.status.vpn", "bar.status.bluetooth", "bar.status.volume", "bar.status.microphone", "bar.status.dnd", "bar.status.badge"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["network", "Network"], ["vpn", "VPN"], ["bluetooth", "Bluetooth"], ["volume", "Volume"], ["microphone", "Mic muted"], ["dnd", "Do not disturb"], ["badge", "Unread count"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.status[modelData[0]] ? "check" : ""
                                variant: Config.bar.status[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.status[modelData[0]] = !Config.bar.status[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "System usage"
                    description: "What the CPU and memory module shows"
                    keys: ["bar.system.cpu", "bar.system.memory"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["cpu", "CPU"], ["memory", "Memory"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.system[modelData[0]] ? "check" : ""
                                variant: Config.bar.system[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.system[modelData[0]] = !Config.bar.system[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Window title width"
                    description: "The longest a window title gets before it's cut off"
                    keys: ["bar.windowTitleWidth"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.windowTitleWidth
                        from: 80
                        to: 600
                        step: 10
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.windowTitleWidth = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Media title width"
                    description: "The longest a song title gets before it's cut off"
                    keys: ["bar.mediaWidth"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.mediaWidth
                        from: 60
                        to: 400
                        step: 10
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.mediaWidth = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Running apps"
                    description: "Which windows the running apps module shows"
                    keys: ["bar.taskbar.scope"]

                    Choice {
                        value: Config.bar.taskbar.scope
                        options: [
                            {
                                value: "monitor",
                                label: "This monitor"
                            },
                            {
                                value: "workspace",
                                label: "Workspace"
                            },
                            {
                                value: "all",
                                label: "All"
                            }
                        ]
                        onPicked: v => Config.bar.taskbar.scope = v
                    }
                }

                SettingRow {
                    label: "Group windows by app"
                    description: "One icon per app instead of one per window"
                    keys: ["bar.taskbar.group"]

                    MSwitch {
                        checked: Config.bar.taskbar.group
                        onToggled: Config.bar.taskbar.group = !Config.bar.taskbar.group
                    }
                }

                SettingRow {
                    label: "Network speed"
                    description: "What the network speed module shows"
                    keys: ["bar.netSpeed.download", "bar.netSpeed.upload", "bar.netSpeed.bits"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["download", "Download"], ["upload", "Upload"], ["bits", "Bits (Mb/s)"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.netSpeed[modelData[0]] ? "check" : ""
                                variant: Config.bar.netSpeed[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.netSpeed[modelData[0]] = !Config.bar.netSpeed[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Caps / Num Lock"
                    description: "Which keys it shows, and whether they hide while off"
                    keys: ["bar.lockKeys.caps", "bar.lockKeys.num", "bar.lockKeys.hideWhenOff"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["caps", "Caps Lock"], ["num", "Num Lock"], ["hideWhenOff", "Only while on"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.lockKeys[modelData[0]] ? "check" : ""
                                variant: Config.bar.lockKeys[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.lockKeys[modelData[0]] = !Config.bar.lockKeys[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Audio visualizer bars"
                    description: "How many bars the visualizer draws (needs cava)"
                    keys: ["bar.visualizer.bars"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.visualizer.bars
                        from: 4
                        to: 32
                        step: 1
                        decimals: 0
                        onMoved: v => Config.bar.visualizer.bars = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Visualizer only while playing"
                    description: "Hidden while nothing plays"
                    keys: ["bar.visualizer.onlyWhilePlaying"]

                    MSwitch {
                        checked: Config.bar.visualizer.onlyWhilePlaying
                        onToggled: Config.bar.visualizer.onlyWhilePlaying = !Config.bar.visualizer.onlyWhilePlaying
                    }
                }

                SettingRow {
                    label: "Spacer width"
                    description: "How much room a spacer module takes"
                    keys: ["bar.spacerWidth"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.spacerWidth
                        from: 2
                        to: 80
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.spacerWidth = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Tooltip delay"
                    description: "How long the pointer rests on a module before its tooltip"
                    keys: ["bar.tooltipDelay"]

                    Stepper {
                        value: Config.bar.tooltipDelay
                        from: 0
                        to: 3000
                        step: 50
                        suffix: " ms"
                        onMoved: v => Config.bar.tooltipDelay = v
                    }
                }

                SettingRow {
                    label: "Workspace slots at least"
                    description: "Empty ones show up to this many"
                    keys: ["bar.workspaces.shown"]

                    Stepper {
                        value: Config.bar.workspaces.shown
                        from: 1
                        to: 20
                        step: 1
                        suffix: ""
                        onMoved: v => Config.bar.workspaces.shown = v
                    }
                }

                SettingRow {
                    label: "Clock date format"
                    description: "Qt date format, e.g. ddd d MMM or dd/MM"
                    keys: ["clock.dateFormat"]
                    wide: true

                    TextSetting {
                        value: Config.clock.dateFormat
                        placeholder: "ddd d MMM"
                        onCommitted: v => Config.clock.dateFormat = v.trim()
                    }
                }

                SettingRow {
                    label: "System monitor app"
                    description: "Opened from the system usage module"
                    keys: ["bar.systemMonitor"]
                    wide: true

                    TextSetting {
                        value: Config.bar.systemMonitor
                        placeholder: "missioncenter"
                        onCommitted: v => Config.bar.systemMonitor = v.trim()
                    }
                }

                SettingRow {
                    label: "Bluetooth: the device's battery"
                    description: "Next to its name in the Bluetooth module (headphones, controllers...)"
                    keys: ["bluetooth.barBattery"]

                    MSwitch {
                        checked: Config.bluetooth.barBattery
                        onToggled: Config.bluetooth.barBattery = !Config.bluetooth.barBattery
                    }
                }
            }
        }
    }

    Component {
        id: layoutPage

        Column {
            id: layoutCol

            // the monitor whose bar is being set ("" = every monitor's)
            property string monitor: ""
            readonly property var own: monitor !== "" ? (Config.bar.monitors?.[monitor] ?? {}) : ({})
            readonly property bool ownLayout: own.left !== undefined || own.center !== undefined || own.right !== undefined

            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Monitors"
                icon: "desktop_windows"

                SettingRow {
                    label: "Settings for"
                    description: layoutCol.monitor === "" ? "Every monitor's bar, except what one has set for itself" : `Only the bar on ${layoutCol.monitor}`

                    Choice {
                        value: layoutCol.monitor
                        options: [
                            {
                                value: "",
                                label: "All monitors"
                            },
                            ...Quickshell.screens.map(s => ({
                                        value: s.name,
                                        label: s.name
                                    }))
                        ]
                        onPicked: v => layoutCol.monitor = v
                    }
                }

                SettingRow {
                    visible: layoutCol.monitor !== ""
                    label: "Show the bar"
                    description: "This monitor gets a bar"

                    MSwitch {
                        checked: Config.barFor(layoutCol.monitor).enabled
                        onToggled: {
                            const shared = Config.bar.screens.length === 0 || Config.bar.screens.includes(layoutCol.monitor);
                            const want = !checked;
                            Config.setBarOverride(layoutCol.monitor, "enabled", want === shared ? undefined : want);
                        }
                    }
                }

                SettingRow {
                    visible: layoutCol.monitor !== ""
                    label: "Its own modules"
                    description: layoutCol.ownLayout ? "The modules below are only this monitor's" : "Off: it shows the same modules as the others"

                    MSwitch {
                        checked: layoutCol.ownLayout
                        onToggled: {
                            // start from the shared layout, or go back to it (read once: it
                            // changes as soon as the first section is set)
                            const turnOff = layoutCol.ownLayout;
                            for (const k of ["left", "center", "right"])
                                Config.setBarOverride(layoutCol.monitor, k, turnOff ? undefined : Config.bar[k].slice());
                        }
                    }
                }

                SettingRow {
                    visible: layoutCol.monitor !== ""
                    label: "Position"
                    description: "The screen edge this monitor's bar sits on"

                    Choice {
                        value: layoutCol.own.position ?? ""
                        options: [
                            {
                                value: "",
                                label: "Same"
                            },
                            {
                                value: "top",
                                label: "Top"
                            },
                            {
                                value: "bottom",
                                label: "Bottom"
                            },
                            {
                                value: "left",
                                label: "Left"
                            },
                            {
                                value: "right",
                                label: "Right"
                            }
                        ]
                        onPicked: v => Config.setBarOverride(layoutCol.monitor, "position", v === "" ? undefined : v)
                    }
                }

                SettingRow {
                    visible: layoutCol.monitor !== ""
                    label: "Style"
                    description: "This monitor's bar style"

                    Choice {
                        value: layoutCol.own.style ?? ""
                        options: [
                            {
                                value: "",
                                label: "Same"
                            },
                            {
                                value: "islands",
                                label: "Islands"
                            },
                            {
                                value: "floating",
                                label: "Floating"
                            },
                            {
                                value: "solid",
                                label: "Solid"
                            }
                        ]
                        onPicked: v => Config.setBarOverride(layoutCol.monitor, "style", v === "" ? undefined : v)
                    }
                }
            }

            LayoutEditor {
                width: parent.width
                monitor: layoutCol.ownLayout ? layoutCol.monitor : ""
            }
        }
    }

    Component {
        id: pluginsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Plugins"
                icon: "extension"

                PluginList {}
            }

            Section {
                width: parent.width
                title: "Get plugins"
                icon: "download"

                SettingRow {
                    label: "Plugin catalog"
                    description: "Plugins people share, ready to install, update or remove"
                    wide: true

                    PluginCatalog {}
                }
            }

            Section {
                width: parent.width
                title: "Catalog"
                icon: "list_alt"
                advanced: true

                SettingRow {
                    label: "Catalog address"
                    description: "Where the plugin list comes from (a JSON file at an http(s) address)"
                    keys: ["plugins.catalog"]
                    wide: true

                    TextSetting {
                        value: Config.plugins.catalog
                        onCommitted: v => {
                            Config.plugins.catalog = v.trim();
                            Plugins.fetchCatalog();
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Custom modules"
                icon: "terminal"

                CustomModules {}
            }
        }
    }

    Component {
        id: notificationsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Notifications"
                icon: "notifications"

                SettingRow {
                    label: "Do not disturb"
                    description: "Only critical notifications pop up"
                    note: Rules.dnd ? "An automation rule has it on right now" : ""
                    keys: ["notifications.dnd"]

                    MSwitch {
                        checked: Config.notifications.dnd
                        onToggled: Notifs.toggleDnd()
                    }
                }

                SettingRow {
                    label: "Popup time"
                    description: "How long a notification stays on screen"
                    keys: ["notifications.timeout"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.notifications.timeout / 1000
                        from: 2
                        to: 15
                        step: 1
                        decimals: 0
                        suffix: "s"
                        onMoved: v => Config.notifications.timeout = Math.round(v) * 1000
                    }
                }

                SettingRow {
                    label: "Popups at once"
                    description: "More wait their turn"
                    keys: ["notifications.maxPopups"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.notifications.maxPopups
                        from: 1
                        to: 8
                        step: 1
                        decimals: 0
                        onMoved: v => Config.notifications.maxPopups = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Keep the history"
                    description: "Notifications stay in the list after mochi restarts"
                    keys: ["notifications.persist"]

                    MSwitch {
                        checked: Config.notifications.persist
                        onToggled: Config.notifications.persist = !Config.notifications.persist
                    }
                }

                SettingRow {
                    label: "Bluetooth battery low at"
                    description: "A notification when a connected device's battery gets this low"
                    keys: ["bluetooth.lowBattery"]

                    Stepper {
                        value: Config.bluetooth.lowBattery
                        from: 0
                        to: 50
                        step: 5
                        suffix: "%"
                        zeroText: "Never"
                        onMoved: v => Config.bluetooth.lowBattery = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Popup width"
                    description: "How wide notification popups are"
                    keys: ["notifications.width"]

                    Stepper {
                        value: Config.notifications.width
                        from: 260
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.notifications.width = v
                    }
                }

                SettingRow {
                    label: "Between popups"
                    description: "Gap between stacked popups"
                    keys: ["notifications.gap"]

                    Stepper {
                        value: Config.notifications.gap
                        from: 0
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.notifications.gap = v
                    }
                }

                SettingRow {
                    label: "Notification center width"
                    description: "How wide the notification list opens"
                    keys: ["notifications.panelWidth"]

                    Stepper {
                        value: Config.notifications.panelWidth
                        from: 300
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.notifications.panelWidth = v
                    }
                }
            }
        }
    }

    Component {
        id: appsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Apps"
                icon: "app_badging"

                SettingRow {
                    label: "Per-app notifications"
                    description: "Quiet: kept in the bell, no popup (critical ones still pop up). Muted: dropped."
                    keys: ["notifications.rules"]
                    wide: true

                    Column {
                        width: parent.width
                        spacing: Style.gapXs

                        MText {
                            visible: Notifs.knownApps.length === 0
                            text: "Apps show up here once they send a notification."
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textSm
                        }

                        Repeater {
                            model: Notifs.knownApps

                            Item {
                                id: appRule

                                required property string modelData

                                width: parent.width
                                height: 44

                                AppIcon {
                                    id: appIcon

                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitSize: 24
                                    name: Apps.iconFor(appRule.modelData)
                                }

                                MText {
                                    anchors.left: appIcon.right
                                    anchors.leftMargin: Style.gapSm
                                    anchors.right: ruleChoice.left
                                    anchors.rightMargin: Style.gapSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: appRule.modelData
                                    elide: Text.ElideRight
                                }

                                Choice {
                                    id: ruleChoice

                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    value: Notifs.ruleFor(appRule.modelData)
                                    options: [
                                        {
                                            value: "normal",
                                            label: "Normal"
                                        },
                                        {
                                            value: "quiet",
                                            label: "Quiet"
                                        },
                                        {
                                            value: "mute",
                                            label: "Muted"
                                        }
                                    ]
                                    onPicked: v => Notifs.setRule(appRule.modelData, v)
                                }
                            }
                        }

                        TextSetting {
                            width: parent.width
                            value: ""
                            clearOnCommit: true
                            placeholder: "Add an app by name, as it shows on its notifications"
                            onCommitted: v => {
                                if (v.trim())
                                    Notifs.setRule(v.trim(), "quiet");
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: osdPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "What it shows"
                icon: "call_to_action"

                SettingRow {
                    label: "On-screen display"
                    description: "A bubble on screen when the volume, mic, brightness or one of the toggles below changes"
                    keys: ["osd.enabled"]

                    MSwitch {
                        checked: Config.osd.enabled
                        onToggled: Config.osd.enabled = !Config.osd.enabled
                    }
                }

                Repeater {
                    model: [
                        {
                            key: "lockKeys",
                            label: "Caps Lock and Num Lock"
                        },
                        {
                            key: "keyboardLayout",
                            label: "Keyboard layout"
                        },
                        {
                            key: "brightness",
                            label: "Brightness",
                            description: "From brightness keys (mochi ipc call brightness up / down) or scrolling the brightness chip"
                        }
                    ]

                    SettingRow {
                        id: osdRow

                        required property var modelData

                        visible: Config.osd.enabled
                        label: modelData.label
                        description: modelData.description ?? ""
                        keys: [`osd.${modelData.key}`]

                        MSwitch {
                            checked: Config.osd[osdRow.modelData.key]
                            onToggled: Config.osd[osdRow.modelData.key] = !Config.osd[osdRow.modelData.key]
                        }
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Wi-Fi"
                    description: "Turned on or off"
                    keys: ["osd.wifi"]

                    MSwitch {
                        checked: Config.osd.wifi
                        onToggled: Config.osd.wifi = !Config.osd.wifi
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Bluetooth"
                    description: "Turned on or off"
                    keys: ["osd.bluetooth"]

                    MSwitch {
                        checked: Config.osd.bluetooth
                        onToggled: Config.osd.bluetooth = !Config.osd.bluetooth
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Keep awake"
                    description: "Turned on or off"
                    keys: ["osd.keepAwake"]

                    MSwitch {
                        checked: Config.osd.keepAwake
                        onToggled: Config.osd.keepAwake = !Config.osd.keepAwake
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Night light"
                    description: "Turned on or off"
                    keys: ["osd.nightLight"]

                    MSwitch {
                        checked: Config.osd.nightLight
                        onToggled: Config.osd.nightLight = !Config.osd.nightLight
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Power mode"
                    description: "Performance, balanced or power saver"
                    keys: ["osd.powerProfile"]

                    MSwitch {
                        checked: Config.osd.powerProfile
                        onToggled: Config.osd.powerProfile = !Config.osd.powerProfile
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Do not disturb"
                    description: "Turned on or off"
                    keys: ["osd.dnd"]

                    MSwitch {
                        checked: Config.osd.dnd
                        onToggled: Config.osd.dnd = !Config.osd.dnd
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Where"
                    description: "Top or bottom of the screen"
                    keys: ["osd.position"]

                    Choice {
                        value: Config.osd.position
                        options: [
                            {
                                value: "bottom",
                                label: "Bottom"
                            },
                            {
                                value: "top",
                                label: "Top"
                            }
                        ]
                        onPicked: v => Config.osd.position = v
                    }
                }

                SettingRow {
                    visible: Config.osd.enabled
                    label: "Stays on screen for"
                    description: "How long it stays"
                    keys: ["osd.timeout"]

                    Stepper {
                        value: Config.osd.timeout
                        from: 300
                        to: 10000
                        step: 100
                        suffix: " ms"
                        onMoved: v => Config.osd.timeout = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Width"
                    description: "How wide the bubble is"
                    keys: ["osd.width"]

                    Stepper {
                        value: Config.osd.width
                        from: 160
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.osd.width = v
                    }
                }

                SettingRow {
                    label: "Height"
                    description: "How tall the bubble is"
                    keys: ["osd.height"]

                    Stepper {
                        value: Config.osd.height
                        from: 36
                        to: 120
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.osd.height = v
                    }
                }

                SettingRow {
                    label: "From the screen edge"
                    description: "Distance from the top or bottom edge, or from a bar or dock there"
                    keys: ["osd.bottom"]

                    Stepper {
                        value: Config.osd.bottom
                        from: 0
                        to: 600
                        step: 2
                        suffix: "px"
                        onMoved: v => Config.osd.bottom = v
                    }
                }
            }
        }
    }

    Component {
        id: dockPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Dock"
                icon: "dock_to_bottom"

                SettingRow {
                    label: "Dock"
                    description: "Pinned and running apps at the bottom. Right click an icon to pin it."
                    keys: ["dock.enabled"]

                    MSwitch {
                        checked: Config.dock.enabled
                        onToggled: Config.dock.enabled = !Config.dock.enabled
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Hide automatically"
                    description: "Slides away while windows are open; point at the bottom edge to bring it back"
                    keys: ["dock.autoHide"]

                    MSwitch {
                        checked: Config.dock.autoHide
                        onToggled: Config.dock.autoHide = !Config.dock.autoHide
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Magnify under the pointer"
                    description: "Icons swell in a wave as the pointer passes"
                    keys: ["dock.magnify"]

                    MSwitch {
                        checked: Config.dock.magnify
                        onToggled: Config.dock.magnify = !Config.dock.magnify
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Show running apps"
                    description: "Apps that aren't pinned show while they run"
                    keys: ["dock.showRunning"]

                    MSwitch {
                        checked: Config.dock.showRunning
                        onToggled: Config.dock.showRunning = !Config.dock.showRunning
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Icon size"
                    description: "How big the dock's icons are"
                    keys: ["dock.iconSize"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.dock.iconSize
                        from: 28
                        to: 80
                        step: 2
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.dock.iconSize = Math.round(v)
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Pinned apps"
                    description: Config.dock.pinned.length ? "Pin more from an app's right-click menu in the dock" : "None yet: right-click an app in the dock to pin it"
                    keys: ["dock.pinned"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: Config.dock.pinned

                            MButton {
                                required property string modelData
                                required property int index

                                text: Apps.entryFor(modelData)?.name ?? modelData
                                icon: "close"
                                variant: "tonal"
                                buttonHeight: 30
                                onClicked: Config.dock.pinned = Config.dock.pinned.filter((p, i) => i !== index)
                            }
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Padding"
                    description: "Around the icons"
                    keys: ["dock.padding"]

                    Stepper {
                        value: Config.dock.padding
                        from: 0
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.dock.padding = v
                    }
                }

                SettingRow {
                    label: "Between icons"
                    description: "Gap between icons"
                    keys: ["dock.gap"]

                    Stepper {
                        value: Config.dock.gap
                        from: 0
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.dock.gap = v
                    }
                }

                SettingRow {
                    label: "Distance from the screen edge"
                    description: "Gap between the dock and the bottom edge"
                    keys: ["dock.margin"]

                    Stepper {
                        value: Config.dock.margin
                        from: 0
                        to: 60
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.dock.margin = v
                    }
                }

                SettingRow {
                    label: "Open-window dot width"
                    description: "The dot under an app with open windows"
                    keys: ["dock.dotWidth"]

                    Stepper {
                        value: Config.dock.dotWidth
                        from: 2
                        to: 30
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.dock.dotWidth = v
                    }
                }

                SettingRow {
                    label: "Focused-window dot width"
                    description: "The dot under the focused app"
                    keys: ["dock.focusedDotWidth"]

                    Stepper {
                        value: Config.dock.focusedDotWidth
                        from: 2
                        to: 40
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.dock.focusedDotWidth = v
                    }
                }
            }
        }
    }

    Component {
        id: launcherPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Launcher"
                icon: "rocket_launch"

                SettingRow {
                    label: "Results shown"
                    description: "How many results the list shows"
                    keys: ["launcher.maxResults"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.launcher.maxResults
                        from: 3
                        to: 12
                        step: 1
                        decimals: 0
                        onMoved: v => Config.launcher.maxResults = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Also search"
                    description: "Besides apps: open windows, shell actions, a calculator, the web, your files (type / first)"
                    keys: ["launcher.windows", "launcher.actions", "launcher.calculator", "launcher.webSearch", "launcher.files"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["windows", "Open windows"], ["actions", "Shell actions"], ["calculator", "Calculator"], ["webSearch", "Web search"], ["files", "Files"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.launcher[modelData[0]] ? "check" : ""
                                variant: Config.launcher[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.launcher[modelData[0]] = !Config.launcher[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Terminal"
                    description: "Runs > commands and terminal apps"
                    keys: ["launcher.terminal"]
                    wide: true

                    TextSetting {
                        value: Config.launcher.terminal
                        onCommitted: v => Config.launcher.terminal = v
                    }
                }

                SettingRow {
                    label: "Web search URL"
                    description: "%s becomes your search"
                    keys: ["launcher.searchUrl"]
                    wide: true

                    TextSetting {
                        value: Config.launcher.searchUrl
                        onCommitted: v => Config.launcher.searchUrl = v
                    }
                }

                SettingRow {
                    label: "File search folders"
                    description: "Where / looks, separated by commas. Hidden folders are skipped"
                    keys: ["launcher.fileFolders"]
                    visible: Config.launcher.files
                    wide: true

                    TextSetting {
                        value: Config.launcher.fileFolders.join(", ")
                        placeholder: "~"
                        onCommitted: v => Config.launcher.fileFolders = v.split(",").map(t => t.trim()).filter(t => t)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Clipboard"
                icon: "content_paste"

                SettingRow {
                    label: "Paste what you choose"
                    description: "Like Windows: choosing an entry in the clipboard list also pastes it into the app you were in (Ctrl+Shift+V in terminals)"
                    keys: ["clipboard.autoPaste"]

                    MSwitch {
                        checked: Config.clipboard.autoPaste
                        onToggled: Config.clipboard.autoPaste = !Config.clipboard.autoPaste
                    }
                }

                SettingRow {
                    visible: Config.clipboard.autoPaste
                    label: "Wait before pasting"
                    description: "After the list closes, so the app has its focus back"
                    keys: ["clipboard.pasteDelay"]

                    Stepper {
                        value: Config.clipboard.pasteDelay
                        from: 0
                        to: 1000
                        step: 10
                        suffix: " ms"
                        onMoved: v => Config.clipboard.pasteDelay = v
                    }
                }

                SettingRow {
                    visible: Config.clipboard.autoPaste
                    label: "Terminals"
                    description: "Apps that paste with Ctrl+Shift+V (app ids or window classes, comma separated)"
                    keys: ["clipboard.terminals"]
                    wide: true

                    TextSetting {
                        value: Config.clipboard.terminals.join(", ")
                        onCommitted: v => Config.clipboard.terminals = v.split(",").map(t => t.trim()).filter(t => t)
                    }
                }

                SettingRow {
                    label: "Entries listed"
                    description: "The newest ones in the history; pinned ones (Ctrl+P) always show"
                    keys: ["clipboard.maxItems"]

                    Stepper {
                        value: Config.clipboard.maxItems
                        from: 20
                        to: 1000
                        step: 20
                        suffix: ""
                        onMoved: v => Config.clipboard.maxItems = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Width"
                    description: "How wide the launcher opens"
                    keys: ["launcher.width"]

                    Stepper {
                        value: Config.launcher.width
                        from: 360
                        to: 1200
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.launcher.width = v
                    }
                }

                SettingRow {
                    label: "Row height"
                    description: "Each result row's height"
                    keys: ["launcher.rowHeight"]

                    Stepper {
                        value: Config.launcher.rowHeight
                        from: 32
                        to: 100
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.launcher.rowHeight = v
                    }
                }
            }
        }
    }

    Component {
        id: switcherPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Window switcher"
                icon: "select_window"

                MText {
                    width: parent.width
                    text: "Open it with Alt + Tab: bind that (and Alt + Shift + Tab) in Hyprland to mochi ipc call switcher next (and prev)."
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                    wrapMode: Text.Wrap
                    bottomPadding: Style.gapSm
                }

                SettingRow {
                    label: "Look"
                    description: "Live window previews or app icons"
                    keys: ["switcher.style"]

                    Choice {
                        value: Config.switcher.style
                        options: [
                            {
                                value: "cards",
                                label: "Previews"
                            },
                            {
                                value: "icons",
                                label: "Icons"
                            }
                        ]
                        onPicked: v => Config.switcher.style = v
                    }
                }

                SettingRow {
                    label: "Order"
                    description: "Most recently used first, or by workspace"
                    keys: ["switcher.order"]

                    Choice {
                        value: Config.switcher.order
                        options: [
                            {
                                value: "recent",
                                label: "Last used"
                            },
                            {
                                value: "workspace",
                                label: "By workspace"
                            }
                        ]
                        onPicked: v => Config.switcher.order = v
                    }
                }

                SettingRow {
                    label: "Windows"
                    description: "Every window, this monitor's, or this workspace's"
                    keys: ["switcher.scope"]

                    Choice {
                        value: Config.switcher.scope
                        options: [
                            {
                                value: "all",
                                label: "Everywhere"
                            },
                            {
                                value: "monitor",
                                label: "This monitor"
                            },
                            {
                                value: "workspace",
                                label: "This workspace"
                            }
                        ]
                        onPicked: v => Config.switcher.scope = v
                    }
                }

                SettingRow {
                    visible: Config.switcher.style === "cards"
                    label: "Preview size"
                    description: "How wide each window preview is"
                    keys: ["switcher.cardWidth"]

                    Stepper {
                        value: Config.switcher.cardWidth
                        from: 160
                        to: 600
                        step: 20
                        onMoved: v => Config.switcher.cardWidth = v
                    }
                }

                SettingRow {
                    label: "Window titles"
                    description: "The title under each preview"
                    keys: ["switcher.showTitles"]

                    MSwitch {
                        checked: Config.switcher.showTitles
                        onToggled: Config.switcher.showTitles = !Config.switcher.showTitles
                    }
                }

                SettingRow {
                    label: "Switch when Alt is let go"
                    description: "Off: choose with Enter or a click"
                    keys: ["switcher.releaseToSwitch"]

                    MSwitch {
                        checked: Config.switcher.releaseToSwitch
                        onToggled: Config.switcher.releaseToSwitch = !Config.switcher.releaseToSwitch
                    }
                }
            }
        }
    }

    Component {
        id: musicPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Player"
                icon: "music_note"

                SettingRow {
                    label: "Colors from the cover"
                    description: "The player's buttons and seek bar take the song's cover colors"
                    keys: ["media.coverColors"]

                    MSwitch {
                        checked: Config.media.coverColors
                        onToggled: Config.media.coverColors = !Config.media.coverColors
                    }
                }

                SettingRow {
                    label: "Cover behind the player"
                    description: "The song's cover, blurred, fills the media panel's background"
                    keys: ["media.coverBackdrop"]

                    MSwitch {
                        checked: Config.media.coverBackdrop
                        onToggled: Config.media.coverBackdrop = !Config.media.coverBackdrop
                    }
                }
            }

            Section {
                width: parent.width
                title: "Lyrics"
                icon: "lyrics"

                SettingRow {
                    label: "Lyrics"
                    description: "Looks up the song playing on lrclib.net, timed to the music when it can"
                    keys: ["lyrics.enabled"]

                    MSwitch {
                        checked: Config.lyrics.enabled
                        onToggled: Config.lyrics.enabled = !Config.lyrics.enabled
                    }
                }

                SettingRow {
                    label: "In the media panel"
                    description: "Under the player; the lyrics button there shows and hides them too"
                    keys: ["lyrics.panel"]
                    visible: Config.lyrics.enabled

                    MSwitch {
                        checked: Config.lyrics.panel
                        onToggled: Config.lyrics.panel = !Config.lyrics.panel
                    }
                }

                SettingRow {
                    label: "Timing"
                    description: "Shows each line sooner (+) or later (-) if they're off for your player"
                    keys: ["lyrics.offset"]
                    visible: Config.lyrics.enabled

                    Stepper {
                        value: Config.lyrics.offset
                        from: -3000
                        to: 3000
                        step: 100
                        suffix: " ms"
                        onMoved: v => Config.lyrics.offset = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "What's this song"
                icon: "graphic_eq"

                SettingRow {
                    label: "Listen to"
                    description: "What the computer plays, or the microphone for music around you (Shazam names it)"
                    keys: ["recognize.source"]

                    Choice {
                        value: Config.recognize.source
                        options: [
                            {
                                value: "system",
                                label: "This computer"
                            },
                            {
                                value: "mic",
                                label: "Microphone"
                            }
                        ]
                        onPicked: v => Config.recognize.source = v
                    }
                }

                SettingRow {
                    label: "Listen for"
                    description: "Longer is surer, shorter answers sooner"
                    keys: ["recognize.seconds"]

                    Stepper {
                        value: Config.recognize.seconds
                        from: 3
                        to: 30
                        step: 1
                        suffix: " s"
                        onMoved: v => Config.recognize.seconds = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Lyrics height"
                    description: "How tall the lyrics under the media panel's player are"
                    keys: ["panels.lyricsHeight"]

                    Stepper {
                        value: Config.panels.lyricsHeight
                        from: 120
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.lyricsHeight = v
                    }
                }

                SettingRow {
                    label: "Lyrics on the bar"
                    description: "The widest the lyrics bar module gets; longer lines slide along"
                    keys: ["lyrics.barWidth"]

                    Stepper {
                        value: Config.lyrics.barWidth
                        from: 120
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.lyrics.barWidth = v
                    }
                }
            }
        }
    }

    Component {
        id: aiPage

        Column {
            spacing: Style.gapLg

            Component.onCompleted: Ai.checkKey(Ai.provider.id)

            Section {
                width: parent.width
                title: "AI chat"
                icon: "auto_awesome"

                SettingRow {
                    label: "Provider"
                    description: "Who answers: a service with your own API key, or Ollama on this computer"
                    // (the model and address go with it: another provider's model isn't found)
                    keys: ["ai.provider", "ai.model", "ai.baseUrl"]
                    wide: true

                    Choice {
                        options: Ai.providers.map(p => ({
                                    value: p.id,
                                    label: p.label
                                }))
                        value: Ai.provider.id
                        onPicked: v => {
                            Config.ai.provider = v;
                            Config.ai.model = "";
                            Config.ai.baseUrl = "";
                            Ai.keyNote = "";
                            Ai.checkKey(v);
                        }
                    }
                }

                SettingRow {
                    label: "API key"
                    description: "Kept in your keyring (or a private file), never in your settings file"
                    visible: Ai.provider.id !== "ollama"
                    wide: true

                    Column {
                        width: parent.width
                        spacing: Style.gapSm

                        MText {
                            width: parent.width
                            readonly property var have: Ai.keys[Ai.provider.id]
                            text: Ai.keyNote || (have === undefined ? "Checking..." : have.saved ? "A key is saved" : have.env ? `Using ${Ai.provider.env} from your environment` : Ai.provider.keyAt ? `No key yet: get one at ${Ai.provider.keyAt}` : "No key (fine if the service needs none)")
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }

                        Row {
                            width: parent.width
                            spacing: Style.gapSm

                            TextSetting {
                                id: keyField

                                width: parent.width - (forget.visible ? forget.width + Style.gapSm : 0)
                                password: true
                                placeholder: (Ai.keys[Ai.provider.id]?.saved ?? false) ? "Paste a new key to replace it" : "Paste your key, then Enter"
                                clearOnCommit: true
                                onCommitted: v => Ai.saveKey(Ai.provider.id, v)
                            }
                            MButton {
                                id: forget

                                visible: Ai.keys[Ai.provider.id]?.saved ?? false
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Remove"
                                icon: "delete"
                                variant: "outlined"
                                buttonHeight: 32
                                onClicked: {
                                    Ai.keyNote = "";
                                    Ai.forgetKey(Ai.provider.id);
                                }
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Address"
                    description: "Where the service answers (an OpenAI-compatible API, ending in /v1 for most)"
                    keys: ["ai.baseUrl"]
                    visible: Ai.provider.id === "ollama" || Ai.provider.id === "custom" || Config.ai.baseUrl !== ""
                    wide: true

                    TextSetting {
                        value: Config.ai.baseUrl
                        placeholder: Ai.provider.base || "https://..."
                        onCommitted: v => Config.ai.baseUrl = v.trim()
                    }
                }

                SettingRow {
                    label: "Model"
                    description: "Which of the provider's models answers; type its name or pick it from the list"
                    keys: ["ai.model"]
                    wide: true

                    ModelPicker {}
                }

                SettingRow {
                    label: "Instructions"
                    description: "What the model is told before every chat (tone, language, length)"
                    keys: ["ai.system"]
                    wide: true

                    TextSetting {
                        value: Config.ai.system
                        placeholder: "Nothing"
                        onCommitted: v => Config.ai.system = v
                    }
                }

                SettingRow {
                    label: "Keep the chat"
                    description: "Saves the conversation on this computer until you start a new one"
                    keys: ["ai.keepChat"]

                    MSwitch {
                        checked: Config.ai.keepChat
                        onToggled: Config.ai.keepChat = !Config.ai.keepChat
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Longest answer"
                    description: "Claude: the most tokens one answer can take, its thinking included"
                    keys: ["ai.maxTokens"]

                    Stepper {
                        value: Config.ai.maxTokens
                        from: 1024
                        to: 128000
                        step: 1024
                        suffix: " tokens"
                        onMoved: v => Config.ai.maxTokens = v
                    }
                }

                SettingRow {
                    label: "Chat width"
                    description: "How wide the AI chat sidebar is"
                    keys: ["panels.aiWidth"]

                    Stepper {
                        value: Config.panels.aiWidth
                        from: 320
                        to: 1200
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.aiWidth = v
                    }
                }

                SettingRow {
                    label: "Chat height"
                    description: "0 makes it as tall as the screen"
                    keys: ["panels.aiHeight"]

                    Stepper {
                        value: Config.panels.aiHeight
                        from: 0
                        to: 2000
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.panels.aiHeight = v
                    }
                }
            }
        }
    }

    Component {
        id: oskPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "On-screen keyboard"
                icon: "keyboard_onscreen"

                SettingRow {
                    label: "Show it"
                    description: "Or from the launcher, a bar button (Bar > Modules) or a key: mochi ipc call osk toggle"

                    MButton {
                        text: Osk.open ? "Hide" : "Show"
                        icon: Osk.open ? "keyboard_hide" : "keyboard"
                        variant: "tonal"
                        buttonHeight: 32
                        onClicked: Osk.toggle("")
                    }
                }

                SettingRow {
                    label: "Push windows up"
                    description: "Windows make room for it; off, it floats over them"
                    keys: ["osk.reserve"]

                    MSwitch {
                        checked: Config.osk.reserve
                        onToggled: Config.osk.reserve = !Config.osk.reserve
                    }
                }

                SettingRow {
                    label: "Size"
                    description: "How big the keyboard and its keys are"
                    keys: ["osk.height", "osk.width"]

                    Choice {
                        options: ["Small", "Medium", "Large"].map(n => ({
                                    value: n,
                                    label: n
                                }))
                        value: root.oskSize
                        onPicked: v => {
                            Config.osk.height = root.oskSizes[v][0];
                            Config.osk.width = root.oskSizes[v][1];
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Keyboard height"
                    description: "From its top to the bottom of the screen, less a small gap"
                    keys: ["osk.height"]

                    Stepper {
                        value: Config.osk.height
                        from: 160
                        to: 600
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.osk.height = v
                    }
                }

                SettingRow {
                    label: "Keyboard width"
                    description: "At most; on a narrower screen it fills the width"
                    keys: ["osk.width"]

                    Stepper {
                        value: Config.osk.width
                        from: 600
                        to: 3000
                        step: 50
                        suffix: "px"
                        onMoved: v => Config.osk.width = v
                    }
                }
            }
        }
    }

    Component {
        id: lockScreenPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Lock screen"
                icon: "lock"

                SettingRow {
                    label: "Lock with"
                    description: "mochi's own lock screen, or a command such as hyprlock"
                    keys: ["session.lock"]

                    Choice {
                        value: Config.session.lock.trim() === "mochi" ? "mochi" : "command"
                        options: [
                            {
                                value: "mochi",
                                label: "mochi"
                            },
                            {
                                value: "command",
                                label: "Command"
                            }
                        ]
                        // "Command" keeps your own command; the default one only replaces "mochi"
                        onPicked: v => {
                            if (v === "mochi")
                                Config.session.lock = "mochi";
                            else if (Config.session.lock.trim() === "mochi")
                                Config.session.lock = "hyprlock || loginctl lock-session";
                        }
                    }
                }

                SettingRow {
                    visible: Config.session.lock.trim() !== "mochi"
                    label: "Lock command"
                    description: "Run to lock the screen, e.g. hyprlock"
                    keys: ["session.lock"]
                    wide: true

                    TextSetting {
                        value: Config.session.lock
                        onCommitted: v => Config.session.lock = v
                    }
                }

                SettingRow {
                    label: "Try the lock screen"
                    description: "Opens a preview that doesn't lock anything. Escape closes it."

                    MButton {
                        text: "Preview"
                        icon: "visibility"
                        variant: "tonal"
                        onClicked: {
                            Ui.close();
                            Lock.startPreview();
                        }
                    }
                }

                SettingRow {
                    visible: Config.session.lock.trim() === "mochi"
                    label: "Password check (PAM service)"
                    description: "The built-in lock screen asks this PAM service"
                    keys: ["session.lockPam"]
                    wide: true

                    TextSetting {
                        value: Config.session.lockPam
                        placeholder: "login"
                        onCommitted: v => Config.session.lockPam = v.trim()
                    }
                }
            }

            Section {
                width: parent.width
                title: "Login screen"
                icon: "login"

                SettingRow {
                    label: "Share your look with the login screen"
                    description: "mochi's login screen shows your colors, wallpaper and picture when you're picked"
                    note: GreeterSync.available ? "" : "mochi's login screen isn't set up on this computer (programs.mochi-shell.greeter in NixOS)"
                    keys: ["session.greeterSync"]

                    MSwitch {
                        checked: Config.session.greeterSync
                        onToggled: Config.session.greeterSync = !Config.session.greeterSync
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Password field width"
                    description: "Built-in lock screen"
                    keys: ["session.lockFieldWidth"]

                    Stepper {
                        value: Config.session.lockFieldWidth
                        from: 200
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.session.lockFieldWidth = v
                    }
                }

                SettingRow {
                    label: "Password field height"
                    description: "Built-in lock screen"
                    keys: ["session.lockFieldHeight"]

                    Stepper {
                        value: Config.session.lockFieldHeight
                        from: 32
                        to: 120
                        step: 1
                        suffix: "px"
                        onMoved: v => Config.session.lockFieldHeight = v
                    }
                }

                SettingRow {
                    label: "Now playing card width"
                    description: "Built-in lock screen"
                    keys: ["session.lockMediaWidth"]

                    Stepper {
                        value: Config.session.lockMediaWidth
                        from: 240
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.session.lockMediaWidth = v
                    }
                }
            }
        }
    }

    Component {
        id: idlePage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "When idle"
                icon: "bedtime"

                SettingRow {
                    label: "Lock, screen off and sleep"
                    description: "After a while without input. Leave off if hypridle or similar already does it. Videos and keep awake hold it off."
                    note: Rules.keepAwake ? "An automation rule keeps the computer awake right now" : ""
                    keys: ["idle.enabled"]

                    MSwitch {
                        checked: Config.idle.enabled
                        onToggled: Config.idle.enabled = !Config.idle.enabled
                    }
                }

                Repeater {
                    model: [
                        {
                            key: "lockAfter",
                            label: "Lock after"
                        },
                        {
                            key: "screenOffAfter",
                            label: "Screens off after"
                        },
                        {
                            key: "suspendAfter",
                            label: "Sleep after"
                        }
                    ]

                    SettingRow {
                        id: idleRow

                        required property var modelData

                        visible: Config.idle.enabled
                        label: modelData.label
                        keys: [`idle.${modelData.key}`]
                        wide: true

                        ValueSlider {
                            width: parent.width
                            value: Config.idle[idleRow.modelData.key] ?? 0
                            from: 0
                            to: 120
                            step: 1
                            decimals: 0
                            suffix: " min"
                            zeroText: "Never"
                            onMoved: v => Config.idle[idleRow.modelData.key] = v
                        }
                    }
                }
            }
        }
    }

    Component {
        id: polkitPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Password prompts"
                icon: "admin_panel_settings"

                SettingRow {
                    label: "Ask for admin passwords"
                    description: Polkit.registered ? "mochi asks when an app needs admin rights" : Config.polkit.enabled ? "Another agent (like polkit-gnome) is answering; mochi takes over once it stops" : "Off: another agent has to answer"
                    keys: ["polkit.enabled"]

                    MSwitch {
                        checked: Config.polkit.enabled
                        onToggled: Config.polkit.enabled = !Config.polkit.enabled
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Prompt width"
                    description: "How wide the password prompt opens"
                    keys: ["polkit.width"]

                    Stepper {
                        value: Config.polkit.width
                        from: 320
                        to: 900
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.polkit.width = v
                    }
                }
            }
        }
    }

    Component {
        id: powerPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Power menu"
                icon: "power_settings_new"

                SettingRow {
                    label: "Lock button"
                    description: "Shown in the power menu"
                    keys: ["session.buttons"]

                    MSwitch {
                        checked: Config.session.buttons.includes("lock")
                        onToggled: root.toggleSessionButton("lock")
                    }
                }

                SettingRow {
                    label: "Sleep button"
                    description: "Shown in the power menu"
                    keys: ["session.buttons"]

                    MSwitch {
                        checked: Config.session.buttons.includes("sleep")
                        onToggled: root.toggleSessionButton("sleep")
                    }
                }

                SettingRow {
                    label: "Log out button"
                    description: "Shown in the power menu"
                    keys: ["session.buttons"]

                    MSwitch {
                        checked: Config.session.buttons.includes("logout")
                        onToggled: root.toggleSessionButton("logout")
                    }
                }

                SettingRow {
                    label: "Restart button"
                    description: "Shown in the power menu"
                    keys: ["session.buttons"]

                    MSwitch {
                        checked: Config.session.buttons.includes("restart")
                        onToggled: root.toggleSessionButton("restart")
                    }
                }

                SettingRow {
                    label: "Shut down button"
                    description: "Shown in the power menu"
                    keys: ["session.buttons"]

                    MSwitch {
                        checked: Config.session.buttons.includes("shutdown")
                        onToggled: root.toggleSessionButton("shutdown")
                    }
                }

                SettingRow {
                    label: "Restart to firmware button"
                    description: "Restarts into the UEFI / BIOS setup"
                    keys: ["session.buttons"]

                    MSwitch {
                        checked: Config.session.buttons.includes("firmware")
                        onToggled: root.toggleSessionButton("firmware")
                    }
                }

                SettingRow {
                    label: "Countdown before logging out, restarting or shutting down"
                    description: "Choose it again to go right away; Escape cancels"
                    keys: ["session.countdown"]

                    Stepper {
                        value: Config.session.countdown
                        from: 0
                        to: 30
                        step: 1
                        suffix: " s"
                        zeroText: "Off"
                        onMoved: v => Config.session.countdown = v
                    }
                }

                SettingRow {
                    label: "Number keys on the buttons"
                    description: "Press 1, 2, 3... to choose"
                    keys: ["session.showShortcuts"]

                    MSwitch {
                        checked: Config.session.showShortcuts
                        onToggled: Config.session.showShortcuts = !Config.session.showShortcuts
                    }
                }

                SettingRow {
                    label: "Restart to firmware"
                    description: "The command behind the firmware button"
                    keys: ["session.firmware"]
                    wide: true

                    TextSetting {
                        value: Config.session.firmware
                        placeholder: "systemctl reboot --firmware-setup"
                        onCommitted: v => Config.session.firmware = v.trim()
                    }
                }

                SettingRow {
                    label: "Suspend"
                    description: "The command behind the sleep button"
                    keys: ["session.suspend"]
                    wide: true

                    TextSetting {
                        value: Config.session.suspend
                        placeholder: "systemctl suspend"
                        onCommitted: v => Config.session.suspend = v.trim()
                    }
                }

                SettingRow {
                    label: "Log out"
                    description: "Empty: quit Hyprland"
                    keys: ["session.logout"]
                    wide: true

                    TextSetting {
                        value: Config.session.logout
                        placeholder: "Quit Hyprland"
                        onCommitted: v => Config.session.logout = v.trim()
                    }
                }

                SettingRow {
                    label: "Restart"
                    description: "The command behind the restart button"
                    keys: ["session.reboot"]
                    wide: true

                    TextSetting {
                        value: Config.session.reboot
                        placeholder: "systemctl reboot"
                        onCommitted: v => Config.session.reboot = v.trim()
                    }
                }

                SettingRow {
                    label: "Shut down"
                    description: "The command behind the shut down button"
                    keys: ["session.poweroff"]
                    wide: true

                    TextSetting {
                        value: Config.session.poweroff
                        placeholder: "systemctl poweroff"
                        onCommitted: v => Config.session.poweroff = v.trim()
                    }
                }
            }
        }
    }

    Component {
        id: alarmsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Alarms and timers"
                icon: "alarm"

                SettingRow {
                    label: "Sound"
                    description: "A sound file for alarms and timers; empty uses mochi's soft beeping"
                    keys: ["clock.alarmSound"]
                    wide: true

                    TextSetting {
                        value: Config.clock.alarmSound
                        placeholder: "Soft beeping"
                        onCommitted: v => Config.clock.alarmSound = v
                    }
                }

                SettingRow {
                    label: "Volume"
                    description: "Starts at a third of this and grows to it over 15 seconds"
                    keys: ["clock.volume"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.clock.volume
                        from: 5
                        to: 100
                        step: 5
                        decimals: 0
                        suffix: "%"
                        onMoved: v => Config.clock.volume = v
                    }
                }

                SettingRow {
                    label: "Snooze for"
                    description: "How long snooze waits before ringing again"
                    keys: ["clock.snooze"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.clock.snooze
                        from: 1
                        to: 30
                        step: 1
                        decimals: 0
                        suffix: " min"
                        onMoved: v => Config.clock.snooze = v
                    }
                }

                SettingRow {
                    label: "Stop ringing after"
                    description: "A notification stays so you know you missed it"
                    keys: ["clock.ringMinutes"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.clock.ringMinutes
                        from: 1
                        to: 30
                        step: 1
                        decimals: 0
                        suffix: " min"
                        onMoved: v => Config.clock.ringMinutes = v
                    }
                }

                SettingRow {
                    label: "Try it"
                    description: "Rings like a timer that just ended"

                    MButton {
                        text: "Ring"
                        icon: "notifications_active"
                        variant: "tonal"
                        onClicked: Timers.ring("timer", "", "Test", "This is how it sounds")
                    }
                }
            }

            Section {
                width: parent.width
                title: "Sizes"
                icon: "straighten"
                advanced: true

                SettingRow {
                    label: "Clock panel width"
                    description: "How wide the alarms and timers panel opens"
                    keys: ["clock.panelWidth"]

                    Stepper {
                        value: Config.clock.panelWidth
                        from: 320
                        to: 800
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.clock.panelWidth = v
                    }
                }

                SettingRow {
                    label: "Clock panel height"
                    description: "The tallest the alarms and timers panel grows"
                    keys: ["clock.panelHeight"]

                    Stepper {
                        value: Config.clock.panelHeight
                        from: 400
                        to: 1400
                        step: 10
                        suffix: "px"
                        onMoved: v => Config.clock.panelHeight = v
                    }
                }
            }
        }
    }

    Component {
        id: calendarsPage

        Column {
            spacing: Style.gapLg

            Section {
                id: calendars

                readonly property var list: Config.calendar.sources ?? []

                width: parent.width
                title: "Calendars"
                icon: "calendar_month"

                MText {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: "Events show in the calendar panel and At a glance. Sign in to a CalDAV account (iCloud, Fastmail, Nextcloud, Yahoo, mailbox.org...) with an app password, or add an iCal link or file. Google Calendar has no app passwords: open its settings, pick a calendar and copy the \"Secret address in iCal format\"."
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                    bottomPadding: Style.gapSm
                }

                // keyed by position (see CustomModules): a commit replaces the whole list
                Repeater {
                    model: ScriptModel {
                        values: calendars.list.map((c, i) => i)
                    }

                    Rectangle {
                        id: source

                        required property int index
                        readonly property var modelData: calendars.list[index] ?? ({})
                        readonly property bool account: modelData.kind === "caldav"
                        readonly property bool signedIn: account && (modelData.account ?? "") !== ""
                        readonly property var found: Agenda.accounts[modelData.account ?? ""] ?? []

                        function signIn(): void {
                            Agenda.signIn(index, serverField.text, userField.text, passwordField.text);
                        }

                        width: parent.width
                        height: fields.implicitHeight + Style.gapMd * 2
                        radius: Style.radiusLg
                        color: "transparent"
                        border.width: 1
                        border.color: Colors.outlineVariant

                        // the password leaves the field once it's signed in
                        onSignedInChanged: if (signedIn)
                            passwordField.clear()

                        Column {
                            id: fields

                            x: Style.gapMd
                            y: Style.gapMd
                            width: parent.width - Style.gapMd * 2
                            spacing: Style.gapSm

                            Item {
                                width: parent.width
                                height: 40

                                TextSetting {
                                    anchors.left: parent.left
                                    anchors.right: removeSource.left
                                    anchors.rightMargin: Style.gapSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    value: source.modelData.name ?? ""
                                    placeholder: "Name"
                                    onCommitted: v => Agenda.setSource(source.index, {
                                        name: v
                                    })
                                }
                                IconButton {
                                    id: removeSource

                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 32
                                    icon: "delete"
                                    onClicked: Agenda.remove(source.index)
                                }
                            }

                            Choice {
                                visible: !source.signedIn
                                options: [
                                    {
                                        value: "link",
                                        label: "Link or file",
                                        icon: "link"
                                    },
                                    {
                                        value: "caldav",
                                        label: "Account",
                                        icon: "account_circle"
                                    }
                                ]
                                value: source.account ? "caldav" : "link"
                                onPicked: v => Agenda.setSource(source.index, {
                                    kind: v
                                })
                            }

                            TextSetting {
                                visible: !source.account
                                width: parent.width
                                value: source.modelData.url || source.modelData.path || ""
                                placeholder: "https://...ics, webcal://... or ~/calendars/home"
                                // a link is a url, anything else a path
                                onCommitted: v => Agenda.setSource(source.index, /^(https?|webcal):\/\//.test(v.trim()) ? {
                                    url: v.trim(),
                                    path: ""
                                } : {
                                    url: "",
                                    path: v.trim()
                                })
                            }

                            // --- an account, signed out: where and who ---
                            TextSetting {
                                id: serverField

                                visible: source.account && !source.signedIn
                                width: parent.width
                                value: source.modelData.caldav ?? ""
                                placeholder: "Server: caldav.icloud.com, caldav.fastmail.com, cloud.example.com/remote.php/dav"
                                onCommitted: v => Agenda.setSource(source.index, {
                                    caldav: v.trim()
                                })
                            }
                            TextSetting {
                                id: userField

                                visible: source.account && !source.signedIn
                                width: parent.width
                                value: source.modelData.user ?? ""
                                placeholder: "User name or email"
                                onCommitted: v => Agenda.setSource(source.index, {
                                    user: v.trim()
                                })
                            }
                            TextSetting {
                                id: passwordField

                                visible: source.account && !source.signedIn
                                width: parent.width
                                password: true
                                placeholder: "App password (made in your account's security settings)"
                                onSubmitted: source.signIn()
                            }
                            Item {
                                visible: source.account && !source.signedIn
                                width: parent.width
                                height: signInButton.height

                                MText {
                                    anchors.left: parent.left
                                    anchors.right: signInButton.left
                                    anchors.rightMargin: Style.gapMd
                                    anchors.verticalCenter: parent.verticalCenter
                                    wrapMode: Text.Wrap
                                    text: Agenda.signInFailed === source.index ? Agenda.signInError : ""
                                    color: Colors.error
                                    font.pixelSize: Style.textSm
                                }
                                MButton {
                                    id: signInButton

                                    anchors.right: parent.right
                                    text: Agenda.signingIn === source.index ? "Signing in" : "Sign in"
                                    icon: "login"
                                    variant: "filled"
                                    onClicked: if (Agenda.signingIn < 0)
                                        source.signIn()
                                }
                            }

                            // --- signed in: who, and which of its calendars show ---
                            Item {
                                visible: source.signedIn
                                width: parent.width
                                height: signOutButton.height

                                IconLabel {
                                    anchors.left: parent.left
                                    anchors.right: signOutButton.left
                                    anchors.rightMargin: Style.gapMd
                                    anchors.verticalCenter: parent.verticalCenter
                                    icon: "check_circle"
                                    iconColor: Colors.primary
                                    text: `${source.modelData.user ?? ""} on ${String(source.modelData.caldav ?? "").replace(/^\w+:\/\//, "").replace(/\/.*$/, "")}`
                                    color: Colors.surfaceContent
                                }
                                MButton {
                                    id: signOutButton

                                    anchors.right: parent.right
                                    text: "Sign out"
                                    icon: "logout"
                                    variant: "outlined"
                                    onClicked: Agenda.signOut(source.index)
                                }
                            }
                            MText {
                                visible: source.signedIn && Agenda.savedIn[source.modelData.account] === "file"
                                width: parent.width
                                wrapMode: Text.Wrap
                                text: "No keyring is running, so the password is kept in a file only you can read (~/.local/state/mochi-shell/calendar-secrets.json)."
                                color: Colors.surfaceVariantContent
                                font.pixelSize: Style.textSm
                            }
                            Repeater {
                                model: source.signedIn ? source.found : []

                                Item {
                                    id: cal

                                    required property var modelData
                                    readonly property bool shown: !(source.modelData.hidden ?? []).includes(modelData.href)

                                    width: fields.width
                                    height: 40

                                    Rectangle {
                                        id: dot

                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Style.gapSm
                                        width: 12
                                        height: 12
                                        radius: 6
                                        color: cal.modelData.color || Colors.primary
                                    }
                                    MText {
                                        anchors.left: dot.right
                                        anchors.leftMargin: Style.gapMd
                                        anchors.right: calSwitch.left
                                        anchors.rightMargin: Style.gapMd
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: cal.modelData.name
                                        elide: Text.ElideRight
                                    }
                                    MSwitch {
                                        id: calSwitch

                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        checked: cal.shown
                                        onToggled: Agenda.setHidden(source.index, cal.modelData.href, cal.shown)
                                    }
                                }
                            }
                        }
                    }
                }

                MText {
                    visible: Agenda.errors.length > 0
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: Agenda.errors.join("\n")
                    color: Colors.error
                    font.pixelSize: Style.textSm
                }

                SettingRow {
                    label: Agenda.enabled ? `${Agenda.events.length} ${Agenda.events.length === 1 ? "event" : "events"} loaded` : "No calendars yet"
                    keys: ["calendar.sources"]

                    Row {
                        spacing: Style.gapSm

                        MButton {
                            visible: Agenda.enabled
                            text: Agenda.loading ? "Updating" : "Refresh"
                            icon: "refresh"
                            variant: "outlined"
                            onClicked: Agenda.refresh()
                        }
                        MButton {
                            text: "Add calendar"
                            icon: "add"
                            variant: "tonal"
                            onClicked: Config.calendar.sources = [...calendars.list, {
                                    name: `Calendar ${calendars.list.length + 1}`,
                                    kind: "link",
                                    url: "",
                                    path: ""
                                }]
                        }
                    }
                }

                SettingRow {
                    label: "Remind me before events"
                    description: "A notification before each timed event"
                    keys: ["calendar.remind"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.calendar.remind
                        from: 0
                        to: 60
                        step: 5
                        decimals: 0
                        suffix: " min"
                        zeroText: "Never"
                        onMoved: v => Config.calendar.remind = v
                    }
                }

                SettingRow {
                    label: "Check for changes every"
                    description: "How often calendars are fetched again"
                    keys: ["calendar.refresh"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.calendar.refresh
                        from: 5
                        to: 120
                        step: 5
                        decimals: 0
                        suffix: " min"
                        onMoved: v => Config.calendar.refresh = v
                    }
                }
            }
        }
    }

    Component {
        id: weatherPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Weather"
                icon: "partly_cloudy_day"

                SettingRow {
                    label: "Weather"
                    description: "In the bar, the calendar and desktop widgets"
                    keys: ["weather.enabled"]

                    MSwitch {
                        checked: Config.weather.enabled
                        onToggled: Config.weather.enabled = !Config.weather.enabled
                    }
                }

                SettingRow {
                    label: "City"
                    description: Weather.notFound ? `Couldn't find "${Weather.notFound}". Try a bigger city nearby, or check the spelling` : Weather.place ? `Showing ${Weather.place}` : "Empty = guess from your IP"
                    keys: ["weather.location"]
                    wide: true

                    TextSetting {
                        value: Config.weather.location
                        placeholder: "e.g. Tel Aviv"
                        onCommitted: v => Config.weather.location = v
                    }
                }

                SettingRow {
                    label: "Fahrenheit"
                    description: "Off: Celsius"
                    keys: ["weather.fahrenheit"]

                    MSwitch {
                        checked: Config.weather.fahrenheit
                        onToggled: Config.weather.fahrenheit = !Config.weather.fahrenheit
                    }
                }

                SettingRow {
                    label: "Refresh every"
                    description: "How often the forecast updates"
                    keys: ["weather.refreshMinutes"]

                    Stepper {
                        value: Config.weather.refreshMinutes
                        from: 5
                        to: 180
                        step: 5
                        suffix: " min"
                        onMoved: v => Config.weather.refreshMinutes = v
                    }
                }
            }
        }
    }

    Component {
        id: automationPage

        AutomationPage {}
    }

    Component {
        id: displaysPage

        Column {
            spacing: Style.gapLg

            DisplaysPage {
                width: parent.width
            }

            Section {
                width: parent.width
                title: "Display"
                icon: "brightness_6"

                SettingRow {
                    label: "Night light warmth"
                    description: "Lower is warmer and more orange"
                    keys: ["nightLight.temperature"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.nightLight.temperature
                        from: 2500
                        to: 6000
                        step: 100
                        decimals: 0
                        suffix: "K"
                        onMoved: v => Config.nightLight.temperature = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Monitor brightness sliders"
                    description: Brightness.available ? `${Brightness.monitors.length} monitor(s) over DDC` : "Needs ddcutil and i2c access"
                    keys: ["brightness.enabled"]

                    MSwitch {
                        checked: Config.brightness.enabled
                        onToggled: Config.brightness.enabled = !Config.brightness.enabled
                    }
                }

                SettingRow {
                    label: "One slider for all monitors"
                    description: "Brightness changes on every monitor together"
                    keys: ["brightness.linked"]

                    MSwitch {
                        checked: Config.brightness.linked
                        onToggled: Config.brightness.linked = !Config.brightness.linked
                    }
                }

                SettingRow {
                    label: "Brightness step"
                    description: "Per key press or scroll notch"
                    keys: ["brightness.step"]

                    Stepper {
                        value: Math.round(Config.brightness.step * 100)
                        from: 1
                        to: 25
                        step: 1
                        suffix: "%"
                        onMoved: v => Config.brightness.step = v / 100
                    }
                }
            }
        }
    }

    Component {
        id: profilesPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Profiles"
                icon: "style"

                ProfileList {}
            }
        }
    }

    Component {
        id: controlPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Control center"
                icon: "toggle_on"

                SettingRow {
                    label: "Tiles"
                    description: "Which quick settings show, in what order and how wide: arrange them in the panel"
                    keys: ["controlCenter.tiles"]

                    MButton {
                        text: "Arrange"
                        icon: "edit"
                        variant: "tonal"
                        onClicked: {
                            Ui.open("control", Ui.screen, undefined);
                            Ui.controlEditing = true;
                        }
                    }
                }
            }
        }
    }

    Component {
        id: capturePage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Screenshots"
                icon: "screenshot_region"

                SettingRow {
                    label: "Area screenshot"
                    description: "The command for area screenshots"
                    keys: ["tools.screenshotArea"]
                    wide: true

                    TextSetting {
                        value: Config.tools.screenshotArea
                        onCommitted: v => Config.tools.screenshotArea = v
                    }
                }

                SettingRow {
                    label: "Screen screenshot"
                    description: "The command for whole-screen screenshots"
                    keys: ["tools.screenshotScreen"]
                    wide: true

                    TextSetting {
                        value: Config.tools.screenshotScreen
                        onCommitted: v => Config.tools.screenshotScreen = v
                    }
                }

                SettingRow {
                    label: "Annotate screenshot"
                    description: "The command for screenshots you draw on"
                    keys: ["tools.screenshotEdit"]
                    wide: true

                    TextSetting {
                        value: Config.tools.screenshotEdit
                        onCommitted: v => Config.tools.screenshotEdit = v
                    }
                }

                SettingRow {
                    label: "Color picker"
                    description: "The command for the color picker"
                    keys: ["tools.colorPicker"]
                    wide: true

                    TextSetting {
                        value: Config.tools.colorPicker
                        onCommitted: v => Config.tools.colorPicker = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Recording"
                icon: "videocam"

                SettingRow {
                    label: "Recordings folder"
                    description: "Where screen recordings are saved"
                    keys: ["tools.recordDir"]
                    wide: true

                    TextSetting {
                        value: Config.tools.recordDir
                        onCommitted: v => Config.tools.recordDir = v
                    }
                }

                SettingRow {
                    label: "Record"
                    description: "What the record button captures (right click does the other)"
                    keys: ["tools.recordMode"]

                    Choice {
                        value: Config.tools.recordMode
                        options: [
                            {
                                value: "area",
                                label: "An area"
                            },
                            {
                                value: "screen",
                                label: "The screen"
                            }
                        ]
                        onPicked: v => Config.tools.recordMode = v
                    }
                }

                SettingRow {
                    label: "Record audio too"
                    description: "Records what you hear along with the screen"
                    keys: ["tools.recordAudio"]

                    MSwitch {
                        checked: Config.tools.recordAudio
                        onToggled: Config.tools.recordAudio = !Config.tools.recordAudio
                    }
                }
            }

            Section {
                width: parent.width
                title: "Replay buffer"
                icon: "replay"

                MText {
                    width: parent.width
                    text: "Keeps the last few seconds of the screen in memory, and saves them when you ask: bind a key to mochi ipc call replay save (or click the replay icon on the bar)."
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                    wrapMode: Text.Wrap
                    bottomPadding: Style.gapSm
                }

                SettingRow {
                    label: "Replay buffer"
                    description: Replay.running ? `On: keeping the last ${Config.replay.seconds} seconds` : "Off"
                    keys: ["replay.enabled"]

                    MSwitch {
                        checked: Config.replay.enabled
                        onToggled: Config.replay.enabled = !Config.replay.enabled
                    }
                }

                SettingRow {
                    label: "Keep the last"
                    description: "Seconds kept in memory, ready to save"
                    keys: ["replay.seconds"]

                    Stepper {
                        value: Config.replay.seconds
                        from: 5
                        to: 600
                        step: 5
                        suffix: " s"
                        onMoved: v => Config.replay.seconds = v
                    }
                }

                SettingRow {
                    label: "Record"
                    description: "Ask me: you pick a screen once and it's remembered. A monitor directly needs NixOS's programs.gpu-screen-recorder.enable"
                    keys: ["replay.capture"]

                    Choice {
                        value: Config.replay.capture
                        options: [
                            {
                                value: "portal",
                                label: "Ask me"
                            },
                            ...Quickshell.screens.map(sc => ({
                                        value: sc.name,
                                        label: sc.name
                                    }))
                        ]
                        onPicked: v => Config.replay.capture = v
                    }
                }

                SettingRow {
                    label: "Frame rate"
                    description: "Frames per second recorded"
                    keys: ["replay.fps"]

                    Choice {
                        value: Config.replay.fps
                        options: [
                            {
                                value: 30,
                                label: "30"
                            },
                            {
                                value: 60,
                                label: "60"
                            },
                            {
                                value: 120,
                                label: "120"
                            },
                            {
                                value: 144,
                                label: "144"
                            }
                        ]
                        onPicked: v => Config.replay.fps = v
                    }
                }

                SettingRow {
                    label: "Quality"
                    description: "Higher looks better and makes bigger files"
                    keys: ["replay.quality"]

                    Choice {
                        value: Config.replay.quality
                        options: [
                            {
                                value: "medium",
                                label: "Medium"
                            },
                            {
                                value: "high",
                                label: "High"
                            },
                            {
                                value: "very_high",
                                label: "Very high"
                            },
                            {
                                value: "ultra",
                                label: "Ultra"
                            }
                        ]
                        onPicked: v => Config.replay.quality = v
                    }
                }

                SettingRow {
                    label: "Sound"
                    description: "What replays hear: your speakers, your mic, or nothing"
                    keys: ["replay.audio"]

                    Choice {
                        value: Config.replay.audio
                        options: [
                            {
                                value: "default_output",
                                label: "What you hear"
                            },
                            {
                                value: "default_input",
                                label: "Microphone"
                            },
                            {
                                value: "default_output|default_input",
                                label: "Both"
                            },
                            {
                                value: "",
                                label: "None"
                            }
                        ]
                        onPicked: v => Config.replay.audio = v
                    }
                }

                SettingRow {
                    label: "Codec"
                    description: "Auto picks what your GPU encodes best; AV1 makes the smallest files"
                    keys: ["replay.codec"]

                    Choice {
                        value: Config.replay.codec
                        options: [
                            {
                                value: "auto",
                                label: "Auto"
                            },
                            {
                                value: "h264",
                                label: "H.264"
                            },
                            {
                                value: "hevc",
                                label: "HEVC"
                            },
                            {
                                value: "av1",
                                label: "AV1"
                            }
                        ]
                        onPicked: v => Config.replay.codec = v
                    }
                }

                SettingRow {
                    label: "Save to"
                    description: "The folder saved replays go in"
                    keys: ["replay.dir"]
                    wide: true

                    TextSetting {
                        value: Config.replay.dir
                        placeholder: "~/Videos/Replays"
                        onCommitted: v => Config.replay.dir = v.trim() || "~/Videos/Replays"
                    }
                }

                SettingRow {
                    label: "A notification for each replay"
                    description: "With the file's name, when one is saved"
                    keys: ["replay.notify"]

                    MSwitch {
                        checked: Config.replay.notify
                        onToggled: Config.replay.notify = !Config.replay.notify
                    }
                }

                SettingRow {
                    label: "Replay icon on the bar"
                    description: "In the privacy module while it runs; click it to save"
                    keys: ["replay.showInBar"]

                    MSwitch {
                        checked: Config.replay.showInBar
                        onToggled: Config.replay.showInBar = !Config.replay.showInBar
                    }
                }

                SettingRow {
                    label: "Recorder"
                    description: "The gpu-screen-recorder command (mochi's package brings it)"
                    keys: ["replay.command"]
                    wide: true

                    TextSetting {
                        value: Config.replay.command
                        onCommitted: v => Config.replay.command = v.trim() || "gpu-screen-recorder"
                    }
                }
            }

            Section {
                width: parent.width
                title: "Text on the screen"
                icon: "translate"

                SettingRow {
                    label: "Read text in"
                    description: `Pins the tesseract languages for the screen tools, joined with + (eng+deu). Empty: ${Snip.installed.length ? `the installed ones (${Snip.installed.join(", ")}), each tried alone and together, keeping the best read` : "English"}`
                    keys: ["tools.ocrLanguages"]
                    wide: true

                    TextSetting {
                        value: Config.tools.ocrLanguages
                        placeholder: Snip.installed.length ? `Installed: ${Snip.installed.join(", ")}` : "English"
                        onCommitted: v => Config.tools.ocrLanguages = v.trim()
                    }
                }

                SettingRow {
                    label: "Translate from"
                    description: "The language the text is in. Detect it, unless it keeps guessing wrong"
                    keys: ["tools.translateFrom"]
                    wide: true

                    LanguagePicker {
                        width: parent.width
                        allowDetect: true
                        value: Snip.source
                        onPicked: code => Snip.setSource(code)
                    }
                }

                SettingRow {
                    label: "Translate to"
                    description: "Translating sends the text to Google Translate"
                    keys: ["tools.translateTo", "tools.translateRecent"]
                    wide: true

                    LanguagePicker {
                        width: parent.width
                        value: Snip.target
                        onPicked: code => Snip.setTarget(code)
                    }
                }
            }
        }
    }

    Component {
        id: systemPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Volume"
                icon: "volume_up"

                SettingRow {
                    label: "Volume step"
                    description: "Per volume key press or scroll notch"
                    keys: ["audio.step"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.audio.step * 100
                        from: 1
                        to: 20
                        step: 1
                        decimals: 0
                        suffix: "%"
                        onMoved: v => Config.audio.step = Math.round(v) / 100
                    }
                }

                SettingRow {
                    label: "Volume limit"
                    description: "Volume keys and sliders stop here; above 100% boosts"
                    keys: ["audio.maxVolume"]

                    Stepper {
                        value: Math.round(Config.audio.maxVolume * 100)
                        from: 50
                        to: 150
                        step: 5
                        suffix: "%"
                        onMoved: v => Config.audio.maxVolume = v / 100
                    }
                }
            }

            Section {
                width: parent.width
                title: "Screen time"
                icon: "hourglass_bottom"

                SettingRow {
                    label: "Count screen time"
                    description: "How long each app has the focus, per day; kept only on this computer"
                    keys: ["screenTime.enabled"]

                    MSwitch {
                        checked: Config.screenTime.enabled
                        onToggled: Config.screenTime.enabled = !Config.screenTime.enabled
                    }
                }

                SettingRow {
                    visible: Config.screenTime.enabled
                    label: "Stop counting after"
                    description: "This long without input"
                    keys: ["screenTime.idleAfter"]

                    Stepper {
                        value: Config.screenTime.idleAfter
                        from: 1
                        to: 60
                        step: 1
                        suffix: " min"
                        onMoved: v => Config.screenTime.idleAfter = v
                    }
                }

                SettingRow {
                    visible: Config.screenTime.enabled
                    label: "Keep"
                    description: "Days of history kept"
                    keys: ["screenTime.keepDays"]

                    Stepper {
                        value: Config.screenTime.keepDays
                        from: 7
                        to: 365
                        step: 1
                        suffix: " days"
                        onMoved: v => Config.screenTime.keepDays = v
                    }
                }

                SettingRow {
                    visible: Config.screenTime.enabled
                    label: "Don't count"
                    description: "App ids, comma separated (e.g. a game launcher left open)"
                    keys: ["screenTime.ignore"]
                    wide: true

                    TextSetting {
                        value: Config.screenTime.ignore.join(", ")
                        placeholder: "steam, discord"
                        onCommitted: v => Config.screenTime.ignore = v.split(",").map(t => t.trim()).filter(t => t)
                    }
                }

                SettingRow {
                    label: "Forget all screen time"
                    description: "Deletes every recorded day"

                    MButton {
                        text: "Forget"
                        icon: "delete"
                        variant: "outlined"
                        onClicked: ScreenTime.clear()
                    }
                }
            }

            Section {
                width: parent.width
                title: "Hot corners"
                icon: "north_west"

                SettingRow {
                    label: "Hot corners"
                    description: "Rest the pointer in a screen corner to run something (the overview, the launcher, a command...)"
                    keys: ["hotCorners.enabled"]

                    MSwitch {
                        checked: Config.hotCorners.enabled
                        onToggled: Config.hotCorners.enabled = !Config.hotCorners.enabled
                    }
                }

                ActionPicker {
                    visible: Config.hotCorners.enabled
                    label: "Top left"
                    keys: ["hotCorners.topLeft"]
                    value: Config.hotCorners.topLeft
                    onPicked: v => Config.hotCorners.topLeft = v
                }

                ActionPicker {
                    visible: Config.hotCorners.enabled
                    label: "Top right"
                    keys: ["hotCorners.topRight"]
                    value: Config.hotCorners.topRight
                    onPicked: v => Config.hotCorners.topRight = v
                }

                ActionPicker {
                    visible: Config.hotCorners.enabled
                    label: "Bottom left"
                    keys: ["hotCorners.bottomLeft"]
                    value: Config.hotCorners.bottomLeft
                    onPicked: v => Config.hotCorners.bottomLeft = v
                }

                ActionPicker {
                    visible: Config.hotCorners.enabled
                    label: "Bottom right"
                    keys: ["hotCorners.bottomRight"]
                    value: Config.hotCorners.bottomRight
                    onPicked: v => Config.hotCorners.bottomRight = v
                }

                SettingRow {
                    visible: Config.hotCorners.enabled
                    label: "Wait in the corner"
                    description: "How long the pointer rests there first"
                    keys: ["hotCorners.delay"]

                    Stepper {
                        value: Config.hotCorners.delay
                        from: 0
                        to: 2000
                        step: 50
                        suffix: " ms"
                        onMoved: v => Config.hotCorners.delay = v
                    }
                }

                SettingRow {
                    visible: Config.hotCorners.enabled
                    label: "Corner size"
                    description: "How far into the corner counts"
                    keys: ["hotCorners.size"]

                    Stepper {
                        value: Config.hotCorners.size
                        from: 1
                        to: 40
                        step: 1
                        onMoved: v => Config.hotCorners.size = v
                    }
                }

                SettingRow {
                    visible: Config.hotCorners.enabled
                    label: "Not over fullscreen apps"
                    description: "Games and videos keep their corners"
                    keys: ["hotCorners.ignoreFullscreen"]

                    MSwitch {
                        checked: Config.hotCorners.ignoreFullscreen
                        onToggled: Config.hotCorners.ignoreFullscreen = !Config.hotCorners.ignoreFullscreen
                    }
                }

                SettingRow {
                    visible: Config.hotCorners.enabled
                    label: "Only the outer corners"
                    description: "Not where two monitors meet: the pointer crosses those"
                    keys: ["hotCorners.outerOnly"]

                    MSwitch {
                        checked: Config.hotCorners.outerOnly
                        onToggled: Config.hotCorners.outerOnly = !Config.hotCorners.outerOnly
                    }
                }
            }

            Section {
                width: parent.width
                title: "Start over"
                icon: "restart_alt"

                SettingRow {
                    label: "Welcome steps"
                    description: "Walk through the first-run choices again: colors, the bar and motion"

                    MButton {
                        text: "Show them"
                        icon: "waving_hand"
                        variant: "tonal"
                        onClicked: Ui.open("welcome", root.screenName, null)
                    }
                }

                SettingRow {
                    label: root.confirmReset ? "Sure? Every setting goes back to its default" : "Reset every setting"
                    description: "Your config file is rewritten with the defaults"

                    MButton {
                        text: root.confirmReset ? "Yes, reset" : "Reset everything"
                        icon: "restart_alt"
                        variant: root.confirmReset ? "filled" : "outlined"
                        onClicked: {
                            if (root.confirmReset) {
                                root.confirmReset = false;
                                Config.resetEverything();
                            } else {
                                root.confirmReset = true;
                                confirmTimer.restart();
                            }
                        }
                    }
                }
            }
        }
    }
}
