pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config

// Screen time: seconds each app had the focus, per day, while you were really there (not idle
// for screenTime.idleAfter minutes, not locked). Kept only on this computer, in
// ~/.local/state/mochi-shell/screentime.json, for screenTime.keepDays days.
Singleton {
    id: root

    readonly property string path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/screentime.json`
    // { "2026-12-05": { "firefox": 3600, ... }, ... }
    property var days: ({})
    property bool loaded: false
    readonly property string today: Qt.formatDate(Time.now, "yyyy-MM-dd")
    readonly property var todayApps: days[today] ?? ({})
    readonly property real todayTotal: Object.values(todayApps).reduce((a, b) => a + b, 0)

    readonly property string app: {
        const t = Hyprland.activeToplevel;
        return t ? Apps.appIdOf(t) : "";
    }
    property bool idle: false
    readonly property bool counting: Config.screenTime.enabled && loaded && !idle && !Lock.locked && !Idle.screensOff && app !== "" && !Config.screenTime.ignore.includes(app)

    // the days in a range (newest first): "yyyy-MM-dd" strings
    function lastDays(n: int): var {
        const out = [];
        const d = new Date(Time.now);
        for (let i = 0; i < n; i++) {
            out.push(Qt.formatDate(d, "yyyy-MM-dd"));
            d.setDate(d.getDate() - 1);
        }
        return out;
    }
    // { app: seconds } over the last n days, biggest first: [[app, seconds], ...]
    function totals(n: int): var {
        const sum = {};
        for (const day of lastDays(n))
            for (const [a, s] of Object.entries(days[day] ?? {}))
                sum[a] = (sum[a] ?? 0) + s;
        return Object.entries(sum).sort((a, b) => b[1] - a[1]);
    }
    function dayTotal(day: string): real {
        return Object.values(days[day] ?? {}).reduce((a, b) => a + b, 0);
    }
    function format(seconds: real): string {
        const m = Math.round(seconds / 60);
        if (m < 1)
            return seconds > 0 ? "<1m" : "0m";
        const h = Math.floor(m / 60);
        return h > 0 ? `${h}h ${m % 60}m` : `${m}m`;
    }
    function clear(): void {
        days = {};
        save();
    }

    // count in steps, by the clock (a suspended computer doesn't count its sleep)
    property double last: Date.now()
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: {
            const now = Date.now();
            const step = Math.min(15, (now - root.last) / 1000);
            root.last = now;
            if (!root.counting || step <= 0)
                return;
            const d = Object.assign({}, root.days);
            const day = Object.assign({}, d[root.today] ?? {});
            day[root.app] = (day[root.app] ?? 0) + step;
            d[root.today] = day;
            root.days = d;
            root.dirty = true;
        }
    }
    onCountingChanged: last = Date.now()

    // a Variants so a changed timeout gets a fresh monitor (one retimed after creation never fires)
    Variants {
        model: Config.screenTime.enabled ? [Math.max(1, Config.screenTime.idleAfter) * 60] : []

        IdleMonitor {
            required property real modelData

            timeout: modelData
            respectInhibitors: false
            onIsIdleChanged: root.idle = isIdle
        }
    }

    function save(): void {
        // drop the days past keepDays
        const keep = new Set(lastDays(Math.max(1, Config.screenTime.keepDays)));
        const d = {};
        for (const [day, apps] of Object.entries(days))
            if (keep.has(day))
                d[day] = apps;
        file.setText(JSON.stringify(d));
    }

    // saved once a minute while there's something new, and when mochi quits (from shell.qml)
    property bool dirty: false
    Timer {
        interval: 60000
        repeat: true
        running: root.dirty
        onTriggered: {
            root.save();
            root.dirty = false;
        }
    }

    FileView {
        id: file

        path: root.path
        printErrors: false
        // (a save as mochi quits has to finish before it's gone)
        blockWrites: true
        onLoaded: {
            try {
                root.days = JSON.parse(text());
            } catch (e) {}
            root.loaded = true;
        }
        onLoadFailed: root.loaded = true
    }

    function flush(): void {
        if (loaded && dirty)
            save();
    }
}
