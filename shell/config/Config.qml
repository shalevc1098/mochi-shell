pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// User settings, stored as JSON at ~/.config/mochi-shell/config.json.
// The file is created with every default on first run, hot-reloads when edited by hand,
// and is written back (debounced) whenever something in the shell changes a value.
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/mochi-shell`
    readonly property string path: `${dir}/config.json`

    // True once the file was read (or created), so services can wait before acting.
    property bool ready: false
    // config.json has a syntax error: shown as a notification, and nothing is saved meanwhile
    property bool broken: false
    property int emptyRetries: 0

    property alias appearance: adapter.appearance
    property alias theme: adapter.theme
    property alias animation: adapter.animation
    property alias bar: adapter.bar
    property alias clock: adapter.clock
    property alias launcher: adapter.launcher
    property alias notifications: adapter.notifications
    property alias osd: adapter.osd
    property alias audio: adapter.audio
    property alias session: adapter.session
    property alias wallpaper: adapter.wallpaper
    property alias weather: adapter.weather
    property alias tools: adapter.tools
    property alias nightLight: adapter.nightLight
    property alias brightness: adapter.brightness
    property alias dock: adapter.dock
    property alias vpn: adapter.vpn
    property alias desktop: adapter.desktop
    property alias idle: adapter.idle
    property alias calendar: adapter.calendar
    property alias displays: adapter.displays
    property alias polkit: adapter.polkit

    function save(): void {
        saveTimer.restart();
    }

    // --- reset support: settings are addressed by dotted paths like "bar.shadow.blur" ---
    function lookup(obj: var, path: string): var {
        return path ? path.split(".").reduce((o, k) => o?.[k], obj) : obj;
    }
    function plain(v: var): var {
        return v !== null && typeof v === "object" && v.length !== undefined ? Array.from(v) : v;
    }
    function get(path: string): var {
        return plain(lookup(adapter, path));
    }
    function defaultOf(path: string): var {
        return plain(lookup(defaults, path));
    }
    function isDefault(path: string): bool {
        return JSON.stringify(get(path)) === JSON.stringify(defaultOf(path));
    }
    function anyChanged(paths: var): bool {
        return paths.some(p => !isDefault(p));
    }
    function reset(path: string): void {
        const parts = path.split(".");
        const key = parts.pop();
        const target = lookup(adapter, parts.join("."));
        const d = defaultOf(path);
        if (target)
            target[key] = Array.isArray(d) ? d.slice() : d;
    }
    // A page or section reset can be taken back for a little while ("Undo reset" in Settings):
    // one click otherwise wiped a whole page, desktop widgets included.
    property var undoValues: null // path -> value from before the last resetMany

    function resetMany(paths: var): void {
        const before = {};
        for (const p of paths)
            if (!isDefault(p))
                before[p] = JSON.parse(JSON.stringify(get(p) ?? null));
        undoValues = Object.keys(before).length ? before : null;
        if (undoValues)
            undoTimer.restart();
        for (const p of paths)
            reset(p);
    }
    function undoReset(): void {
        const before = undoValues;
        undoValues = null;
        for (const p in before) {
            const parts = p.split(".");
            const key = parts.pop();
            const target = lookup(adapter, parts.join("."));
            if (target)
                target[key] = before[p];
        }
    }

    Timer {
        id: undoTimer

        interval: 10000
        onTriggered: root.undoValues = null
    }
    // Writes the pristine defaults to a fresh file, then copies it over config.json. The file has
    // no path the rest of the time: reading one back made an old file's values the "defaults",
    // so after a default changed in Schema the reset arrows and "Reset everything" used the stale one.
    function resetEverything(): void {
        defaultsFile.path = `${root.dir}/.defaults-${Date.now()}.json`;
        defaultsFile.writeAdapter();
    }

    FileView {
        id: file

        path: root.path
        watchChanges: true
        printErrors: false

        // editors often truncate, then write (or write a temp file and rename it); wait for the
        // write to settle so a half-written file doesn't swallow the change
        onFileChanged: reloadTimer.restart()
        onLoaded: {
            // A file that doesn't parse (a typo while editing it by hand) loads only partly, the
            // rest left at defaults. Saving that wrote the defaults over the whole file: one
            // setting change wiped the bar layout, widgets and dock pins. Nothing is saved until it
            // parses again.
            // Empty: most likely caught between an editor's truncate and its write. Look again a
            // few times before calling it broken (that flashed "has an error", then "fixed").
            if (text().trim() === "" && root.emptyRetries < 5) {
                root.emptyRetries++;
                reloadTimer.restart();
                return;
            }
            root.emptyRetries = 0;
            try {
                JSON.parse(text());
                root.broken = false;
            } catch (e) {
                root.broken = true;
            }
            root.ready = true;
        }
        onAdapterUpdated: root.save()
        onLoadFailed: err => {
            if (err === FileViewError.FileNotFound)
                mkdir.running = true;
            else {
                console.warn(`[mochi] couldn't read ${root.path}: ${FileViewError.toString(err)}, using defaults`);
                root.ready = true;
            }
        }

        Schema {
            id: adapter
        }
    }

    // Pristine defaults, straight from Schema (see resetEverything).
    FileView {
        id: defaultsFile

        path: ""
        printErrors: false
        onSaved: restore.running = true

        Schema {
            id: defaults
        }
    }

    Process {
        id: restore

        command: ["sh", "-c", 'cp "$1" "$2"; rm -f "$1"', "sh", defaultsFile.path, root.path]
        onExited: defaultsFile.path = ""
    }

    Timer {
        id: reloadTimer

        interval: 150
        onTriggered: file.reload()
    }

    Timer {
        id: saveTimer

        interval: 400
        onTriggered: if (!root.broken)
            file.writeAdapter()
    }

    Process {
        id: mkdir

        command: ["mkdir", "-p", root.dir]
        onExited: {
            file.writeAdapter();
            root.ready = true;
        }
    }
}
