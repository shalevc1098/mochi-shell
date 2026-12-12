pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// The bar fills its own small layer-shell window. Panels live in a separate overlay window that
// shares the screen's coordinate space, so they can grow straight out of the chip that opened them.
// Layout: three sections (left / center / right) filled with modules named in the config.
Item {
    id: root

    required property ShellScreen screen

    // this monitor's bar settings (bar.monitors over the shared ones)
    readonly property var cfg: Config.barFor(screen?.name ?? "")
    // which screen edge: top | bottom | left | right (left and right bars run down the side)
    readonly property string side: ["bottom", "left", "right"].includes(cfg.position) ? cfg.position : "top"
    readonly property bool vertical: side === "left" || side === "right"
    readonly property bool atTop: side === "top"
    // tooltips show on the screen's side of a module
    readonly property string tooltipSide: ({
            top: "below",
            bottom: "above",
            left: "right",
            right: "left"
        })[side]
    readonly property string style: cfg.style
    readonly property real margin: style === "solid" ? 0 : cfg.margin
    readonly property real barHeight: cfg.height
    readonly property real zone: barHeight + margin
    readonly property real chipHeight: Math.max(16, barHeight - Config.bar.chipInset * 2)

    // shared look, read by islands and modules
    readonly property color background: Colors.alpha(Colors.role(Config.bar.background, Colors.panel), Config.bar.opacity)
    // separate pills (bar.pills): their own color, else the bar's islands on an islands bar and
    // a step lighter than the bar on the others
    readonly property color pillBase: Config.bar.pillColor ? Colors.role(Config.bar.pillColor, Colors.field) : style === "islands" ? background : Colors.field
    readonly property color pillBackground: Colors.alpha(pillBase, pillBase.a * Config.bar.pillOpacity)
    readonly property color borderColor: Colors.role(Config.bar.border.color, Colors.outlineVariant)
    readonly property real iconSize: Config.bar.iconSize
    readonly property real textSize: Math.round(Style.textMd * Config.bar.fontScale)
    readonly property real textSmall: Math.round(Style.textSm * Config.bar.fontScale)

    // a widget's own option (bar.widgets.<id>.<key>), or the fallback
    function opt(widgetId: string, key: string, fallback: var): var {
        const v = Config.bar.widgets?.[widgetId]?.[key];
        return v === undefined || v === "" ? fallback : v;
    }

    // a widget's own size and spacing (bar.widgets.<id>), else the bar's settings
    // `offset`: how this module's own default differs from the shared value (a widget's own
    // setting is used as it is)
    function padFor(widgetId: string, px: real, offset: real): real {
        return Number(opt(widgetId, "padding", Math.max(0, Style.space(px) + (offset || 0))));
    }
    function gapFor(widgetId: string, px: real, offset: real): real {
        return Number(opt(widgetId, "gap", Math.max(0, Style.space(px) + (offset || 0))));
    }
    // an icon's resting color: bar.iconColor tints them all (as DMS's widget icon color does);
    // warnings and "on" states keep their own colors
    function tint(neutral: color): color {
        return Colors.role(Config.bar.iconColor, neutral);
    }

    function iconFor(widgetId: string): real {
        return Number(opt(widgetId, "iconSize", iconSize));
    }
    function textFor(widgetId: string, size: real): real {
        return Math.round(size * Number(opt(widgetId, "textScale", 1)));
    }

    function radiusFor(h: real): real {
        return Config.bar.radius < 0 ? h / 2 : Math.min(h / 2, Config.bar.radius * Style.roundScale);
    }

    // Rect of a bar item relative to the bar's reserved strip. The panel overlay sits right
    // next to that strip (it respects reserved space), so Popout converts it to its own space.
    function rectOf(item: Item): rect {
        const p = item.mapToItem(root, 0, 0);
        return Qt.rect(p.x, p.y, item.width, item.height);
    }

    function toggle(panel: string, item: Item): void {
        Ui.toggle(panel, screen.name, item ? rectOf(item) : undefined);
    }

    // open the control center on a page (or close it when that page is already showing)
    function openControl(page: string, item: Item): void {
        if (Ui.isOpen("control", screen.name) && Ui.controlPage === page) {
            Ui.close();
            return;
        }
        if (!Ui.isOpen("control", screen.name))
            toggle("control", item);
        Ui.controlPage = page;
    }

    // the window has extra shadow room on the screen-facing side; the bar sits at the edge
    x: side === "right" ? parent.width - zone : 0
    y: side === "bottom" ? parent.height - zone : 0
    width: vertical ? zone : parent.width
    height: vertical ? parent.height : zone

    function component(name: string): Component {
        switch (name) {
        case "launcher":
            return launcherC;
        case "workspaces":
            return workspacesC;
        case "window":
            return windowC;
        case "clock":
            return clockC;
        case "media":
            return mediaC;
        case "tray":
            return trayC;
        case "status":
            return statusC;
        case "power":
            return powerC;
        case "system":
            return systemC;
        case "keyboard":
            return keyboardC;
        case "clipboard":
            return clipboardC;
        case "caffeine":
            return caffeineC;
        case "weather":
            return weatherC;
        case "privacy":
            return privacyC;
        case "avatar":
            return avatarC;
        case "cpu":
        case "memory":
        case "gpu":
        case "temperature":
        case "disk":
            return statC;
        case "taskbar":
            return taskbarC;
        case "netspeed":
            return netSpeedC;
        case "volume":
            return volumeC;
        case "brightness":
            return brightnessC;
        case "bluetooth":
            return bluetoothC;
        case "notifications":
            return notificationsC;
        case "notes":
            return notesC;
        case "lockkeys":
            return lockKeysC;
        case "battery":
            return batteryC;
        case "vpn":
            return vpnC;
        case "submap":
            return submapC;
        case "lyrics":
            return lyricsC;
        case "visualizer":
            return visualizerC;
        case "screentime":
            return screenTimeC;
        case "nightlight":
        case "theme":
        case "powerprofile":
        case "screenshot":
        case "colorpicker":
        case "wallpaper":
        case "recognize":
        case "osk":
        case "ai":
        case "settings":
            return quickC;
        case "spacer":
        case "separator":
            return spacerC;
        default:
            if (name.startsWith("custom:"))
                return customC;
            if (name.startsWith("plugin:"))
                return pluginC;
            console.warn(`[mochi] unknown bar module "${name}"`);
            return null;
        }
    }

    Shadow {
        target: bg
        // (none under a see-through bar: a shadow around nothing)
        visible: root.style !== "islands" && Config.bar.shadow.enabled && root.background.a > 0
        radius: bg.radius
        blur: Config.bar.shadow.blur
        spread: Config.bar.shadow.spread
        offsetY: Config.bar.shadow.offsetY
        strength: Config.bar.shadow.opacity
        cutout: root.background.a < 0.999
    }

    Rectangle {
        id: bg

        visible: root.style !== "islands"
        x: root.side === "right" ? 0 : root.margin
        y: root.side === "bottom" ? 0 : root.margin
        width: root.vertical ? root.barHeight : parent.width - root.margin * 2
        height: root.vertical ? parent.height - root.margin * 2 : root.barHeight
        radius: root.style === "floating" ? root.radiusFor(height) : 0
        color: root.background
        border.width: Config.bar.border.width
        border.color: root.borderColor
    }

    // along the bar: left / center / right sections (top / middle / bottom on a side bar)
    Item {
        id: lane

        readonly property real inset: root.style === "islands" ? 0 : Config.bar.padding

        x: root.vertical ? (root.side === "right" ? 0 : root.margin) : root.margin + inset
        y: root.vertical ? root.margin + inset : (root.side === "bottom" ? 0 : root.margin)
        width: root.vertical ? root.barHeight : parent.width - x * 2
        height: root.vertical ? parent.height - y * 2 : root.barHeight

        // Room along the bar: the first and last sections get theirs first; the middle one
        // gets what's left between them and moves off center as far as it must to stay clear of
        // them. A section that still doesn't fit scrolls (Island).
        readonly property real length: root.vertical ? height : width
        readonly property real gap: Style.gapSm
        readonly property real startRoom: startIsland.hasContent ? Math.min(startIsland.fit, length) : 0
        readonly property real endRoom: endIsland.hasContent ? Math.min(endIsland.fit, Math.max(0, length - (startRoom > 0 ? startRoom + gap : 0))) : 0
        readonly property real startEdge: startIsland.visible ? (root.vertical ? startIsland.height : startIsland.width) + gap : 0
        readonly property real endEdge: endIsland.visible ? (root.vertical ? endIsland.height : endIsland.width) + gap : 0

        Island {
            id: startIsland

            bar: root
            modules: root.cfg.left
            maxLength: lane.length
            x: 0
            y: 0
        }

        Island {
            id: middleIsland

            readonly property real along: root.vertical ? height : width
            // centered (whole pixels, as anchoring to the middle gave: anchors.alignWhenCentered),
            // pushed off center only by a neighbour that would touch it
            readonly property real pos: Math.max(lane.startEdge, Math.min(lane.length - lane.endEdge - along, Math.round((lane.length - along) / 2)))

            bar: root
            modules: root.cfg.center
            maxLength: Math.max(0, lane.length - (lane.startRoom > 0 ? lane.startRoom + lane.gap : 0) - (lane.endRoom > 0 ? lane.endRoom + lane.gap : 0))
            x: root.vertical ? 0 : pos
            y: root.vertical ? pos : 0
        }

        Island {
            id: endIsland

            bar: root
            modules: root.cfg.right
            maxLength: Math.max(0, lane.length - (lane.startRoom > 0 ? lane.startRoom + lane.gap : 0))
            x: root.vertical ? 0 : lane.width - width
            y: root.vertical ? lane.height - height : 0
        }
    }

    Component {
        id: launcherC

        LauncherButton {
            bar: root
        }
    }
    Component {
        id: workspacesC

        Workspaces {
            bar: root
        }
    }
    Component {
        id: windowC

        ActiveWindow {
            bar: root
        }
    }
    Component {
        id: clockC

        Clock {
            bar: root
        }
    }
    Component {
        id: mediaC

        Media {
            bar: root
        }
    }
    Component {
        id: trayC

        Tray {
            bar: root
        }
    }
    Component {
        id: statusC

        Status {
            bar: root
        }
    }
    Component {
        id: powerC

        Power {
            bar: root
        }
    }
    Component {
        id: systemC

        System {
            bar: root
        }
    }
    Component {
        id: keyboardC

        KeyboardLayout {
            bar: root
        }
    }
    Component {
        id: clipboardC

        ClipboardButton {
            bar: root
        }
    }
    Component {
        id: caffeineC

        Caffeine {
            bar: root
        }
    }
    Component {
        id: weatherC

        WeatherChip {
            bar: root
        }
    }
    Component {
        id: privacyC

        PrivacyChip {
            bar: root
        }
    }
    Component {
        id: avatarC

        AvatarChip {
            bar: root
        }
    }
    Component {
        id: statC

        StatChip {
            bar: root
            stat: parent?.moduleName ?? "cpu"
        }
    }
    Component {
        id: taskbarC

        Taskbar {
            bar: root
        }
    }
    Component {
        id: netSpeedC

        NetSpeed {
            bar: root
        }
    }
    Component {
        id: volumeC

        VolumeChip {
            bar: root
        }
    }
    Component {
        id: brightnessC

        BrightnessChip {
            bar: root
        }
    }
    Component {
        id: bluetoothC

        BluetoothChip {
            bar: root
        }
    }
    Component {
        id: notificationsC

        NotificationsChip {
            bar: root
        }
    }
    Component {
        id: notesC

        NotesChip {
            bar: root
        }
    }
    Component {
        id: lockKeysC

        LockKeysChip {
            bar: root
        }
    }
    Component {
        id: batteryC

        Battery {
            bar: root
        }
    }
    Component {
        id: visualizerC

        VisualizerChip {
            bar: root
        }
    }
    Component {
        id: screenTimeC

        ScreenTimeChip {
            bar: root
        }
    }
    Component {
        id: pluginC

        PluginWidget {
            bar: root
            pluginId: (parent?.moduleName ?? "").slice(7)
        }
    }
    Component {
        id: quickC

        QuickButton {
            bar: root
            kind: parent?.moduleName ?? "settings"
        }
    }
    Component {
        id: spacerC

        Spacer {
            bar: root
            kind: parent?.moduleName ?? "spacer"
        }
    }
    Component {
        id: customC

        CustomModule {
            bar: root
            index: Number((parent?.moduleName ?? "custom:0").split(":")[1]) || 0
        }
    }
    Component {
        id: vpnC

        VpnChip {
            bar: root
        }
    }

    Component {
        id: lyricsC

        LyricsChip {
            bar: root
        }
    }

    Component {
        id: submapC

        SubmapChip {
            bar: root
        }
    }
}
