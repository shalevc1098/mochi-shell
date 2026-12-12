import QtQuick
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.theme
import qs.components

// One-tap buttons: nightlight | theme | powerprofile | screenshot | colorpicker | wallpaper | recognize | osk | ai | settings
//  - nightlight: toggles night light
//  - theme: switches dark / light
//  - powerprofile: cycles power profiles (right click: balanced)
//  - screenshot: area (right click: whole screen, middle click: annotate)
//  - colorpicker: picks a color to the clipboard
//  - wallpaper: opens the wallpaper picker (right click: random wallpaper)
//  - recognize: what's this song? (right click: through the microphone)
//  - osk: shows / hides the on-screen keyboard
//  - ai: opens the AI chat
//  - settings: opens settings
Chip {
    id: root

    tip: ({ nightlight: "Night light", theme: "Dark / light theme", powerprofile: "Power mode", screenshot: "Screenshot an area", colorpicker: "Pick a color", wallpaper: "Wallpapers", recognize: Recognize.busy ? "Listening..." : "What's this song?", osk: "On-screen keyboard", ai: "AI chat", settings: "Settings" })[root.kind] ?? ""

    required property string kind
    readonly property int profile: PowerProfiles.profile
    readonly property bool on: {
        switch (kind) {
        case "nightlight":
            return Tools.nightLight;
        case "powerprofile":
            return profile !== PowerProfile.Balanced;
        case "wallpaper":
        case "ai":
        case "settings":
            return Ui.isOpen(kind, bar.screen?.name);
        case "recognize":
            return Recognize.busy;
        case "osk":
            return Osk.open;
        }
        return false;
    }
    readonly property string icon: {
        switch (kind) {
        case "nightlight":
            return "nightlight";
        case "theme":
            return "contrast";
        case "powerprofile":
            return profile === PowerProfile.PowerSaver ? "eco" : profile === PowerProfile.Performance ? "bolt" : "balance";
        case "screenshot":
            return "screenshot_region";
        case "colorpicker":
            return "colorize";
        case "wallpaper":
            return "wallpaper";
        case "recognize":
            return Recognize.busy ? "hearing" : "graphic_eq";
        case "osk":
            return "keyboard";
        case "ai":
            return "auto_awesome";
        case "settings":
            return "settings";
        }
        return "help";
    }
    readonly property bool shown: kind !== "nightlight" || Tools.canNightLight

    padding: bar.padFor(widgetId, Config.bar.iconPadding, 0)
    available: shown
    active: on
    onClicked: mouse => {
        const right = mouse.button === Qt.RightButton;
        const middle = mouse.button === Qt.MiddleButton;
        switch (kind) {
        case "nightlight":
            Tools.toggleNightLight();
            break;
        case "theme":
            Config.theme.mode = Colors.dark ? "light" : "dark";
            break;
        case "powerprofile":
            if (right) {
                PowerProfiles.profile = PowerProfile.Balanced;
            } else {
                const order = [PowerProfile.PowerSaver, PowerProfile.Balanced];
                if (PowerProfiles.hasPerformanceProfile)
                    order.push(PowerProfile.Performance);
                PowerProfiles.profile = order[(order.indexOf(profile) + 1) % order.length];
            }
            break;
        case "screenshot":
            if (right)
                Tools.screenshotScreen();
            else if (middle)
                Tools.screenshotEdit();
            else
                Tools.screenshotArea();
            break;
        case "colorpicker":
            Tools.pickColor();
            break;
        case "wallpaper":
            if (right)
                Wall.random(Config.wallpaper.perMonitor ? root.bar.screen?.name ?? "" : "");
            else
                bar.toggle("wallpaper", root);
            break;
        case "recognize":
            Recognize.start(right ? "mic" : "");
            break;
        case "osk":
            Osk.toggle(root.bar.screen?.name ?? "");
            break;
        case "ai":
            bar.toggle("ai", root);
            break;
        case "settings":
            bar.toggle("settings", root);
            break;
        }
    }

    Item {
        id: slot

        width: root.vertical ? parent.width : root.bar.iconFor(root.widgetId) + 2
        height: root.vertical ? root.bar.iconFor(root.widgetId) + 2 : root.bar.chipHeight

        Icon {
            anchors.centerIn: parent
            icon: root.icon
            size: root.bar.iconFor(root.widgetId)
            fill: root.on ? 1 : 0
            color: root.on ? Colors.softContent : root.bar.tint(Colors.surfaceVariantContent)
        }
    }
}
