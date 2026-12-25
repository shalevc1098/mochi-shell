pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs.config
import qs.theme

// Your commands on events (automation.hooks: { event: command }). Each runs with
// $MOCHI_EVENT (the event) and $MOCHI_VALUE (what it's about) set. Events:
//   startup, lock, unlock, wallpaper (path), colors (a new palette is on screen),
//   theme (dark / light), battery / plugged (power source), batteryLow (percent),
//   monitorAdded / monitorRemoved (name), workspace (id), dnd (on / off)
Singleton {
    id: root

    readonly property var hooks: Config.automation.hooks ?? ({})
    readonly property var events: ["startup", "lock", "unlock", "wallpaper", "colors", "theme", "battery", "plugged", "batteryLow", "monitorAdded", "monitorRemoved", "workspace", "dnd"]

    function fire(event: string, value: var): void {
        const cmd = hooks[event];
        if (!cmd || !Config.ready)
            return;
        Apps.run(`export MOCHI_EVENT=${Hypr.quoteSh(event)} MOCHI_VALUE=${Hypr.quoteSh(String(value ?? ""))}; ${cmd}`);
    }

    // created on first use (shell.qml touches it at startup). Startup waits for Hyprland's IPC:
    // commands go through it, and before it's up they'd be sent in the wrong syntax.
    readonly property bool canStart: Config.ready && Hypr.rulesReady
    property bool started: false
    onCanStartChanged: if (canStart && !started) {
        started = true;
        fire("startup", "");
    }

    Connections {
        target: Lock

        function onLockedChanged(): void {
            root.fire(Lock.locked ? "lock" : "unlock", "");
        }
    }

    // real changes only: at startup the wallpaper and the colors are read (the colors twice, from
    // the cache and then made again), which ran these on every login
    property string lastWallpaper: ""
    Component.onCompleted: lastWallpaper = Colors.wallpaper // (a binding would follow it)
    property string lastColors: ""
    Connections {
        target: Colors

        function onWallpaperChanged(): void {
            const last = root.lastWallpaper;
            if (!Colors.wallpaper || Colors.wallpaper === last)
                return;
            root.lastWallpaper = Colors.wallpaper;
            if (last)
                root.fire("wallpaper", Colors.wallpaper);
        }
        function onDarkChanged(): void {
            if (root.started)
                root.fire("theme", Colors.dark ? "dark" : "light");
        }
        function onApplied(): void {
            const last = root.lastColors;
            root.lastColors = JSON.stringify(Colors.current); // (the roles themselves are mid-fade here)
            if (last && last !== root.lastColors)
                root.fire("colors", "");
        }
    }

    Connections {
        target: UPower

        function onOnBatteryChanged(): void {
            root.fire(UPower.onBattery ? "battery" : "plugged", Math.round((UPower.displayDevice?.percentage ?? 0) * 100));
        }
    }

    // low battery: once each time it drops under the line (on battery)
    readonly property bool low: UPower.onBattery && (UPower.displayDevice?.isLaptopBattery ?? false) && (UPower.displayDevice?.percentage ?? 1) * 100 < Config.automation.batteryLow
    onLowChanged: if (low)
        fire("batteryLow", Math.round((UPower.displayDevice?.percentage ?? 0) * 100))

    property var screenNames: Quickshell.screens.map(s => s.name)
    Connections {
        target: Quickshell

        function onScreensChanged(): void {
            const now = Quickshell.screens.map(s => s.name);
            for (const n of now)
                if (!root.screenNames.includes(n))
                    root.fire("monitorAdded", n);
            for (const n of root.screenNames)
                if (!now.includes(n))
                    root.fire("monitorRemoved", n);
            root.screenNames = now;
        }
    }

    // real switches only (not the first reading at startup)
    readonly property int workspace: Hyprland.focusedWorkspace?.id ?? 0
    property int lastWorkspace: 0
    onWorkspaceChanged: {
        if (workspace > 0 && lastWorkspace > 0)
            fire("workspace", workspace);
        if (workspace > 0)
            lastWorkspace = workspace;
    }

    readonly property bool dnd: Notifs.dnd
    onDndChanged: if (started)
        fire("dnd", dnd ? "on" : "off")
}
