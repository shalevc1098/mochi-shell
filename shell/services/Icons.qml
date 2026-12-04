pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// App icon lookup. The icon theme comes first, but KDE's icon loader (used through Qt's KDE
// platform theme) sometimes ends up unable to see hicolor icons for a whole session, which
// turns apps like kitty or Dolphin into a generic icon. So the plain icon files apps install
// (hicolor/*/apps and pixmaps, in every data dir) are indexed once and used when the theme
// lookup comes up empty.
Singleton {
    id: root

    property var files: ({}) // icon name -> absolute path, best size first

    function has(name: string): bool {
        return !!name && (name.startsWith("/") || !!Quickshell.iconPath(name, true) || !!files[name]);
    }

    // `fallback` is a theme icon name used when nothing is found
    function url(name: string, fallback: string): string {
        if (!name)
            return fallback ? Quickshell.iconPath(fallback, true) || "" : "";
        if (name.startsWith("/"))
            return `file://${name}`;
        const themed = Quickshell.iconPath(name, true);
        if (themed)
            return themed;
        if (files[name])
            return `file://${files[name]}`;
        return fallback ? Quickshell.iconPath(name, fallback) : "";
    }

    Process {
        running: true
        // scalable first, then the biggest bitmaps, then pixmaps; the first hit per name wins
        command: ["sh", "-c", 'IFS=:; dirs="${XDG_DATA_HOME:-$HOME/.local/share}:${XDG_DATA_DIRS:-/usr/local/share:/usr/share}"; for s in scalable 512x512 256x256 192x192 128x128 96x96 64x64 48x48 32x32; do for d in $dirs; do for f in "$d"/icons/hicolor/$s/apps/*; do [ -e "$f" ] && echo "$f"; done; done; done; for d in $dirs; do for f in "$d"/pixmaps/*; do [ -e "$f" ] && echo "$f"; done; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                for (const path of text.split("\n")) {
                    const file = path.slice(path.lastIndexOf("/") + 1);
                    const m = file.match(/^(.+)\.(svg|png|xpm)$/i);
                    if (m && !map[m[1]])
                        map[m[1]] = path;
                }
                root.files = map;
            }
        }
    }
}
