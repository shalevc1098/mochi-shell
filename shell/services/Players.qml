pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// MPRIS players. `active` is the one playing right now, else the one that played last.
Singleton {
    id: root

    readonly property var list: Mpris.players.values.filter(p => !(p.dbusName ?? "").includes("playerctld"))
    readonly property var playing: list.find(p => p.isPlaying) ?? null
    property var last: null
    property var pinned: null
    readonly property var active: {
        if (pinned && list.includes(pinned))
            return pinned;
        if (playing)
            return playing;
        if (last && list.includes(last))
            return last;
        return list[0] ?? null;
    }

    onPlayingChanged: {
        if (playing) {
            last = playing;
            pinned = null;
        }
    }

    function cycle(): void {
        if (list.length < 2)
            return;
        const i = list.indexOf(active);
        pinned = list[(i + 1) % list.length];
    }

    function formatTime(s: real): string {
        if (!isFinite(s) || s < 0)
            s = 0;
        const m = Math.floor(s / 60);
        const sec = Math.floor(s % 60);
        return `${m}:${sec < 10 ? "0" : ""}${sec}`;
    }
}
