pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Timers, the stopwatch and alarms, like Google Clock. Everything is kept as wall-clock times (a
// timer's end, the stopwatch's start), so it survives restarts and suspend, and a single
// one-shot timer waits for whatever is due next: nothing ticks while nothing is on screen.
// When something goes off it rings (a looping sound and the popup in modules/clock) until it's
// stopped, snoozed, or `clock.ringMinutes` pass.
Singleton {
    id: root

    property var timers: []    // { id, label, total, endsAt, left, running }
    property var alarms: []    // { id, hour, minute, days: [0..6, Sunday = 0], label, enabled, snoozeUntil }
    property var stopwatch: ({
            running: false,
            start: 0,
            elapsed: 0,
            laps: []
        })
    property var ringing: null // { kind: "timer" | "alarm", id, title, label }
    property bool restored: false
    property double lastCheck: Date.now()

    // countdowns on screen read `now`; it ticks once a second only while something shows them
    property int watchers: 0
    property double now: Date.now()
    readonly property var running: timers.filter(t => t.running).sort((a, b) => a.endsAt - b.endsAt)
    readonly property var soonest: running[0] ?? null
    readonly property bool busy: running.length > 0 || stopwatch.running || ringing !== null

    readonly property string stateFile: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/clock.json`

    // --- time helpers ---

    function remaining(t: var): real {
        return t.running ? Math.max(0, t.endsAt - now) : t.left;
    }

    function elapsed(at: real): real {
        return stopwatch.running ? stopwatch.elapsed + (at - stopwatch.start) : stopwatch.elapsed;
    }

    // countdown text, rounded up like Google's: "5:00" -> "4:59" -> ... "0:01"
    function format(ms: real): string {
        const s = Math.ceil(Math.max(0, ms) / 1000);
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60;
        const pad = n => String(n).padStart(2, "0");
        return h > 0 ? `${h}:${pad(m)}:${pad(sec)}` : `${m}:${pad(sec)}`;
    }

    // stopwatch text with hundredths: "1:02.34", "1:02:03.45"
    function formatPrecise(ms: real): string {
        const cs = Math.floor(Math.max(0, ms) / 10);
        const h = Math.floor(cs / 360000), m = Math.floor(cs % 360000 / 6000), s = Math.floor(cs % 6000 / 100), c = cs % 100;
        const pad = n => String(n).padStart(2, "0");
        return h > 0 ? `${h}:${pad(m)}:${pad(s)}.${pad(c)}` : `${pad(m)}:${pad(s)}.${pad(c)}`;
    }

    // a length as words, for labels: "5 min", "1 h 30 min", "45 s"
    function describe(ms: real): string {
        const s = Math.round(ms / 1000);
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60;
        return [h ? `${h} h` : "", m ? `${m} min` : "", sec && !h ? `${sec} s` : ""].filter(x => x).join(" ") || "0 s";
    }

    // "5" (minutes), "90s", "5m", "1h30m", "2.5m", "1:30" (m:s), "1:30:00" (h:m:s) -> ms (0 if not a time)
    function parseDuration(text: string): real {
        const t = (text ?? "").trim().toLowerCase().replace(/\s+/g, "");
        if (!t)
            return 0;
        if (/^\d+(\.\d+)?$/.test(t))
            return Number(t) * 60000;
        if (/^\d+(:\d{1,2}){1,2}$/.test(t)) {
            const parts = t.split(":").map(Number);
            const [h, m, s] = parts.length === 3 ? parts : [0, ...parts];
            return ((h * 60 + m) * 60 + s) * 1000;
        }
        // longest words first: with "h" or "m" first, "5min" and "1hr" never matched whole
        const re = /(\d+(?:\.\d+)?)(hours?|hrs?|h|minutes?|mins?|m|seconds?|secs?|s)/g;
        let total = 0, used = "", match;
        while ((match = re.exec(t)) !== null) {
            const n = Number(match[1]);
            total += match[2].startsWith("h") ? n * 3600000 : match[2].startsWith("m") ? n * 60000 : n * 1000;
            used += match[0];
        }
        return used === t ? total : 0;
    }

    function alarmText(a: var): string {
        return Qt.formatTime(new Date(2000, 0, 1, a.hour, a.minute), Config.clock.use24h ? "HH:mm" : "h:mm AP");
    }

    // the next time this alarm's schedule comes around after `from` (not counting a snooze)
    function nextAlarm(a: var, from: real): real {
        const d = new Date(from);
        d.setSeconds(0, 0);
        d.setHours(a.hour, a.minute);
        if (d.getTime() <= from)
            d.setDate(d.getDate() + 1);
        if ((a.days ?? []).length > 0)
            for (let i = 0; i < 7 && !a.days.includes(d.getDay()); i++)
                d.setDate(d.getDate() + 1);
        return d.getTime();
    }

    // when this alarm rings next: its schedule if it's on, or a pending snooze, whichever is first
    function nextRing(a: var, from: real): real {
        let next = a.enabled ? nextAlarm(a, from) : Infinity;
        if (a.snoozeUntil > from)
            next = Math.min(next, a.snoozeUntil);
        return next;
    }

    // "in 9 h 12 min"
    // "in 25 min", "in 7 h 5 min", and past a day "in 3 days" ("in 72 h 7 min" read badly)
    function until(at: real): string {
        const min = Math.max(1, Math.round((at - Date.now()) / 60000));
        if (min >= 24 * 60) {
            const days = Math.floor(min / (24 * 60)), h = Math.floor(min % (24 * 60) / 60);
            return `in ${days} ${days === 1 ? "day" : "days"}${h ? ` ${h} h` : ""}`;
        }
        const h = Math.floor(min / 60), m = min % 60;
        return `in ${h ? h + " h " : ""}${m ? m + " min" : ""}`.trim();
    }

    // --- timers ---

    function addTimer(ms: real, label: string): void {
        if (!(ms > 0))
            return;
        const t = Date.now();
        timers = [...timers, {
                id: `t${t.toString(36)}`,
                label: label || "",
                total: ms,
                endsAt: t + ms,
                left: ms,
                running: true
            }];
        changed();
    }

    function updateTimer(id: string, fn: var): void {
        timers = timers.map(t => t.id === id ? fn(Object.assign({}, t)) : t);
        changed();
    }

    function pauseTimer(id: string): void {
        updateTimer(id, t => Object.assign(t, {
                running: false,
                left: Math.max(0, t.endsAt - Date.now())
            }));
    }

    function quiet(id: string): void {
        if (ringing?.kind === "timer" && ringing.id === id)
            stopRinging();
    }

    function resumeTimer(id: string): void {
        quiet(id);
        updateTimer(id, t => Object.assign(t, {
                running: true,
                endsAt: Date.now() + (t.left > 0 ? t.left : t.total),
                left: t.left > 0 ? t.left : t.total
            }));
    }

    function resetTimer(id: string): void {
        quiet(id);
        updateTimer(id, t => Object.assign(t, {
                running: false,
                left: t.total
            }));
    }

    function addMinute(id: string): void {
        // ringing: it runs for another minute, as from the popup
        if (ringing?.kind === "timer" && ringing.id === id) {
            again();
            return;
        }
        updateTimer(id, t => t.running ? Object.assign(t, {
                    endsAt: t.endsAt + 60000,
                    total: t.total + 60000
                }) : Object.assign(t, {
                    left: t.left + 60000,
                    total: t.total + 60000
                }));
    }

    function removeTimer(id: string): void {
        timers = timers.filter(t => t.id !== id);
        quiet(id);
        changed();
    }

    // --- stopwatch ---

    function toggleStopwatch(): void {
        const t = Date.now();
        stopwatch = stopwatch.running ? Object.assign({}, stopwatch, {
            running: false,
            elapsed: elapsed(t)
        }) : Object.assign({}, stopwatch, {
            running: true,
            start: t
        });
        changed();
    }

    function lap(): void {
        if (!stopwatch.running)
            return;
        stopwatch = Object.assign({}, stopwatch, {
            laps: [...stopwatch.laps, elapsed(Date.now())]
        });
        changed();
    }

    function resetStopwatch(): void {
        stopwatch = {
            running: false,
            start: 0,
            elapsed: 0,
            laps: []
        };
        changed();
    }

    // --- alarms ---

    function addAlarm(hour: int, minute: int): string {
        const id = `a${Date.now().toString(36)}`;
        alarms = [...alarms, {
                id,
                hour,
                minute,
                days: [],
                label: "",
                enabled: true,
                snoozeUntil: 0
            }].sort((a, b) => a.hour * 60 + a.minute - (b.hour * 60 + b.minute));
        changed();
        return id;
    }

    function updateAlarm(id: string, changes: var): void {
        alarms = alarms.map(a => a.id === id ? Object.assign({}, a, changes, "hour" in changes || "minute" in changes || "days" in changes ? {
                        snoozeUntil: 0
                    } : {}) : a).sort((a, b) => a.hour * 60 + a.minute - (b.hour * 60 + b.minute));
        changed();
    }

    function removeAlarm(id: string): void {
        alarms = alarms.filter(a => a.id !== id);
        if (ringing?.kind === "alarm" && ringing.id === id)
            stopRinging();
        changed();
    }

    // --- ringing ---

    function ring(kind: string, id: string, title: string, label: string): void {
        if (ringing)
            Notifs.notify("Clock", kind === "timer" ? "symbol:timer" : "symbol:alarm", ringing.title, ringing.label);
        ringing = {
            kind,
            id,
            title,
            label
        };
        ringFor.restart();
    }

    function stopRinging(): void {
        ringing = null;
        ringFor.stop();
    }

    // timer: run it again for a minute; alarm: snooze
    function again(): void {
        const r = ringing;
        if (!r)
            return;
        stopRinging();
        if (r.kind === "timer") {
            // one more minute; its length (and so its name and reset) stays what it was
            timers = timers.map(t => t.id === r.id ? Object.assign({}, t, {
                        running: true,
                        left: 60000,
                        endsAt: Date.now() + 60000
                    }) : t);
            changed();
        } else {
            updateAlarmSnooze(r.id, Date.now() + Math.max(1, Config.clock.snooze) * 60000);
        }
    }

    function updateAlarmSnooze(id: string, at: real): void {
        alarms = alarms.map(a => a.id === id ? Object.assign({}, a, {
                    snoozeUntil: at
                }) : a);
        changed();
    }

    // --- scheduling ---

    function changed(): void {
        if (restored)
            saveTimer.restart();
        schedule();
    }

    function schedule(): void {
        const t = Date.now();
        let next = Infinity;
        for (const tm of running)
            next = Math.min(next, tm.endsAt);
        for (const a of alarms)
            next = Math.min(next, nextRing(a, t));
        due.stop();
        if (next < Infinity) {
            // a day at most: the heartbeat and the next schedule() take it from there
            due.interval = Math.max(1, Math.min(86400000, next - t + 20));
            due.start();
        }
    }

    function check(): void {
        const t = Date.now();
        for (const tm of running)
            if (tm.endsAt <= t + 30) {
                timers = timers.map(x => x.id === tm.id ? Object.assign({}, x, {
                            running: false,
                            left: 0
                        }) : x);
                // ended long ago (mochi wasn't running, or asleep): say so instead of ringing late
                if (t - tm.endsAt > 30 * 60000)
                    Notifs.notify("Clock", "symbol:timer", `${tm.label || `${describe(tm.total)} timer`} ended`, `At ${Qt.formatTime(new Date(tm.endsAt), Config.clock.use24h ? "HH:mm" : "h:mm AP")}`);
                else
                    ring("timer", tm.id, tm.label || `${describe(tm.total)} timer`, "Time's up");
            }
        for (const a of alarms) {
            const snoozed = a.snoozeUntil > 0 && a.snoozeUntil <= t + 30;
            const scheduled = a.enabled && nextAlarm(a, lastCheck) <= t + 30;
            if (!snoozed && !scheduled)
                continue;
            const at = snoozed ? a.snoozeUntil : nextAlarm(a, lastCheck);
            // asleep through it for long: say so instead of ringing late
            if (t - at > 30 * 60000)
                Notifs.notify("Clock", "symbol:alarm", `Missed alarm ${alarmText(a)}`, a.label);
            else
                ring("alarm", a.id, alarmText(a), a.label || (snoozed ? "Snoozed alarm" : "Alarm"));
            // a one-time alarm turns itself off once it has rung (a snooze still rings)
            alarms = alarms.map(x => x.id === a.id ? Object.assign({}, x, {
                        snoozeUntil: 0,
                        enabled: x.enabled && (x.days ?? []).length > 0
                    }) : x);
        }
        lastCheck = t;
        changed();
    }

    Timer {
        id: due

        onTriggered: root.check()
    }

    // suspend pauses the timer above, so check now and then while something is armed
    // Checks only run while something is armed, so lastCheck goes stale in between. Arming the
    // first alarm starts checking from now: from the stale time, a 07:00 alarm added on Wednesday
    // evening found "Tuesday 07:00" overdue and was reported missed (and turned off) at once.
    readonly property bool armed: alarms.some(a => a.enabled || a.snoozeUntil > 0)
    onArmedChanged: if (armed && restored && running.length === 0)
        lastCheck = Date.now()

    Timer {
        interval: 30000
        repeat: true
        running: root.running.length > 0 || root.armed
        onTriggered: root.check()
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.watchers > 0 && (root.running.length > 0 || root.stopwatch.running)
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    // stops ringing after a while and leaves a notification
    Timer {
        id: ringFor

        interval: Math.max(1, Config.clock.ringMinutes) * 60000
        onTriggered: {
            const r = root.ringing;
            if (r)
                Notifs.notify("Clock", r.kind === "timer" ? "symbol:timer" : "symbol:alarm", r.kind === "timer" ? `${r.title} ended` : `Alarm ${r.title}`, r.label);
            root.stopRinging();
        }
    }

    // the sound, looped while ringing (dies with mochi). It starts at a third of the volume and
    // swells to it over the first ~15 s, like Google Clock's "gradually increase volume".
    readonly property var fadeSteps: {
        const top = Math.max(0, Config.clock.volume) / 100;
        const steps = [];
        for (let i = 0; i <= 14; i++)
            steps.push(Math.round(top * (0.33 + 0.67 * i / 14) * 1000)); // per mille
        return steps;
    }

    Process {
        running: root.ringing !== null
        // paths quoted for the shell: in "..." a $ or ` in the file name was expanded
        command: Session.tied(["sh", "-c", `f=${Hypr.quoteSh(Colors.expand(Config.clock.alarmSound))}
[ -f "$f" ] || f=${Hypr.quoteSh(Quickshell.shellDir + "/assets/beep.wav")}
set -- ${root.fadeSteps.join(" ")}
p=
trap 'kill $p 2>/dev/null; exit 0' TERM INT
while :; do
  if command -v pw-play >/dev/null; then pw-play --volume="$(($1 / 1000)).$(printf %03d $(($1 % 1000)))" "$f" &
  else paplay --volume=$(($1 * 65536 / 1000)) "$f" & fi
  p=$!; wait $p || exit 0
  [ $# -gt 1 ] && shift
  [ "$f" = ${Hypr.quoteSh(Quickshell.shellDir + "/assets/beep.wav")} ] || sleep 0.4
done`])
    }

    Timer {
        id: saveTimer

        interval: 500
        onTriggered: root.save()
    }
    function save(): void {
        store.setText(JSON.stringify({
            timers: root.timers,
            alarms: root.alarms,
            stopwatch: root.stopwatch,
            checked: root.lastCheck
        }));
    }
    // what's still waiting to be saved, as mochi quits
    function flush(): void {
        if (!saveTimer.running)
            return;
        saveTimer.stop();
        store.blockWrites = true;
        save();
        store.blockWrites = false;
    }

    FileView {
        id: store

        path: root.stateFile
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(store.text());
                root.timers = s.timers ?? [];
                root.alarms = s.alarms ?? [];
                if (s.stopwatch)
                    root.stopwatch = s.stopwatch;
                // pick up where the last run stopped looking: an alarm due while mochi wasn't
                // running (logged out, crashed, turned off) still rings or shows as missed
                if (s.checked > 0)
                    root.lastCheck = Math.max(s.checked, Date.now() - 7 * 86400000);
            } catch (e) {}
            root.restored = true;
            root.check();
        }
        onLoadFailed: {
            root.restored = true;
            root.schedule();
        }
    }
}
