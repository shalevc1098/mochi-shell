pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.theme
import qs.components

// Quick settings: volume, toggles (with expandable detail pages) and media. Notifications have
// their own panel (the bell).
Popout {
    id: root

    readonly property real pad: Style.gapMd
    readonly property bool editing: Ui.controlEditing
    property string uptime: ""

    fallbackAlign: "right"
    name: "control"
    contentWidth: Config.panels.controlWidth
    contentHeight: column.implicitHeight + pad * 2

    onOpened: uptimeFile.reload()
    // back to the main page once it's gone (unless it's open on another monitor meanwhile)
    onHidden: if (Ui.panel !== "control") {
        Ui.controlPage = "";
        Ui.controlEditing = false;
    }
    onEditingChanged: if (editing)
        Ui.controlPage = ""

    Spring on contentHeight {
        kind: "fast"
    }

    FileView {
        id: uptimeFile

        path: "/proc/uptime"
        onLoaded: {
            const s = parseFloat(text().split(" ")[0]);
            const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            root.uptime = `up ${d ? d + "d " : ""}${h ? h + "h " : ""}${m}m`;
        }
    }

    Flickable {
        id: flick

        // to the bottom edge, the room below the content scrolling with it (see Keybinds)
        anchors.fill: parent
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.topMargin: root.pad
        contentHeight: column.implicitHeight + root.pad
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        WheelScroll {
            flickable: flick
        }

        Column {
            id: column

            width: flick.width
            spacing: Style.gapMd

            // header
            Item {
                width: parent.width
                height: 48

                Avatar {
                    id: avatar

                    size: 44
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    anchors.left: avatar.right
                    anchors.leftMargin: Style.gapMd
                    anchors.right: headerActions.left
                    anchors.verticalCenter: parent.verticalCenter

                    MText {
                        width: parent.width
                        text: `Hi, ${Quickshell.env("USER")}`
                        font.pixelSize: Style.textLg
                        font.weight: Font.DemiBold
                    }

                    MText {
                        width: parent.width
                        text: root.uptime
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                }

                Row {
                    id: headerActions

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.gapXs

                    IconButton {
                        icon: "edit"
                        variant: "tonal"
                        toggled: root.editing
                        onClicked: Ui.controlEditing = !Ui.controlEditing
                    }
                    IconButton {
                        icon: "settings"
                        variant: "tonal"
                        onClicked: Ui.open("settings", Ui.screen, undefined)
                    }
                    IconButton {
                        icon: "lock"
                        variant: "tonal"
                        onClicked: Session.lock()
                    }
                    IconButton {
                        icon: "power_settings_new"
                        variant: "tonal"
                        onClicked: Ui.open("session", Ui.screen, undefined)
                    }
                }
            }

            // quick actions
            Grid {
                id: quick

                readonly property var items: [
                    {
                        icon: "screenshot_region",
                        label: "Area",
                        run: () => Tools.screenshotArea()
                    },
                    {
                        icon: "screenshot_monitor",
                        label: "Screen",
                        run: () => Tools.screenshotScreen()
                    },
                    {
                        icon: "draw",
                        label: "Annotate",
                        run: () => Tools.screenshotEdit()
                    },
                    {
                        icon: "colorize",
                        label: "Pick color",
                        run: () => Tools.pickColor()
                    },
                    {
                        icon: "document_scanner",
                        label: "Text",
                        run: () => Snip.start("text")
                    },
                    {
                        icon: Tools.recording ? "stop_circle" : "screen_record",
                        label: Tools.recording ? "Stop" : "Record",
                        run: () => Tools.toggleRecording(""),
                        alt: () => Tools.toggleRecording(Config.tools.recordMode === "area" ? "screen" : "area"),
                        enabled: Tools.canRecord,
                        on: Tools.recording
                    },
                    {
                        icon: "wallpaper",
                        label: "Wallpaper",
                        run: () => Ui.open("wallpaper", Ui.screen, undefined)
                    }
                ]

                width: parent.width
                columns: quick.items.length
                columnSpacing: Style.gapXs

                Repeater {
                    model: quick.items

                    Column {
                        id: qa

                        required property var modelData

                        width: (quick.width - quick.columnSpacing * (quick.columns - 1)) / quick.columns
                        spacing: 4
                        opacity: modelData.enabled === false ? 0.4 : 1

                        IconButton {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width
                            height: 44
                            icon: qa.modelData.icon
                            iconSize: 22
                            variant: "tonal"
                            toggled: qa.modelData.on === true
                            enabled: qa.modelData.enabled !== false
                            opacity: 1 // the whole column (label too) dims instead
                            radius: toggled ? Style.radiusSm : height / 2
                            onClicked: qa.modelData.run()
                            onRightClicked: (qa.modelData.alt ?? qa.modelData.run)()
                        }

                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qa.modelData.label
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }
                }
            }

            // volume / microphone
            Column {
                width: parent.width
                spacing: Style.gapSm

                Row {
                    width: parent.width
                    spacing: Style.gapSm

                    MSlider {
                        width: parent.width - 40 - Style.gapSm
                        icon: Audio.icon
                        value: Audio.muted ? 0 : Audio.volume
                        to: Config.audio.maxVolume
                        onMoved: v => Audio.setVolume(v)
                        onIconClicked: Audio.toggleMute()
                    }

                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        icon: "speaker_group"
                        toggled: Ui.controlPage === "output"
                        onClicked: Ui.controlPage = Ui.controlPage === "output" ? "" : "output"
                    }
                }

                Row {
                    width: parent.width
                    spacing: Style.gapSm

                    MSlider {
                        width: parent.width - 40 - Style.gapSm
                        icon: Audio.micIcon
                        value: Audio.micMuted ? 0 : Audio.micVolume
                        onMoved: v => Audio.setMicVolume(v)
                        onIconClicked: Audio.toggleMicMute()
                    }

                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        icon: "settings_voice"
                        toggled: Ui.controlPage === "input"
                        onClicked: Ui.controlPage = Ui.controlPage === "input" ? "" : "input"
                    }
                }

                // monitor brightness (DDC)
                // rows keyed by monitor name: every move replaces Brightness.monitors, and a plain
                // array model rebuilt the slider under the pointer (a drag stopped after one step)
                Repeater {
                    model: ScriptModel {
                        values: Config.brightness.enabled ? (Config.brightness.linked ? Brightness.monitors.slice(0, 1) : Brightness.monitors).map(m => m.name) : []
                    }

                    Row {
                        id: bright

                        required property string modelData
                        readonly property var mon: Brightness.monitors.find(m => m.name === modelData) ?? null

                        width: parent.width
                        spacing: Style.gapSm

                        MSlider {
                            width: parent.width - 40 - Style.gapSm
                            icon: "brightness_6"
                            value: bright.mon?.value ?? 0
                            onMoved: v => Brightness.set(bright.modelData, v)
                        }

                        MText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40
                            horizontalAlignment: Text.AlignHCenter
                            text: Config.brightness.linked ? "All" : bright.modelData
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }
                }
            }

            // toggles: a grid four columns wide, each tile 1-4 of them, in `controlCenter.tiles`
            // order. While arranging (the pencil), a tile drags to a new place, its grip resizes it
            // and its cross hides it; the others make room as it moves.
            Item {
                id: tiles

                readonly property int columns: 4
                readonly property real gap: Style.gapSm
                readonly property real cell: (width - gap * (columns - 1)) / columns
                readonly property real tileHeight: 64
                readonly property var ids: ["network", "vpn", "tailscale", "bluetooth", "dnd", "awake", "nightLight", "darkTheme", "power"]

                // which tiles have something to show here (kept apart from `defs`, which changes
                // with every Wi-Fi signal step, so the layout isn't worked out again for those)
                readonly property var avail: ({
                        network: true,
                        vpn: Vpn.available,
                        tailscale: Tailscale.available,
                        bluetooth: Bt.available,
                        dnd: true,
                        awake: true,
                        nightLight: Tools.canNightLight,
                        darkTheme: true,
                        power: true
                    })
                readonly property var defs: {
                    const profile = PowerProfiles.profile;
                    const tsBusy = Tailscale.busy === "up" ? "Connecting..." : Tailscale.busy === "down" ? "Disconnecting..." : "";
                    return {
                        network: Net.wifi !== null ? {
                            icon: Net.activeWifi ? Net.wifiIcon(Net.activeWifi.signalStrength) : Net.wifiEnabled ? "wifi" : "wifi_off",
                            label: "Wi-Fi",
                            sublabel: Net.activeWifi?.name ?? (!Net.wifiEnabled ? "Off" : Net.wired ? "Using Ethernet" : "Not connected"),
                            active: Net.wifiEnabled,
                            page: "wifi",
                            run: () => Net.toggleWifi()
                        } : {
                            icon: Net.icon,
                            label: "Network",
                            sublabel: Net.label,
                            active: Net.online,
                            page: "",
                            run: null
                        },
                        vpn: {
                            icon: Vpn.connected ? "vpn_lock" : "vpn_key",
                            label: "VPN",
                            sublabel: Vpn.label,
                            active: Vpn.connected,
                            page: "vpn",
                            run: () => Vpn.toggle()
                        },
                        tailscale: {
                            icon: "device_hub",
                            label: "Tailscale",
                            sublabel: tsBusy || Tailscale.label,
                            active: Tailscale.connected,
                            page: "tailscale",
                            // signed out, `tailscale up` would wait for a login: the page says how
                            run: () => Tailscale.backend === "NeedsLogin" ? Ui.controlPage = "tailscale" : Tailscale.setUp(!Tailscale.connected)
                        },
                        bluetooth: {
                            icon: Bt.icon,
                            label: "Bluetooth",
                            sublabel: Bt.label,
                            active: Bt.enabled,
                            page: "bluetooth",
                            run: () => Bt.toggle()
                        },
                        dnd: {
                            icon: Notifs.dnd ? "do_not_disturb_on" : "notifications",
                            label: "Do not disturb",
                            sublabel: Config.notifications.dnd ? "On" : Rules.dnd ? "On by a rule" : "Off",
                            active: Notifs.dnd,
                            page: "",
                            run: () => Notifs.toggleDnd()
                        },
                        awake: {
                            icon: "coffee",
                            label: "Keep awake",
                            sublabel: Ui.keepAwake ? "Screen stays on" : "Off",
                            active: Ui.keepAwake,
                            page: "",
                            run: () => Ui.keepAwake = !Ui.keepAwake
                        },
                        nightLight: {
                            icon: "nightlight",
                            label: "Night light",
                            sublabel: Tools.nightLight ? `${Config.nightLight.temperature}K` : "Off",
                            active: Tools.nightLight,
                            page: "",
                            run: () => Tools.toggleNightLight()
                        },
                        darkTheme: {
                            icon: Colors.dark ? "dark_mode" : "light_mode",
                            label: "Dark theme",
                            sublabel: Colors.dark ? "On" : "Off",
                            active: Colors.dark,
                            page: "",
                            run: () => Config.theme.mode = Colors.dark ? "light" : "dark"
                        },
                        power: {
                            icon: profile === PowerProfile.PowerSaver ? "eco" : profile === PowerProfile.Performance ? "bolt" : "balance",
                            label: "Power mode",
                            sublabel: profile === PowerProfile.PowerSaver ? "Power saver" : profile === PowerProfile.Performance ? "Performance" : "Balanced",
                            active: profile !== PowerProfile.Balanced,
                            page: "",
                            run: () => {
                                const order = [PowerProfile.PowerSaver, PowerProfile.Balanced];
                                if (PowerProfiles.hasPerformanceProfile)
                                    order.push(PowerProfile.Performance);
                                PowerProfiles.profile = order[(order.indexOf(profile) + 1) % order.length];
                            }
                        }
                    };
                }

                // the arrangement while a tile is being dragged or resized (saved when let go)
                property var draft: null
                readonly property var saved: {
                    const seen = {};
                    return (Config.controlCenter.tiles ?? []).map(t => typeof t === "string" ? {
                                id: t,
                                size: 2
                            } : {
                                id: String(t?.id),
                                size: Math.max(1, Math.min(columns, Math.round(Number(t?.size) || 2)))
                            }).filter(t => ids.includes(t.id) && !seen[t.id] && (seen[t.id] = true));
                }
                readonly property var arrangement: draft ?? saved
                readonly property var layout: flow(arrangement)
                readonly property var hidden: ids.filter(id => avail[id] && !arrangement.some(t => t.id === id))

                // left to right, a tile that doesn't fit the row's room starting the next row
                function flow(list: var): var {
                    const pos = {};
                    let col = 0, row = 0;
                    for (const t of list) {
                        if (!avail[t.id])
                            continue;
                        if (col + t.size > columns) {
                            col = 0;
                            row++;
                        }
                        pos[t.id] = {
                            x: col * (cell + gap),
                            y: row * (tileHeight + gap),
                            width: t.size * cell + (t.size - 1) * gap,
                            size: t.size
                        };
                        col += t.size;
                    }
                    return {
                        pos: pos,
                        rows: Object.keys(pos).length ? row + 1 : 0
                    };
                }

                function begin(): void {
                    draft = arrangement.map(t => Object.assign({}, t));
                }
                function commit(): void {
                    if (draft && JSON.stringify(draft) !== JSON.stringify(saved))
                        Config.controlCenter.tiles = draft;
                    draft = null;
                }
                // put the dragged tile where its slot would be nearest the tile's center
                function dragTo(id: string, cx: real, cy: real): void {
                    const me = draft.find(t => t.id === id);
                    const rest = draft.filter(t => t.id !== id);
                    let best = 0, bestD = Infinity;
                    for (let i = 0; i <= rest.length; i++) {
                        const p = flow([...rest.slice(0, i), me, ...rest.slice(i)]).pos[id];
                        const d = (p.x + p.width / 2 - cx) ** 2 + (p.y + tileHeight / 2 - cy) ** 2;
                        if (d < bestD - 0.5) {
                            bestD = d;
                            best = i;
                        }
                    }
                    const next = [...rest.slice(0, best), me, ...rest.slice(best)];
                    if (JSON.stringify(next) !== JSON.stringify(draft))
                        draft = next;
                }
                function resize(id: string, size: int): void {
                    if (draft.find(t => t.id === id)?.size !== size)
                        draft = draft.map(t => t.id === id ? {
                                id: id,
                                size: size
                            } : t);
                }
                function remove(id: string): void {
                    Config.controlCenter.tiles = arrangement.filter(t => t.id !== id);
                }
                function add(id: string): void {
                    Config.controlCenter.tiles = [...arrangement, {
                            id: id,
                            size: 2
                        }];
                }

                width: parent.width
                height: Math.max(0, layout.rows * (tileHeight + gap) - gap)

                Spring on height {
                    kind: "fast"
                }

                Repeater {
                    model: tiles.ids

                    Item {
                        id: slot

                        required property string modelData
                        readonly property var def: tiles.defs[modelData]
                        readonly property var place: tiles.layout.pos[modelData] ?? null
                        property bool placedBefore: false
                        property bool held: false // dragged: follows the pointer
                        property real grabX
                        property real grabY

                        // a layout change glides the tile to its new place; one that just appeared
                        // starts there
                        function settle(): void {
                            if (!place || held)
                                return;
                            if (!placedBefore) {
                                glide.stop();
                                x = place.x;
                                y = place.y;
                                width = place.width;
                            } else if (x !== place.x || y !== place.y || width !== place.width) {
                                gx.to = place.x;
                                gy.to = place.y;
                                gw.to = place.width;
                                gx.distance = Math.abs(place.x - x);
                                gy.distance = Math.abs(place.y - y);
                                gw.distance = Math.abs(place.width - width);
                                glide.restart();
                            }
                        }

                        function follow(): void {
                            settle();
                            placedBefore = place !== null;
                        }

                        onPlaceChanged: follow()
                        Component.onCompleted: follow()

                        height: tiles.tileHeight
                        z: held ? 2 : 0
                        opacity: place ? (held ? 0.9 : 1) : 0
                        scale: place ? 1 : 0.85
                        visible: opacity > 0

                        Behavior on opacity {
                            Anim {
                                kind: "effectFast"
                            }
                        }
                        Behavior on scale {
                            Anim {
                                kind: "fast"
                            }
                        }

                        ParallelAnimation {
                            id: glide

                            Anim {
                                id: gx

                                target: slot
                                property: "x"
                            }
                            Anim {
                                id: gy

                                target: slot
                                property: "y"
                            }
                            Anim {
                                id: gw

                                target: slot
                                property: "width"
                            }
                        }

                        Tile {
                            id: tile

                            anchors.fill: parent
                            icon: slot.def.icon
                            label: slot.def.label
                            sublabel: slot.def.sublabel
                            active: slot.def.active
                            hasMenu: slot.def.page !== "" && !root.editing
                            compact: (slot.place?.size ?? 2) === 1
                            onClicked: if (slot.def.run)
                                slot.def.run()
                            onMenuClicked: Ui.controlPage = Ui.controlPage === slot.def.page ? "" : slot.def.page
                        }

                        // arranging: drag anywhere on the tile to move it (covers its own clicks)
                        MouseArea {
                            anchors.fill: parent
                            visible: root.editing
                            preventStealing: true
                            cursorShape: slot.held ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                            onPressed: mouse => {
                                const p = mapToItem(tiles, mouse.x, mouse.y);
                                glide.stop();
                                slot.grabX = p.x - slot.x;
                                slot.grabY = p.y - slot.y;
                                slot.held = true;
                                tiles.begin();
                            }
                            onPositionChanged: mouse => {
                                if (!slot.held)
                                    return;
                                const p = mapToItem(tiles, mouse.x, mouse.y);
                                slot.x = p.x - slot.grabX;
                                slot.y = p.y - slot.grabY;
                                tiles.dragTo(slot.modelData, slot.x + slot.width / 2, slot.y + slot.height / 2);
                            }
                            onReleased: drop()
                            onCanceled: drop()

                            function drop(): void {
                                if (!slot.held)
                                    return;
                                slot.held = false;
                                tiles.commit();
                                slot.settle();
                            }
                        }

                        Rectangle {
                            visible: root.editing
                            anchors.fill: parent
                            radius: tile.radius
                            color: "transparent"
                            border.width: 2
                            border.color: tile.active ? Colors.primaryContent : Colors.primary
                            opacity: 0.6
                        }

                        // the grip on the right edge: drag it sideways to make the tile 1-4 columns wide
                        MouseArea {
                            visible: root.editing
                            anchors.right: parent.right
                            width: 24
                            height: parent.height
                            preventStealing: true
                            cursorShape: Qt.SizeHorCursor
                            onPressed: tiles.begin()
                            onPositionChanged: mouse => {
                                if (!pressed || !slot.place)
                                    return;
                                const want = mapToItem(tiles, mouse.x, mouse.y).x - slot.place.x;
                                tiles.resize(slot.modelData, Math.max(1, Math.min(tiles.columns, Math.round((want + tiles.gap) / (tiles.cell + tiles.gap)))));
                            }
                            onReleased: tiles.commit()
                            onCanceled: tiles.commit()

                            Rectangle {
                                anchors.centerIn: parent
                                width: 4
                                height: 20
                                radius: 2
                                color: tile.contentColor
                                opacity: 0.7
                            }
                        }

                        IconButton {
                            visible: root.editing
                            anchors.right: parent.right
                            anchors.top: parent.top
                            size: 22
                            iconSize: 14
                            // the tile's colors swapped, so it reads on a lit tile and a dark one
                            baseColor: hot ? Colors.hover : tile.contentColor
                            contentColor: tile.color
                            icon: "close"
                            onClicked: tiles.remove(slot.modelData)
                        }
                    }
                }
            }

            // arranging: the hidden tiles to add back, and the way out
            Column {
                visible: root.editing
                width: parent.width
                spacing: Style.gapSm

                MText {
                    width: parent.width
                    text: "Drag a tile to move it, its edge to resize it"
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                    horizontalAlignment: Text.AlignHCenter
                }

                Flow {
                    visible: tiles.hidden.length > 0
                    width: parent.width
                    spacing: Style.gapXs

                    Repeater {
                        model: tiles.hidden

                        MButton {
                            required property string modelData

                            text: tiles.defs[modelData].label
                            icon: "add"
                            variant: "tonal"
                            buttonHeight: 32
                            onClicked: tiles.add(modelData)
                        }
                    }
                }

                Row {
                    anchors.right: parent.right
                    spacing: Style.gapSm

                    MButton {
                        visible: !Config.isDefault("controlCenter.tiles")
                        text: "Reset"
                        icon: "restart_alt"
                        variant: "outlined"
                        onClicked: Config.reset("controlCenter.tiles")
                    }
                    MButton {
                        text: "Done"
                        icon: "check"
                        variant: "filled"
                        onClicked: Ui.controlEditing = false
                    }
                }
            }

            // expandable detail page
            Item {
                width: parent.width
                height: page.item && Ui.controlPage !== "" ? page.item.implicitHeight : 0
                clip: true
                visible: height > 0.5

                Spring on height {
                    kind: "fast"
                }

                Loader {
                    id: page

                    width: parent.width
                    active: Ui.controlPage !== ""
                    sourceComponent: {
                        switch (Ui.controlPage) {
                        case "wifi":
                            return wifiPage;
                        case "bluetooth":
                            return btPage;
                        case "vpn":
                            return vpnPage;
                        case "tailscale":
                            return tailscalePage;
                        case "output":
                        case "input":
                            return audioPage;
                        default:
                            return null;
                        }
                    }
                }
            }

            MediaCard {
                width: parent.width
                visible: Players.active !== null
                artSize: 96
            }
        }
    }

    Component {
        id: wifiPage

        WifiPage {}
    }
    Component {
        id: btPage

        BluetoothPage {}
    }
    Component {
        id: vpnPage

        VpnPage {}
    }
    Component {
        id: tailscalePage

        TailscalePage {}
    }
    Component {
        id: audioPage

        AudioPage {
            inputs: Ui.controlPage === "input"
        }
    }
}
