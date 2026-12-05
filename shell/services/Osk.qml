pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// The on-screen keyboard (modules/osk): whether it's up and on which screen, its modifiers, and
// the keys it sends. Keys go out through wtype (Wayland's virtual keyboard), to whatever has the
// keyboard; the keyboard window itself never takes it. One wtype runs at a time so keys land in
// order: keys tapped meanwhile wait and go out together in the next run.
Singleton {
    id: root

    property bool open: false
    property string screen: ""
    // each modifier: "" off, "once" for the next key, "lock" until tapped again
    property var mods: ({
            shift: "",
            ctrl: "",
            alt: "",
            logo: ""
        })
    property bool caps: false // letters only, kept here: a real Caps Lock would stay on when the keyboard goes
    readonly property bool shift: mods.shift !== ""
    property bool missing: false // no wtype: said once

    property var queue: []

    readonly property real margin: Style.gapSm
    // the strip it takes at the bottom of its screen (panels keep their clicks out of it)
    readonly property real space: Config.osk.height + margin * 2

    function show(screenName: string): void {
        screen = screenName || Hyprland.focusedMonitor?.name || "";
        open = true;
        if (!checked) {
            checked = true;
            probe.running = true;
        }
    }

    function hide(): void {
        open = false;
        mods = {
            shift: "",
            ctrl: "",
            alt: "",
            logo: ""
        };
        caps = false;
    }

    function toggle(screenName: string): void {
        if (open)
            hide();
        else
            show(screenName);
    }

    // tap: for the next key; tap again: stays on; a third tap lets go
    function tapMod(m: string): void {
        const next = Object.assign({}, mods);
        next[m] = mods[m] === "" ? "once" : mods[m] === "once" ? "lock" : "";
        mods = next;
    }

    readonly property var names: ({
            " ": "space",
            "-": "minus",
            "=": "equal",
            "[": "bracketleft",
            "]": "bracketright",
            "\\": "backslash",
            ";": "semicolon",
            "'": "apostrophe",
            ",": "comma",
            ".": "period",
            "/": "slash",
            "`": "grave",
            "!": "exclam",
            "@": "at",
            "#": "numbersign",
            "$": "dollar",
            "%": "percent",
            "^": "asciicircum",
            "&": "ampersand",
            "*": "asterisk",
            "(": "parenleft",
            ")": "parenright",
            "_": "underscore",
            "+": "plus",
            "{": "braceleft",
            "}": "braceright",
            "|": "bar",
            ":": "colon",
            "\"": "quotedbl",
            "<": "less",
            ">": "greater",
            "?": "question",
            "~": "asciitilde"
        })

    function sym(ch: string): string {
        return names[ch] ?? ch;
    }

    // what a character key shows (and types) right now
    function label(k: string, s: string): string {
        if (/^[a-z]$/.test(k))
            return shift !== caps ? k.toUpperCase() : k;
        return shift && s ? s : k;
    }

    // k: the character (or s, its shifted one), or sym: a key by name (Return, Left...)
    function press(k: string, s: string, keyName: string): void {
        const held = ["ctrl", "alt", "logo"].filter(m => mods[m] !== "");
        let on = [];
        let key = "";
        if (k && held.length === 0) {
            // plain typing: the character itself (a capital, not shift + the letter)
            key = sym(label(k, s));
        } else {
            // a shortcut (ctrl + c) or a named key (shift + arrows selects): the modifiers held
            on = (shift ? ["shift"] : []).concat(held);
            key = k ? sym(k) : keyName;
        }
        send([].concat(...on.map(m => ["-M", m]), ["-k", key], ...on.slice().reverse().map(m => ["-m", m])));
        // modifiers tapped once are used up
        if (Object.keys(mods).some(m => mods[m] === "once")) {
            const next = {};
            for (const m of Object.keys(mods))
                next[m] = mods[m] === "lock" ? "lock" : "";
            mods = next;
        }
    }

    function send(args: var): void {
        queue = queue.concat(args);
        if (!typer.running)
            flush();
    }

    function flush(): void {
        if (queue.length === 0)
            return;
        // set right where it starts (a bound command can still hold the old value)
        typer.command = ["wtype"].concat(queue);
        queue = [];
        typer.running = true;
    }

    Process {
        id: typer

        onExited: root.flush()
    }

    property bool checked: false

    Process {
        id: probe

        command: ["sh", "-c", "command -v wtype"]
        onExited: code => {
            root.missing = code !== 0;
            if (root.missing)
                Notifs.notify("mochi-shell", "symbol:keyboard_off", "The on-screen keyboard can't type", "It sends keys with wtype, which isn't installed.");
        }
    }
}
