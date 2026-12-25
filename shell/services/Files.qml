pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The launcher's file search ("/" then a name): fd (or find, without it) over
// launcher.fileFolders, skipping hidden folders (and, with fd, what git ignores). One search runs
// at a time, a moment after you stop typing; nothing runs while the launcher isn't searching files.
Singleton {
    id: root

    property var hits: [] // [{ path, name, dir, folder }], best first
    property bool busy: false
    property string wanted: "" // what was typed
    property string asked: "" // what the running search looks for
    property bool stopped: false // the running search was told to stop: what it found is only a part
    property bool hasFd: false
    property bool checked: false

    readonly property string home: Quickshell.env("HOME")
    readonly property var folders: Config.launcher.fileFolders.map(f => f.trim()).filter(f => f).map(f => f.replace(/^~(?=\/|$)/, home))
    readonly property int limit: 300 // matches read; the best 50 are shown

    function find(text: string): void {
        const q = text.trim();
        if (q === wanted)
            return;
        wanted = q;
        if (!q) {
            delay.stop();
            hits = [];
            busy = false;
            return;
        }
        busy = true;
        delay.restart();
    }

    function open(path: string, folder: bool): void {
        const target = folder ? path.replace(/\/[^/]*\/?$/, "") || "/" : path;
        Hypr.exec(`xdg-open ${Apps.shellQuote([target])}`);
    }

    // ~ for your home, for showing
    function short(path: string): string {
        return path === home || path.startsWith(home + "/") ? "~" + path.slice(home.length) : path;
    }

    function icon(name: string, folder: bool): string {
        if (folder)
            return "folder";
        const ext = (name.match(/\.([^.]+)$/)?.[1] ?? "").toLowerCase();
        if (["png", "jpg", "jpeg", "webp", "gif", "svg", "bmp", "avif", "heic", "tif", "tiff"].includes(ext))
            return "image";
        if (["mp4", "mkv", "webm", "mov", "avi", "m4v"].includes(ext))
            return "movie";
        if (["mp3", "flac", "ogg", "opus", "wav", "m4a", "aac"].includes(ext))
            return "music_note";
        if (ext === "pdf")
            return "picture_as_pdf";
        if (["zip", "tar", "gz", "xz", "zst", "bz2", "7z", "rar", "tgz"].includes(ext))
            return "folder_zip";
        if (["js", "ts", "py", "qml", "c", "cpp", "h", "hpp", "rs", "go", "java", "sh", "nix", "lua", "json", "toml", "yaml", "yml", "html", "css", "kt", "rb"].includes(ext))
            return "code";
        if (["txt", "md", "doc", "docx", "odt", "rtf", "org", "tex"].includes(ext))
            return "description";
        return "draft";
    }

    function rank(text: string, q: string): var {
        const words = q.toLowerCase().split(/\s+/);
        const whole = q.toLowerCase();
        const out = [];
        for (const line of text.split("\n")) {
            if (!line)
                continue;
            const folder = line.endsWith("/");
            const path = folder ? line.replace(/\/+$/, "") : line;
            const name = path.slice(path.lastIndexOf("/") + 1);
            const n = name.toLowerCase();
            const base = n.replace(/\.[^.]+$/, "");
            let s = n === whole || base === whole ? 1000 : n.startsWith(words[0]) ? 700 : n.split(/[\s\-_.]+/).some(w => w.startsWith(words[0])) ? 500 : 300;
            s -= (path.split("/").length - 3) * 12 + name.length;
            out.push({
                path,
                name,
                folder,
                dir: short(path.slice(0, path.length - name.length - 1)),
                s
            });
        }
        out.sort((a, b) => b.s - a.s || a.path.localeCompare(b.path));
        return out.slice(0, 50);
    }

    function start(): void {
        if (search.running) {
            if (asked === wanted && !stopped)
                return; // already looking for that
            stopped = true;
            search.signal(15); // onExited starts the next one
            return;
        }
        if (!wanted)
            return;
        if (!checked) {
            probe.running = true; // starts the search once it knows whether fd is there
            return;
        }
        asked = wanted;
        stopped = false;
        const words = wanted.split(/\s+/);
        // set right where it starts (a bound command can still hold the old value)
        search.command = hasFd ? ["fd", "--absolute-path", "--ignore-case", "--fixed-strings", "--max-results", String(limit), "--type", "f", "--type", "d", ...words.slice(1).map(w => `--and=${w}`), "--", words[0], ...folders] : ["sh", "-c", `find "$@" 2>/dev/null | head -n ${limit}`, "sh", ...folders, "-mindepth", "1", "(", "-name", ".*", "-o", "-name", "node_modules", ")", "-prune", "-o", ...[].concat(...words.map(w => ["-iname", `*${w.replace(/[\\*?[\]]/g, "\\$&")}*`])), "(", "-type", "d", "-printf", "%p/\\n", "-o", "-print", ")"];
        search.running = true;
    }

    Timer {
        id: delay

        interval: 180
        onTriggered: root.start()
    }

    Process {
        id: probe

        command: ["sh", "-c", "command -v fd"]
        onExited: code => {
            root.hasFd = code === 0;
            root.checked = true;
            root.start();
        }
    }

    Process {
        id: search

        stdout: StdioCollector {
            id: found

            onStreamFinished: {
                if (root.stopped || root.asked !== root.wanted)
                    return;
                root.hits = root.rank(found.text, root.asked);
                root.busy = false;
            }
        }
        onExited: if (root.wanted && (root.stopped || root.asked !== root.wanted))
            root.start()
    }
}
