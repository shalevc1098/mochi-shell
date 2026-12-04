pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Emoji and symbols for the launcher's ":" mode (data: assets/emoji.tsv, made by
// scripts/gen-emoji.py). Remembers the ones you pick so they come first.
Singleton {
    id: root

    property var entries: [] // { c: character, n: name, g: group, k: keywords, ... }
    property var recent: [] // characters, most recent first
    readonly property string stateDir: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell`

    readonly property var symbolGroups: ["Arrows", "Math", "Greek", "Currency", "Letterlike", "Super & subscript", "Fractions", "Technical", "Shapes", "Misc symbols", "Dingbats", "Punctuation"]

    // Ranking: exact name > whole words of the name > CLDR keywords ("lol", "smile") > name word
    // prefixes > keyword prefixes > anywhere in the text > the group. Within a tier emoji beat
    // symbols, short names beat long ones, and recent picks come first.
    function search(query: string, limit: int): var {
        const q = query.trim().toLowerCase();
        const words = q.split(/\s+/).filter(w => w);
        const recentSet = new Set(recent);
        if (words.length === 0) {
            const first = recent.map(c => entries.find(e => e.c === c)).filter(e => e);
            return [...first, ...entries.filter(e => !recentSet.has(e.c)).slice(0, limit - first.length)];
        }
        const scored = [];
        for (let i = 0; i < entries.length; i++) {
            const e = entries[i];
            const inName = w => e.w.includes(w);
            const nameStart = w => e.w.some(x => x.startsWith(w));
            const inKeys = w => e.kw.includes(w);
            const keyStart = w => e.kw.some(x => x.startsWith(w));
            // tier (thousands) first; the small adjustments never cross a tier
            let tier;
            if (e.n === q)
                tier = e.symbol ? 6 : 7; // an exact symbol name ("smile") shouldn't beat emoji
            else if (words.every(inName))
                tier = 6;
            else if (words.every(w => inKeys(w) || inName(w)))
                tier = 5;
            else if (words.every(nameStart))
                tier = 4;
            else if (words.every(w => keyStart(w) || nameStart(w)))
                tier = 3;
            else if (words.every(w => e.n.includes(w) || e.k.includes(w)))
                tier = 2;
            else if (words.every(w => e.gl.includes(w)))
                tier = 1;
            else
                continue;
            let s = tier * 1000 - e.n.length * 3 - i / 10000;
            if (!e.symbol)
                s += 40;
            if (recentSet.has(e.c))
                s += 300;
            scored.push({
                e,
                s
            });
        }
        scored.sort((a, b) => b.s - a.s);
        return scored.slice(0, limit).map(r => r.e);
    }

    // touching the singleton creates it, which starts loading the list
    function load(): void {
    }

    function used(c: string): void {
        recent = [c, ...recent.filter(x => x !== c)].slice(0, 24);
        recentFile.setText(JSON.stringify(recent));
    }

    FileView {
        path: `${Quickshell.shellDir}/assets/emoji.tsv`
        printErrors: false
        onLoaded: {
            const out = [];
            for (const line of text().split("\n")) {
                const [c, n, g, k] = line.split("\t");
                if (!c || !n)
                    continue;
                const group = g ?? "";
                out.push({
                    c,
                    n,
                    g: group,
                    gl: group.toLowerCase(),
                    k: k ?? "",
                    w: n.split(/[\s:,\-]+/),
                    kw: (k ?? "").split(" ").filter(x => x),
                    symbol: root.symbolGroups.includes(group)
                });
            }
            root.entries = out;
        }
    }

    FileView {
        id: recentFile

        path: `${root.stateDir}/emoji.json`
        printErrors: false
        onLoaded: {
            try {
                root.recent = JSON.parse(text());
            } catch (e) {}
        }
    }
}
