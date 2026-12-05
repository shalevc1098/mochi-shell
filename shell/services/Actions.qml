pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Things a bar widget's clicks and scrolls can be set to do (bar.widgets.<id>.actions), by id:
// "default" (the widget's own), "none", one of `list`, or "cmd:<shell command>".
// `context` is where it came from: { screen, rect } so panels grow out of the widget.
Singleton {
    id: root

    readonly property var list: [
        { id: "panel:launcher", group: "Open", label: "Launcher", icon: "search" },
        { id: "panel:control", group: "Open", label: "Control center", icon: "tune" },
        { id: "panel:calendar", group: "Open", label: "Calendar", icon: "calendar_month" },
        { id: "panel:clock", group: "Open", label: "Clock", icon: "alarm" },
        { id: "panel:media", group: "Open", label: "Media", icon: "music_note" },
        { id: "panel:notifications", group: "Open", label: "Notifications", icon: "notifications" },
        { id: "panel:notes", group: "Open", label: "Notes", icon: "sticky_note_2" },
        { id: "panel:ai", group: "Open", label: "AI chat", icon: "auto_awesome" },
        { id: "panel:system", group: "Open", label: "System monitor", icon: "monitoring" },
        { id: "panel:screentime", group: "Open", label: "Screen time", icon: "hourglass_bottom" },
        { id: "switcher:next", group: "Open", label: "Window switcher", icon: "tab" },
        { id: "panel:wallpaper", group: "Open", label: "Wallpapers", icon: "wallpaper" },
        { id: "panel:overview", group: "Open", label: "Overview", icon: "overview_key" },
        { id: "panel:keybinds", group: "Open", label: "Keybinds", icon: "keyboard" },
        { id: "panel:layouts", group: "Open", label: "Keyboard layouts", icon: "language" },
        { id: "panel:session", group: "Open", label: "Power menu", icon: "power_settings_new" },
        { id: "panel:settings", group: "Open", label: "Settings", icon: "settings" },
        { id: "toggle:dnd", group: "Toggle", label: "Do not disturb", icon: "do_not_disturb_on" },
        { id: "toggle:keepawake", group: "Toggle", label: "Keep awake", icon: "coffee" },
        { id: "toggle:nightlight", group: "Toggle", label: "Night light", icon: "nightlight" },
        { id: "toggle:theme", group: "Toggle", label: "Dark / light theme", icon: "dark_mode" },
        { id: "toggle:mute", group: "Toggle", label: "Mute", icon: "volume_off" },
        { id: "toggle:micmute", group: "Toggle", label: "Mute microphone", icon: "mic_off" },
        { id: "toggle:osk", group: "Toggle", label: "On-screen keyboard", icon: "keyboard" },
        { id: "media:playpause", group: "Media", label: "Play / pause", icon: "play_pause" },
        { id: "media:next", group: "Media", label: "Next track", icon: "skip_next" },
        { id: "media:previous", group: "Media", label: "Previous track", icon: "skip_previous" },
        { id: "media:recognize", group: "Media", label: "What's this song?", icon: "graphic_eq" },
        { id: "volume:up", group: "Adjust", label: "Volume up", icon: "volume_up" },
        { id: "volume:down", group: "Adjust", label: "Volume down", icon: "volume_down" },
        { id: "brightness:up", group: "Adjust", label: "Brightness up", icon: "brightness_high" },
        { id: "brightness:down", group: "Adjust", label: "Brightness down", icon: "brightness_low" },
        { id: "workspace:next", group: "Adjust", label: "Next workspace", icon: "arrow_forward" },
        { id: "workspace:previous", group: "Adjust", label: "Previous workspace", icon: "arrow_back" },
        { id: "tool:screenshot", group: "Tools", label: "Screenshot an area", icon: "screenshot_region" },
        { id: "tool:screen", group: "Tools", label: "Screenshot the screen", icon: "screenshot_monitor" },
        { id: "tool:colorpicker", group: "Tools", label: "Pick a color", icon: "colorize" },
        { id: "tool:ocr", group: "Tools", label: "Text from the screen", icon: "document_scanner" },
        { id: "tool:record", group: "Tools", label: "Record the screen", icon: "screen_record" },
        { id: "replay:save", group: "Tools", label: "Save a replay", icon: "replay" },
        { id: "replay:toggle", group: "Toggle", label: "Replay buffer", icon: "history" },
        { id: "session:lock", group: "Tools", label: "Lock", icon: "lock" }
    ]

    function find(id: string): var {
        return list.find(a => a.id === id) ?? null;
    }

    // a short description of a configured action, for Settings
    function describe(id: string): string {
        if (!id || id === "default")
            return "Default";
        if (id === "none")
            return "Nothing";
        if (id.startsWith("cmd:"))
            return `Run: ${id.slice(4)}`;
        return find(id)?.label ?? id;
    }

    // what a widget's own setting says for one of its buttons: an action id, or "" for default
    function forWidget(widgetId: string, trigger: string): string {
        const a = Config.bar.widgets?.[widgetId]?.actions?.[trigger] ?? "";
        return a === "default" ? "" : a;
    }

    function run(id: string, context: var): void {
        const screen = context?.screen ?? "";
        const rect = context?.rect;
        if (!id || id === "default" || id === "none")
            return;
        if (id.startsWith("cmd:")) {
            Apps.run(id.slice(4));
            return;
        }
        const [kind, what] = id.split(":");
        switch (kind) {
        case "panel":
            Ui.toggle(what, screen, rect);
            return;
        case "toggle":
            switch (what) {
            case "dnd":
                Notifs.toggleDnd();
                return;
            case "keepawake":
                Ui.keepAwake = !Ui.keepAwake;
                return;
            case "nightlight":
                Tools.toggleNightLight();
                return;
            case "theme":
                Config.theme.mode = Config.theme.mode === "light" ? "dark" : "light";
                return;
            case "mute":
                Audio.toggleMute();
                return;
            case "micmute":
                Audio.toggleMicMute();
                return;
            case "osk":
                Osk.toggle(screen);
                return;
            }
            return;
        case "media":
            if (what === "recognize") {
                Recognize.start("");
                return;
            }
            if (!Players.active)
                return;
            if (what === "playpause")
                Players.active.togglePlaying();
            else if (what === "next")
                Players.active.next();
            else if (what === "previous")
                Players.active.previous();
            return;
        case "volume":
            Audio.step(what === "up" ? 1 : -1);
            return;
        case "brightness":
            Brightness.step(what === "up" ? 1 : -1, screen);
            return;
        case "workspace":
            Hypr.focusWorkspace(what === "next" ? "r+1" : "r-1");
            return;
        case "tool":
            switch (what) {
            case "screenshot":
                Tools.screenshotArea();
                return;
            case "screen":
                Tools.screenshotScreen();
                return;
            case "colorpicker":
                Tools.pickColor();
                return;
            case "ocr":
                Snip.start("text");
                return;
            case "record":
                Tools.toggleRecording("");
                return;
            }
            return;
        case "session":
            if (what === "lock")
                Session.lock();
            return;
        case "switcher":
            Switcher.next();
            return;
        case "replay":
            if (what === "save")
                Replay.save();
            else
                Replay.toggle();
            return;
        }
        console.warn(`[mochi] unknown action "${id}"`);
    }
}
