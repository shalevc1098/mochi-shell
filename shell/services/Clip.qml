pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history from cliphist. Image entries get decoded into a cache so they can be previewed.
Singleton {
    id: root

    property var entries: [] // { id, text, image, width, height, path }
    readonly property string cacheDir: `${Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache"}/mochi-shell/clipboard`
    // ids whose image is decoded into the cache: previews load only then (no "Cannot open")
    property var decoded: ({})

    function refresh(): void {
        list.running = true;
    }

    function copy(e: var): void {
        Quickshell.execDetached(["sh", "-c", `cliphist decode ${Number(e.id)} | wl-copy`]);
    }

    function remove(e: var): void {
        Quickshell.execDetached(["sh", "-c", `cliphist list | grep -m1 '^${Number(e.id)}\t' | cliphist delete`]);
        entries = entries.filter(x => x.id !== e.id);
    }

    function wipe(): void {
        Quickshell.execDetached(["cliphist", "wipe"]);
        entries = [];
    }

    Process {
        id: list

        command: ["cliphist", "list"]
        stdout: StdioCollector {
            id: out

            onStreamFinished: {
                const items = [];
                for (const line of out.text.split("\n")) {
                    const tab = line.indexOf("\t");
                    if (tab < 0)
                        continue;
                    const id = line.slice(0, tab);
                    const text = line.slice(tab + 1);
                    const m = text.match(/^\[\[ binary data .* (\w+) (\d+)x(\d+) \]\]$/);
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
                    if (items.length >= 200)
                        break;
                }
                root.entries = items;
                const imgs = items.filter(i => i.image).slice(0, 40);
                if (imgs.length > 0) {
                    decode.ids = imgs.map(i => i.id);
                    decode.command = ["sh", "-c", `mkdir -p ${Hypr.quoteSh(root.cacheDir)} && for e in ${imgs.map(i => `${Number(i.id)}:${Hypr.quoteSh(i.path)}`).join(" ")}; do id=\${e%%:*}; f=\${e#*:}; [ -s "$f" ] || cliphist decode "$id" > "$f"; done`];
                    decode.running = true;
                }
            }
        }
    }

    Process {
        id: decode

        property var ids: []

        onExited: {
            const d = Object.assign({}, root.decoded);
            for (const id of ids)
                d[id] = true;
            root.decoded = d;
        }
    }
}
