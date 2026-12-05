pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Leaves your look where mochi's login screen can read it: your colors, a copy of your
// wallpaper and your picture, in <dir>/users/<you> (the greeter runs as its own user and can't
// read your home). Only does anything when the NixOS module made that folder.
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("MOCHI_GREETER_DIR") || "/var/lib/mochi-greeter"}/users/${Quickshell.env("USER")}`
    readonly property bool wanted: Config.session.greeterSync
    property bool available: false
    property string sentWallpaper: ""
    property string sentAvatar: ""

    function sync(): void {
        if (!available || !wanted || Colors.current.primary === undefined)
            return;
        theme.setText(JSON.stringify({
            mode: Colors.mode,
            palette: Colors.current
        }));
        const wall = Colors.wallpaper;
        const avatar = Colors.expand(Config.appearance.avatar);
        // big pictures are copied only when they change
        if (wall === sentWallpaper && avatar === sentAvatar)
            return;
        sentWallpaper = wall;
        sentAvatar = avatar;
        copy.command = ["sh", "-c", 'for p in "wallpaper:$2" "avatar:$3"; do n=${p%%:*}; f=${p#*:}; if [ -f "$f" ]; then cp -f -- "$f" "$1/.$n" && chmod 644 "$1/.$n" && mv -f "$1/.$n" "$1/$n"; else rm -f "$1/$n"; fi; done', "sh", root.dir, wall, avatar];
        copy.running = true;
    }

    Timer {
        id: syncTimer

        interval: 1500
        onTriggered: root.sync()
    }

    Connections {
        target: Colors

        function onApplied(): void {
            syncTimer.restart();
        }
    }

    Connections {
        target: Config.appearance

        function onAvatarChanged(): void {
            syncTimer.restart();
        }
    }

    onWantedChanged: syncTimer.restart()

    // the shared folder is writable for everyone (sticky, like /tmp): your own subfolder is yours
    Process {
        running: root.wanted
        command: ["sh", "-c", 'test -d "$(dirname "$1")" && test -w "$(dirname "$1")" && mkdir -p -m 755 "$1"', "sh", root.dir]
        onExited: code => {
            root.available = code === 0;
            syncTimer.restart();
        }
    }

    Process {
        id: copy
    }

    FileView {
        id: theme

        path: `${root.dir}/theme.json`
        printErrors: false
    }
}
