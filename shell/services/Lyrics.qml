pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Lyrics for the song playing (Players.active), from lrclib.net, timed to the music when the
// site has them synced. Looked up only while something shows them (`watchers`: the media panel,
// the lyrics bar module) and kept in ~/.cache/mochi-shell/lyrics, so a song is asked for once.
Singleton {
    id: root

    readonly property var player: Players.active
    readonly property string title: clean(player?.trackTitle ?? "")
    readonly property string artist: (player?.trackArtist ?? "").replace(/ - Topic$/, "")
    readonly property real length: player?.length ?? 0
    readonly property string key: title ? `${artist.toLowerCase()}|${title.toLowerCase()}` : ""

    // things on screen that show lyrics right now (each adds 1 while it does)
    property int watchers: 0
    readonly property bool wanted: Config.lyrics.enabled && watchers > 0 && key !== ""

    property string loadedKey: ""
    property var lines: [] // [{ t: seconds, text }], in order
    property string plain: ""
    property string status: "idle" // loading | synced | plain | none | error
    property real position: 0
    readonly property int current: lineAt(position + Config.lyrics.offset / 1000)
    readonly property string line: lines[current]?.text ?? ""

    readonly property string dir: `${Colors.cacheDir}/lyrics`

    onWantedChanged: check()
    onKeyChanged: check()

    function check(): void {
        if (wanted && (key !== loadedKey || status === "error"))
            load();
    }

    // no network when the song started: try again now and then while its lyrics are wanted
    Timer {
        interval: 60000
        running: root.wanted && root.status === "error"
        onTriggered: root.check()
    }

    // "Song (Official Video) [4K]" -> "Song"
    function clean(t: string): string {
        return t.replace(/\s*[(\[][^)\]]*(official|video|lyrics?|audio|visuali[sz]er|\bhd\b|\b4k\b|\bmv\b|remaster)[^)\]]*[)\]]/gi, "").trim();
    }

    function lineAt(pos: real): int {
        let lo = 0, hi = lines.length - 1, found = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (lines[mid].t <= pos) {
                found = mid;
                lo = mid + 1;
            } else {
                hi = mid - 1;
            }
        }
        return found;
    }

    function seek(t: real): void {
        if (player?.canSeek) {
            player.position = Math.max(0, t - Config.lyrics.offset / 1000);
            position = player.position;
        }
    }

    function parse(lrc: string): var {
        const out = [];
        let shift = 0;
        for (const raw of lrc.split("\n")) {
            const o = raw.match(/^\[offset:\s*([+-]?\d+)\s*\]/i);
            if (o) {
                shift = Number(o[1]) / 1000;
                continue;
            }
            let rest = raw;
            const times = [];
            let m;
            while ((m = /^\[(\d+):(\d+(?:[.:]\d+)?)\]/.exec(rest))) {
                times.push(Number(m[1]) * 60 + Number(m[2].replace(":", ".")));
                rest = rest.slice(m[0].length);
            }
            for (const t of times)
                out.push({
                    t: Math.max(0, t - shift),
                    text: rest.trim()
                });
        }
        out.sort((a, b) => a.t - b.t);
        return out;
    }

    function show(d: var): void {
        lines = d.synced ? parse(d.synced) : [];
        plain = d.plain ?? "";
        status = lines.length ? "synced" : plain ? "plain" : "none";
        position = player?.position ?? 0;
    }

    function load(): void {
        loadedKey = key;
        lines = [];
        plain = "";
        status = "loading";
        cache.path = "";
        cache.path = `${dir}/${Qt.md5(key)}.json`;
    }

    // the best of lrclib's matches: synced first, then the one whose length is closest to the song's
    function pick(results: var): var {
        const ok = (results ?? []).filter(r => !r.instrumental && (r.syncedLyrics || r.plainLyrics));
        const off = r => length > 0 && r.duration ? Math.abs(r.duration - length) : 0;
        const close = ok.filter(r => off(r) <= 4);
        const pool = close.length ? close : length > 0 ? [] : ok;
        pool.sort((a, b) => (!!b.syncedLyrics - !!a.syncedLyrics) || off(a) - off(b));
        return pool[0] ?? null;
    }

    function fetch(k: string, query: string, tried: bool): void {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || k !== root.loadedKey)
                return;
            // another song by now, with nothing showing lyrics (so not looked up yet): its title
            // and length would pick this one's
            if (k !== root.key) {
                root.loadedKey = "";
                return;
            }
            if (xhr.status !== 200) {
                root.status = "error";
                return;
            }
            let best = null;
            try {
                best = root.pick(JSON.parse(xhr.responseText));
            } catch (e) {}
            // nothing by artist and title: try them as one search (a video title holds both)
            if (!best && !tried) {
                root.fetch(k, `q=${encodeURIComponent(`${root.artist} ${root.title}`.trim())}`, true);
                return;
            }
            const d = {
                at: Date.now(),
                synced: best?.syncedLyrics ?? "",
                plain: best?.plainLyrics ?? ""
            };
            cache.setText(JSON.stringify(d));
            root.show(d);
        };
        xhr.open("GET", `https://lrclib.net/api/search?${query}`);
        xhr.send();
    }

    // the position only moves on its own while playing: read it a few times a second then, only
    // while synced lyrics are on screen
    Timer {
        interval: 250
        repeat: true
        running: root.watchers > 0 && root.status === "synced" && (root.player?.isPlaying ?? false)
        onTriggered: root.position = root.player?.position ?? 0
    }

    Connections {
        target: root.player
        ignoreUnknownSignals: true

        // a seek or a pause: catch up at once
        function onPositionChanged(): void {
            root.position = root.player.position;
        }
        function onIsPlayingChanged(): void {
            root.position = root.player.position;
        }
    }

    FileView {
        id: cache

        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                // "none found" is asked again after a few days: lrclib grows
                if (d.synced || d.plain || Date.now() - d.at < 3 * 86400000) {
                    root.show(d);
                    return;
                }
            } catch (e) {}
            root.ask();
        }
        onLoadFailed: root.ask()
    }

    // a browser playing a video often has no artist, and "Artist - Song" as its title
    function ask(): void {
        const split = !artist && title.includes(" - ");
        const t = split ? title.split(" - ").slice(1).join(" - ") : title;
        const a = split ? title.split(" - ")[0] : artist;
        fetch(loadedKey, `track_name=${encodeURIComponent(t)}${a ? `&artist_name=${encodeURIComponent(a)}` : ""}`, false);
    }
}
