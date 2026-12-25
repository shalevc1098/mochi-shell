pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.theme

// Which panel is open, on which monitor, and where it should grow from.
Singleton {
    id: root

    // Startup goes in steps, as every window holds the whole shell for ~40 ms while it opens (Qt
    // makes an OpenGL context for each, and the NVIDIA driver stops the other windows' drawing
    // meanwhile too, so not even an Animator runs smoothly beside it):
    // the bars' and the shared desktop widgets' windows open, with nothing in them yet (`opening`
    // counts the widgets' that haven't drawn), then the bar's islands and the widgets grow in
    // together (`grow`), then comes whatever can wait (`started`): the widgets with a window of
    // their own, the monitors' brightness, the panels made ahead.
    property bool barsUp: false
    property int opening: 0
    property bool grow: false
    property bool started: false

    readonly property bool allOpen: barsUp && opening === 0
    onAllOpenChanged: if (allOpen)
        grow = true
    onGrowChanged: grown.start()

    // (a window on a screen that's off never draws)
    Timer {
        running: root.barsUp && !root.grow
        interval: 500
        onTriggered: root.grow = true
    }

    property var drawnBars: []

    // a monitor's bar drew its first frame: go on once they all have (or soon after the first, as
    // one on a screen that's off never draws)
    function barDrawn(name: string): void {
        if (barsUp || drawnBars.includes(name))
            return;
        drawnBars = [...drawnBars, name];
        if (Quickshell.screens.every(s => drawnBars.includes(s.name) || !Config.barFor(s.name).enabled))
            barsUp = true;
        else
            settle.start();
    }

    Timer {
        id: grown

        interval: Motion.fast
        onTriggered: root.started = true
    }

    Timer {
        id: settle

        interval: 300
        onTriggered: root.barsUp = true
    }

    // The panels made ahead come last: made while the desktop widgets' windows opened, they kept
    // the widgets away. Not while a panel is open either: it stuttered as it grew.
    property bool panelsAhead: false

    Timer {
        running: root.started && !root.panelsAhead && root.panel === ""
        interval: 1000
        onTriggered: root.panelsAhead = true
    }

    // no bar on any monitor, or a hidden one
    Timer {
        running: !root.started
        interval: 5000
        onTriggered: root.barsUp = root.grow = root.started = true
    }

    property string panel: ""
    property string screen: ""
    property rect anchor: Qt.rect(0, 0, 0, 0)
    property bool hasAnchor: false

    // panel-specific state
    property var trayItem: null
    property string launcherPrefix: "" // text the launcher opens with (";" = clipboard); also applied while it's open
    property bool launcherClip: false // the launcher is showing clipboard history
    property string settingsPage: "" // page the settings panel opens on
    property string settingsQuery: "" // a search to show when Settings opens
    property string systemSort: "cpu" // what the system popout sorts processes by
    property string controlPage: "" // "" | wifi | bluetooth | vpn | tailscale | output | input
    property bool controlEditing: false // arranging the control center's tiles
    property string clockPage: "timers" // the clock panel's tab: alarms | timers | stopwatch
    property string notesPage: "todo" // the notes panel's tab: todo | notes
    property bool keepAwake: false

    // Last pointer position seen by a hover-to-select list. Lists only move their selection when
    // the pointer really moved, so a cursor resting over a list that scrolls or refills under it
    // (typing in the launcher, keyboard navigation) never steals the selection.
    property point pointer: Qt.point(-1e9, -1e9)

    function pointerMoved(item: Item, x: real, y: real): bool {
        const p = item.mapToItem(null, x, y);
        const moved = pointer.x > -1e8 && (Math.abs(p.x - pointer.x) > 0.5 || Math.abs(p.y - pointer.y) > 0.5);
        pointer = p;
        return moved;
    }

    // A list is being scrolled with the wheel: a slider or stepper that comes to rest under the
    // pointer leaves the wheel to the list, instead of stopping it there and changing its value.
    readonly property bool scrolling: scrollEnd.running
    function listScrolled(): void {
        scrollEnd.restart();
    }

    Timer {
        id: scrollEnd

        interval: 400
    }

    function focusedScreen(): string {
        return Wm.focusedOutput || Quickshell.screens[0]?.name || "";
    }

    function isOpen(name: string, screenName: string): bool {
        return panel === name && screen === screenName;
    }

    // right before the open panel changes: the panel layers take the keyboard back then, so a
    // text field left focused in a closed panel can't keep getting keys (and saving them), and the
    // new panel can still focus its own field when it opens
    signal changing
    // the open panel was asked for again from another chip: it moves there
    signal retarget

    // panel names that exist (each Popout adds its own): opening anything else (a typo in an IPC
    // call) left an invisible full-screen layer holding the keyboard and eating the next click
    property var known: ({})

    // `from` is the screen-space rect the panel should grow out of (optional).
    function open(name: string, screenName: string, from: var): void {
        if (!known[name])
            return;
        if (name === "tray" && !trayItem?.menu)
            return; // a tray menu needs the app it belongs to
        // a monitor that isn't there: the one you're on
        const s = screenName && Quickshell.screens.some(sc => sc.name === screenName) ? screenName : focusedScreen();
        const hasFrom = from !== undefined && from !== null;
        if (panel === name && screen === s) {
            // already open here: only move it to the chip that asked (one tray icon's menu to
            // another's). Going through `changing` would take the keyboard from the open panel.
            if (hasFrom) {
                hasAnchor = true;
                anchor = from;
                retarget();
            }
            return;
        }
        hasAnchor = hasFrom;
        if (hasFrom)
            anchor = from;
        pointer = Qt.point(-1e9, -1e9);
        // before anything opens: the panel that opens takes the keyboard (in its onOpened), and
        // `changing` sends the keyboard home. Done after, a panel moved to another monitor lost it.
        changing();
        screen = s;
        panel = name;
    }

    // The launcher in clipboard mode. Opened first, then told: an open launcher takes the prefix
    // the moment it's set, so setting it first switched the launcher on the other monitor instead.
    function openClipboard(screenName: string, from: var): void {
        open("launcher", screenName, from);
        launcherPrefix = ";";
    }

    function toggle(name: string, screenName: string, from: var): void {
        const s = screenName || focusedScreen();
        if (panel === name && screen === s)
            close();
        else
            open(name, s, from);
    }

    function close(): void {
        changing();
        panel = "";
    }

    // Panels currently on screen (opening, open or still animating closed), counted by Popout.
    property int activePanels: 0
    property var afterQueue: []

    // Close any panel and run `fn` once it has fully animated away (and the compositor has had a
    // frame to drop it). For things that would otherwise capture or freeze the panel: screenshots,
    // the color picker, locking (a locked screen stops redrawing the shell, so the close animation
    // would only play after unlocking) and suspend.
    function afterClose(fn: var): void {
        close();
        afterQueue = [...afterQueue, fn];
        afterTimer.waited = 0;
        afterTimer.settled = false;
        afterTimer.restart();
    }

    Timer {
        id: afterTimer

        property int waited: 0
        property bool settled: false

        interval: 40
        repeat: true
        onTriggered: {
            waited += interval;
            if (root.activePanels > 0 && waited < 1500)
                return;
            if (!settled) {
                settled = true;
                return;
            }
            stop();
            const queue = root.afterQueue;
            root.afterQueue = [];
            for (const fn of queue)
                fn();
        }
    }
}
