pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Wallpapers: lists the configured folder and applies a choice with the configured command.
// The chosen path is also written to theme.wallpaperFile, so colors follow right away.
Singleton {
    id: root

    property var files: []
    readonly property string dir: Colors.expand(Config.wallpaper.dir)
    readonly property string current: Colors.wallpaper

    // Small pre-cropped thumbnails, so the picker never has to decode 4K pictures again.
    readonly property string thumbDir: `${Colors.cacheDir}/thumbs`
    property var thumbs: ({}) // thumbnail file names that exist

    function thumbFor(path: string): string {
        return `${thumbDir}/${Qt.md5(path)}.jpg`;
    }
    function hasThumb(path: string): bool {
        return thumbs[`${Qt.md5(path)}.jpg`] === true;
    }
    function thumbSaved(path: string): void {
        thumbs[`${Qt.md5(path)}.jpg`] = true; // no change signal needed: read when a cell is made
    }

    Component.onCompleted: refresh()

    function refresh(): void {
        list.running = true;
    }

    function quote(s: string): string {
        return `'${String(s).replace(/'/g, "'\\''")}'`;
    }

    function set(path: string): void {
        const cmd = Config.wallpaper.command.split("{path}").join(quote(path));
        Quickshell.execDetached(["sh", "-c", cmd]);
        if (Config.theme.wallpaperFile)
            state.setText(path + "\n");
        else
            Config.theme.wallpaper = path;
    }

    function random(): void {
        const pool = files.filter(f => f !== current);
        if (pool.length)
            set(pool[Math.floor(Math.random() * pool.length)]);
    }

    Process {
        id: list

        command: ["sh", "-c", `mkdir -p ${root.quote(root.thumbDir)}; ls ${root.quote(root.thumbDir)}; echo '--files--'; find -L ${root.quote(root.dir)} -maxdepth 2 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' -o -iname '*.bmp' -o -iname '*.gif' \\) | sort`]
        stdout: StdioCollector {
            id: out

            onStreamFinished: {
                const [thumbPart, filePart] = out.text.split("--files--\n");
                const t = {};
                for (const name of thumbPart.split("\n"))
                    if (name)
                        t[name] = true;
                root.thumbs = t;
                const f = (filePart ?? "").split("\n").filter(l => l);
                // keep the same list object when nothing changed, so the grid doesn't rebuild
                if (f.join("\n") !== root.files.join("\n"))
                    root.files = f;
            }
        }
    }

    FileView {
        id: state

        path: Colors.expand(Config.theme.wallpaperFile)
        printErrors: false
        blockLoading: true
    }
}
