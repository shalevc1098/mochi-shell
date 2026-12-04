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

    readonly property bool atTop: Config.bar.position !== "bottom"
    readonly property string style: Config.bar.style
    readonly property real margin: style === "solid" ? 0 : Config.bar.margin
    readonly property real barHeight: Config.bar.height
    readonly property real zone: barHeight + margin
    readonly property real chipHeight: Math.max(16, barHeight - Config.bar.chipInset * 2)

    // shared look, read by islands and modules
    readonly property color background: Colors.alpha(Colors.role(Config.bar.background, Colors.panel), Config.bar.opacity)
    readonly property color borderColor: Colors.role(Config.bar.border.color, Colors.outlineVariant)
    readonly property real iconSize: Config.bar.iconSize
    readonly property real textSize: Math.round(Style.textMd * Config.bar.fontScale)
    readonly property real textSmall: Math.round(Style.textSm * Config.bar.fontScale)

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
    anchors.left: parent.left
    anchors.right: parent.right
    y: atTop ? 0 : parent.height - zone
    height: zone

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
        case "visualizer":
            return visualizerC;
        case "nightlight":
        case "theme":
        case "powerprofile":
        case "screenshot":
        case "colorpicker":
        case "wallpaper":
        case "settings":
            return quickC;
        case "spacer":
        case "separator":
            return spacerC;
        default:
            if (name.startsWith("custom:"))
                return customC;
            console.warn(`[mochi] unknown bar module "${name}"`);
            return null;
        }
    }

    Shadow {
        target: bg
        visible: root.style !== "islands" && Config.bar.shadow.enabled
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
        x: root.margin
        y: root.atTop ? root.margin : 0
        width: parent.width - root.margin * 2
        height: root.barHeight
        radius: root.style === "floating" ? root.radiusFor(height) : 0
        color: root.background
        border.width: Config.bar.border.width
        border.color: root.borderColor
    }

    Item {
        id: lane

        x: root.margin + (root.style === "islands" ? 0 : Config.bar.padding)
        y: root.atTop ? root.margin : 0
        width: parent.width - x * 2
        height: root.barHeight

        Island {
            bar: root
            modules: Config.bar.left
            anchors.left: parent.left
        }

        Island {
            bar: root
            modules: Config.bar.center
            anchors.horizontalCenter: parent.horizontalCenter
        }

        Island {
            bar: root
            modules: Config.bar.right
            anchors.right: parent.right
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
}
