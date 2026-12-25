pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// "What's this song?": records a few seconds of what the computer is playing (or the mic) with
// pw-record, asks Shazam through songrec, and says what it heard in a notification. Nothing runs
// until asked; the recording is deleted right after.
Singleton {
    id: root

    property bool busy: false
    property var last: null // { title, artist, album, url, cover }
    property var listening: null // the "Listening..." notification, gone once there's an answer

    // source: "system" (what's playing) or "mic"; "" = recognize.source
    function start(source: string): void {
        if (busy)
            return;
        busy = true;
        const file = `${Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"}/mochi-song-${Date.now()}.wav`;
        // set right where it starts (a bound command can still hold the old value)
        proc.command = ["sh", "-c", 'f="$1"; if [ "$3" = mic ]; then timeout -s INT "$2" pw-record "$f"; else timeout -s INT "$2" pw-record -P "{ stream.capture.sink = true }" "$f"; fi; songrec audio-file-to-recognized-song "$f"; s=$?; rm -f "$f"; exit $s', "sh", file, String(Math.max(3, Config.recognize.seconds)), source || Config.recognize.source];
        proc.running = true;
        listening = Notifs.add(null, {
            summary: "Listening...",
            body: (source || Config.recognize.source) === "mic" ? "Hold the microphone near the music" : "Keep the music playing for a few seconds",
            appName: "What's this song",
            appIcon: "symbol:hearing"
        }, false);
    }

    function finish(text: string, failed: string): void {
        busy = false;
        if (listening && Notifs.list.includes(listening))
            listening.dismiss();
        listening = null;
        let d = null;
        try {
            d = JSON.parse(text);
        } catch (e) {}
        const t = d?.track;
        if (!t) {
            Notifs.notify("mochi-shell", "symbol:music_off", "Couldn't tell what's playing", d ? "Shazam doesn't know it, or it was too quiet. Try again while the music plays." : `songrec didn't answer${failed ? `: ${failed}` : ""}`);
            return;
        }
        let albumName = "";
        for (const s of t.sections ?? [])
            for (const m of s.metadata ?? [])
                if (m.title === "Album" && !albumName)
                    albumName = m.text ?? "";
        last = {
            title: t.title ?? "",
            artist: t.subtitle ?? "",
            album: albumName,
            url: t.url ?? "",
            cover: t.images?.coverart ?? ""
        };
        // (each notification its own song: an older one opened the newest)
        const song = last;
        Notifs.add(null, {
            summary: last.title,
            body: [last.artist, last.album].filter(x => x).join(" - "),
            appName: "What's this song",
            appIcon: "symbol:music_note",
            image: last.cover,
            actions: [
                {
                    identifier: "default",
                    text: "Open",
                    invoke: () => root.open(song)
                },
                {
                    identifier: "open",
                    text: "Open in Shazam",
                    invoke: () => root.open(song)
                },
                {
                    identifier: "copy",
                    text: "Copy name",
                    invoke: () => {
                        Quickshell.clipboardText = `${song.artist} - ${song.title}`;
                    }
                }
            ]
        }, false);
    }

    function open(song: var): void {
        if (song?.url)
            Hypr.exec(`xdg-open ${Apps.shellQuote([song.url])}`);
    }

    Process {
        id: proc

        stdout: StdioCollector {
            onStreamFinished: root.finish(text, err.text.trim().split("\n").slice(-1)[0] ?? "")
        }
        stderr: StdioCollector {
            id: err
        }
    }
}
