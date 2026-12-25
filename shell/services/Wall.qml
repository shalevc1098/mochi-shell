pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Wallpapers: lists the configured folder and applies a choice with the configured command.
// The chosen path is also written to theme.wallpaperFile, so colors follow right away. A picture
// set on one screen (wallpaper.perMonitor) runs wallpaper.monitorCommand, and which screen shows
// what is kept in ~/.local/state/mochi-shell/wallpapers.json for the lock screen and overview.
Singleton {
    id: root

    property var files: []
    readonly property string dir: Colors.expand(Config.wallpaper.dir)
    readonly property string current: Colors.wallpaper
    // screen name -> picture, while the screens show different ones (empty: all show `current`)
    property var screens: ({})

    // changed by something else (your own script): it's on every screen then, and the pictures
    // kept per screen are old news
    onCurrentChanged: forget()
    function forget(): void {
        if (!current || !screensRead || Object.keys(screens).length === 0 || Object.values(screens).includes(current))
            return;
        screens = {};
        screensFile.setText("{}");
    }
    property bool screensRead: false

    // what that screen shows
    function forScreen(name: string): string {
        return screens[name] || current;
    }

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

    // on every screen, or on the one named (the colors follow the last picture either way)
    function set(path: string, screen: string): void {
        const next = {};
        if (screen) {
            // the others keep what they show now
            for (const s of Quickshell.screens)
                next[s.name] = forScreen(s.name);
            next[screen] = path;
            const cmd = Config.wallpaper.monitorCommand.split("{monitor}").join(quote(screen)).split("{path}").join(quote(path));
            Quickshell.execDetached(["sh", "-c", cmd]);
        } else {
            const cmd = Config.wallpaper.command.split("{path}").join(quote(path));
            Quickshell.execDetached(["sh", "-c", cmd]);
        }
        screens = next;
        screensFile.setText(JSON.stringify(next));
        if (Config.theme.wallpaperFile)
            state.setText(path + "\n");
        else
            Config.theme.wallpaper = path;
    }

    function random(screen: string): void {
        const pool = files.filter(f => f !== (screen ? forScreen(screen) : current));
        if (pool.length)
            set(pool[Math.floor(Math.random() * pool.length)], screen);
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
        id: screensFile

        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/wallpapers.json`
        printErrors: false
        onLoadFailed: root.screensRead = true
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.screens = d && typeof d === "object" ? d : {};
            } catch (e) {}
            root.screensRead = true;
            root.forget();
        }
    }

    FileView {
        id: state

        path: Colors.expand(Config.theme.wallpaperFile)
        printErrors: false
        blockLoading: true
    }
}
