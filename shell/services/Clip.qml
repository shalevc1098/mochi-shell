pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Clipboard history from cliphist, plus pinned entries of mochi's own (they outlive a wipe and
// a full history: ~/.local/state/mochi-shell/clipboard-pins.json, an image's file next to it).
// Image entries get decoded into a cache so they can be previewed. Choosing one copies it and,
// with clipboard.autoPaste, pastes it into the app you were in (Ctrl+Shift+V in terminals).
Singleton {
    id: root

    property var entries: [] // { id, text, image, width, height, path }
    readonly property string cacheDir: `${Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache"}/mochi-shell/clipboard`
    readonly property string pinDir: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/clipboard-pins`
    // ids whose image is decoded into the cache: previews load only then (no "Cannot open")
    property var decoded: ({})
    // { id ("pin-<time>"), text (all of it), image, width, height, path, pinned: true }
    property var pins: []

    function refresh(): void {
        list.running = true;
    }

    // copy it, and paste it where you were (clipboard.autoPaste)
    function choose(e: var): void {
        copy(e);
        if (Config.clipboard.autoPaste)
            Ui.afterClose(() => pasteTimer.restart());
        else
            Ui.close();
    }

    function copy(e: var): void {
        if (e.pinned) {
            if (e.image)
                Quickshell.execDetached(["sh", "-c", 'wl-copy --type "image/${1##*.}" < "$1"', "sh", e.path]);
            else
                Quickshell.execDetached(["wl-copy", "--", e.text]);
            return;
        }
        Quickshell.execDetached(["sh", "-c", `cliphist decode ${Number(e.id)} | wl-copy`]);
    }

    function remove(e: var): void {
        if (e.pinned) {
            unpin(e);
            return;
        }
        Quickshell.execDetached(["sh", "-c", `cliphist list | grep -a -m1 '^${Number(e.id)}\t' | cliphist delete`]);
        if (e.image)
            Quickshell.execDetached(["rm", "-f", "--", e.path]);
        entries = entries.filter(x => x.id !== e.id);
    }

    function wipe(): void {
        // the pictures decoded for the previews too: they stayed on disk
        Quickshell.execDetached(["sh", "-c", 'cliphist wipe; rm -f -- "$1"/*', "sh", cacheDir]);
        entries = [];
    }

    // --- pins ---
    // the pin a history entry is a copy of. cliphist lists an entry on one line, and a long one cut
    // short with "…": only then is the start of the pin enough
    function pinOf(e: var): var {
        if (!e || e.image)
            return null;
        const line = t => t.replace(/\s+/g, " ").trim();
        const text = line(e.text);
        const start = text.endsWith("…") ? text.slice(0, -1) : "";
        return pins.find(p => {
            if (p.image)
                return false;
            const pin = line(p.text);
            return pin === text || start !== "" && pin.startsWith(start);
        }) ?? null;
    }
    function pinned(e: var): bool {
        return !!e && (e.pinned || pinOf(e) !== null);
    }
    function togglePin(e: var): void {
        if (pinned(e))
            unpin(e.pinned ? e : pinOf(e));
        else
            pin(e);
    }
    function pin(e: var): void {
        if (!e || e.pinned || pinning.running)
            return;
        const id = `pin-${Date.now()}`;
        if (e.image) {
            const ext = e.path.split(".").pop();
            const path = `${pinDir}/${id}.${ext}`;
            pinning.entry = {
                id,
                text: e.text,
                image: true,
                width: e.width,
                height: e.height,
                path,
                pinned: true
            };
            pinning.command = ["sh", "-c", 'mkdir -p "$1" && cliphist decode "$2" > "$3"', "sh", pinDir, String(Number(e.id)), path];
        } else {
            pinning.entry = {
                id,
                text: e.text,
                image: false,
                path: "",
                pinned: true
            };
            pinning.command = ["sh", "-c", 'cliphist decode "$1"', "sh", String(Number(e.id))];
        }
        pinning.running = true;
    }
    function unpin(p: var): void {
        if (!p)
            return;
        if (p.image)
            Quickshell.execDetached(["rm", "-f", p.path]);
        pins = pins.filter(x => x.id !== p.id);
        save();
    }
    function save(): void {
        pinsFile.setText(JSON.stringify(pins.map(p => ({
                    id: p.id,
                    text: p.text,
                    image: p.image,
                    width: p.width ?? 0,
                    height: p.height ?? 0,
                    path: p.path
                })), null, 2));
    }

    Process {
        id: pinning

        property var entry: null

        stdout: StdioCollector {
            id: pinOut
        }
        onExited: code => {
            if (code !== 0 || !entry)
                return;
            const e = Object.assign({}, entry);
            if (!e.image)
                e.text = pinOut.text;
            root.pins = [e, ...root.pins];
            if (e.image) {
                const d = Object.assign({}, root.decoded);
                d[e.id] = true;
                root.decoded = d;
            }
            root.save();
        }
    }

    FileView {
        id: pinsFile

        path: `${root.pinDir}.json`
        printErrors: false
        onLoaded: {
            try {
                const list = JSON.parse(text());
                root.pins = list.map(p => Object.assign({}, p, {
                        pinned: true
                    }));
                const d = Object.assign({}, root.decoded);
                for (const p of root.pins)
                    if (p.image)
                        d[p.id] = true;
                root.decoded = d;
            } catch (e) {}
        }
    }

    // --- paste where you were ---
    Timer {
        id: pasteTimer

        interval: Config.clipboard.pasteDelay
        onTriggered: {
            const t = Hyprland.activeToplevel;
            const app = `${t?.wayland?.appId ?? ""} ${t?.lastIpcObject?.class ?? ""}`.toLowerCase();
            const terminal = Config.clipboard.terminals.some(n => n && app.split(" ").includes(String(n).toLowerCase()));
            const mods = terminal ? "CTRL SHIFT" : "CTRL";
            if (Hypr.lua)
                Hyprland.dispatch(`hl.dsp.send_shortcut({ mods = "${mods}", key = "V" })`);
            else
                Hyprland.dispatch(`sendshortcut ${mods.replace(" ", "_")}, V,`);
        }
    }

    Process {
        id: list

        command: ["cliphist", "list"]
        stdout: StdioCollector {
            id: out

            onStreamFinished: {
                const items = [];
                const kept = []; // every picture still in the history
                for (const line of out.text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab < 0)
                        continue;
                    const id = line.slice(0, tab);
                    const text = line.slice(tab + 1);
                    // a picture copied in a browser is also saved as the HTML around it: the picture
                    // has its own entry
                    if (/^\s*<meta http-equiv=[^>]*>\s*<img\s/i.test(text))
                        continue;
                    const m = text.match(/^\[\[ binary data .* (\w+) (\d+)x(\d+) \]\]$/);
                    if (m)
                        kept.push(Number(id));
                    if (items.length >= Config.clipboard.maxItems)
                        continue;
                    items.push(m ? {
                        id,
                        text: `Image ${m[2]} × ${m[3]}`,
                        image: true,
                        width: Number(m[2]),
                        height: Number(m[3]),
                        path: `${root.cacheDir}/${id}.${m[1]}`
                    } : {
                        id,
                        text: text.trim(),
                        image: false,
                        path: ""
                    });
                }
                root.entries = items;
                const imgs = items.filter(i => i.image).slice(0, 40);
                // pictures that left the history are deleted from the cache on the way
                if (decode.running) {
                    decode.again = true; // (or a picture copied meanwhile got no preview)
                } else {
                    decode.ids = imgs.map(i => i.id);
                    decode.command = ["sh", "-c", `mkdir -p ${Hypr.quoteSh(root.cacheDir)} && cd ${Hypr.quoteSh(root.cacheDir)} || exit; for f in *; do case " ${kept.join(" ")} " in *" \${f%%.*} "*) ;; *) rm -f -- "$f" ;; esac; done; for e in ${imgs.map(i => `${Number(i.id)}:${Hypr.quoteSh(i.path)}`).join(" ")}; do id=\${e%%:*}; f=\${e#*:}; [ -s "$f" ] || cliphist decode "$id" > "$f"; done`];
                    decode.running = true;
                }
            }
        }
    }

    Process {
        id: decode

        property var ids: []
        property bool again: false

        onExited: {
            if (again) {
                again = false;
                Qt.callLater(root.refresh);
            }
            const d = Object.assign({}, root.decoded);
            for (const id of ids)
                d[id] = true;
            root.decoded = d;
        }
    }
}
