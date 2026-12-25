pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Calendar events from `calendar.sources` (iCal links, files or folders, CalDAV accounts), read
// by helpers/agenda.py every `calendar.refresh` minutes. Shown in the calendar panel and At a
// glance, with a notification `calendar.remind` minutes before each timed event.
//   A CalDAV account signs in with `signIn()`: the helper checks it and keeps the password in the
// keyring (or a private file without one), under the source's random `account` id; the config
// only has the server and the user name.
Singleton {
    id: root

    readonly property string helper: `${Quickshell.shellDir}/helpers/agenda.py`
    readonly property var sources: (Config.calendar.sources ?? []).filter(s => s.kind === "caldav" ? (s.account ?? "") !== "" : (s.url ?? "") !== "" || (s.path ?? "") !== "")
    readonly property bool enabled: sources.length > 0
    property var events: []      // { title, start, end, allDay, location, calendar, color }, by start
    property var errors: []
    property var accounts: ({})  // account id -> its calendars [{ href, name, color }], from the last fetch
    property bool loading: false
    property double lastRefresh: 0
    // the events already reminded of -> their start, kept on disk: restarting mochi just before an
    // event reminded of it again
    property var reminded: ({})
    property bool remindedRead: false
    function remindKey(e: var): string {
        return Qt.md5(e.title + e.start);
    }

    // "y-m-d" of every day that has something on it, for the dots under the calendar's days
    readonly property var busyDays: {
        const out = {};
        for (const e of events) {
            const d = new Date(e.start);
            const last = new Date(Math.max(e.start, e.end - 1));
            for (let i = 0; i < 62 && d <= last; i++) {
                out[key(d)] = true;
                d.setDate(d.getDate() + 1);
                d.setHours(0, 0, 0, 0);
            }
        }
        return out;
    }

    function key(d: date): string {
        return `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;
    }

    // everything on that day (all-day first, then by time)
    function on(day: date): var {
        const from = new Date(day.getFullYear(), day.getMonth(), day.getDate()).getTime();
        // the next midnight, not +24 h: daylight-saving days are 23 or 25 hours long
        const to = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1).getTime();
        return events.filter(e => e.start < to && e.end > from && !(e.end === e.start && e.start === to)).sort((a, b) => (b.allDay - a.allDay) || a.start - b.start);
    }

    // the next timed event that's on now or starts within `hours`
    function upcoming(at: real, hours: real): var {
        return events.find(e => !e.allDay && e.end > at && e.start - at < hours * 3600000) ?? null;
    }

    function timeRange(e: var): string {
        if (e.allDay)
            return "All day";
        const fmt = Config.clock.use24h ? "HH:mm" : "h:mm AP";
        return `${Qt.formatTime(new Date(e.start), fmt)} – ${Qt.formatTime(new Date(e.end), fmt)}`;
    }

    // "now", "in 20 min", "in 2 h", or the time
    function relative(e: var, at: real): string {
        if (e.start <= at)
            return `until ${Qt.formatTime(new Date(e.end), Config.clock.use24h ? "HH:mm" : "h:mm AP")}`;
        const min = Math.round((e.start - at) / 60000);
        if (min < 1)
            return "now";
        if (min < 60)
            return `in ${min} min`;
        const h = Math.floor(min / 60), m = min % 60;
        return m ? `in ${h} h ${m} min` : `in ${h} h`;
    }

    function refresh(): void {
        // `sources` itself, not `enabled`: called from onSourcesChanged, before `enabled` follows
        if (sources.length === 0) {
            events = [];
            errors = [];
            return;
        }
        // the command is set here, not bound: from onSourcesChanged a binding could still hold the
        // old list. Changed while a fetch runs: fetch again once it's done.
        if (fetcher.running) {
            fetcher.again = true;
            return;
        }
        fetcher.command = ["python3", "-I", helper, JSON.stringify(sources), "45", "200"];
        fetcher.running = true;
    }

    // --- CalDAV accounts (by their place in calendar.sources) ---

    property int signingIn: -1      // the source being signed in
    property int signInFailed: -1   // the source the last sign-in failed for, and why
    property string signInError: ""
    property var savedIn: ({})      // account id -> "keyring" / "file", for the ones signed in this session

    function setSource(i: int, changes: var): void {
        const list = Config.calendar.sources ?? [];
        if (i >= 0 && i < list.length)
            Config.calendar.sources = list.map((c, j) => j === i ? Object.assign({}, c, changes) : c);
    }

    function signIn(i: int, server: string, user: string, password: string): void {
        if (login.running)
            return;
        login.index = i;
        login.server = server.trim();
        login.user = user.trim();
        login.account = Date.now().toString(36) + Math.random().toString(36).slice(2, 8);
        signingIn = i;
        signInFailed = -1;
        signInError = "";
        // (in the environment, not the command line, which every user can read)
        login.environment = {
            MOCHI_CAL_PASSWORD: password
        };
        login.command = ["python3", "-I", helper, "--login", JSON.stringify({
                server: login.server,
                user: login.user,
                account: login.account,
                label: `mochi-shell calendar (${login.user})`
            })];
        login.running = true;
    }

    // forgets the password; the server and user name stay for signing in again
    function signOut(i: int): void {
        const s = (Config.calendar.sources ?? [])[i];
        if (s?.account)
            forget(s.account);
        setSource(i, {
            account: "",
            hidden: []
        });
    }

    function remove(i: int): void {
        const list = Config.calendar.sources ?? [];
        if (list[i]?.account)
            forget(list[i].account);
        Config.calendar.sources = list.filter((c, j) => j !== i);
    }

    function forget(account: string): void {
        Quickshell.execDetached(["python3", "-I", helper, "--forget", account]);
    }

    function setHidden(i: int, href: string, hide: bool): void {
        const hidden = ((Config.calendar.sources ?? [])[i]?.hidden ?? []).filter(h => h !== href);
        setSource(i, {
            hidden: hide ? [...hidden, href] : hidden
        });
    }

    Process {
        id: login

        property int index: -1
        property string server
        property string user
        property string account

        onRunningChanged: if (!running) {
            environment = ({});
            root.signingIn = -1;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                let out;
                try {
                    out = JSON.parse(text);
                } catch (e) {
                    out = {
                        ok: false,
                        error: "the calendar helper failed (is python3 installed?)"
                    };
                }
                if (!out.ok) {
                    root.signInFailed = login.index;
                    root.signInError = out.error ?? "couldn't sign in";
                    return;
                }
                const old = (Config.calendar.sources ?? [])[login.index]?.account;
                if (old && old !== login.account)
                    root.forget(old);
                root.accounts = Object.assign({}, root.accounts, {
                    [login.account]: out.calendars ?? []
                });
                root.savedIn = Object.assign({}, root.savedIn, {
                    [login.account]: out.where
                });
                root.setSource(login.index, {
                    kind: "caldav",
                    caldav: login.server,
                    user: login.user,
                    account: login.account,
                    hidden: [],
                    url: "",
                    path: ""
                });
            }
        }
    }

    // --- reminders: a one-shot timer waits for the next one ---

    function scheduleReminder(): void {
        remind.stop();
        const ahead = Config.calendar.remind * 60000;
        if (ahead <= 0 || !remindedRead)
            return;
        const t = Date.now();
        let next = Infinity;
        for (const e of events)
            if (!e.allDay && e.start > t && !reminded[remindKey(e)])
                next = Math.min(next, e.start - ahead);
        if (next < Infinity) {
            remind.interval = Math.max(1, Math.min(86400000, next - t));
            remind.start();
        }
    }

    function sendReminders(): void {
        const t = Date.now();
        const ahead = Config.calendar.remind * 60000;
        const done = {};
        for (const k in reminded)
            if (reminded[k] > t)
                done[k] = reminded[k];
        for (const e of events) {
            const k = remindKey(e);
            if (e.allDay || done[k] || e.start <= t || e.start - ahead > t + 1000)
                continue;
            done[k] = e.start;
            Notifs.notify("Calendar", "symbol:event", e.title, [relative(e, t), timeRange(e), e.location].filter(x => x).join(" · "));
        }
        reminded = done;
        remindedFile.setText(JSON.stringify(done));
        scheduleReminder();
    }

    readonly property int remindMinutes: Config.calendar.remind

    onEventsChanged: scheduleReminder()
    onRemindMinutesChanged: scheduleReminder()
    onSourcesChanged: refresh()
    Component.onCompleted: refresh()

    FileView {
        id: remindedFile

        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/reminded.json`
        printErrors: false
        onLoaded: {
            try {
                root.reminded = JSON.parse(text()) ?? {};
            } catch (e) {}
            root.remindedRead = true;
            root.scheduleReminder();
        }
        onLoadFailed: {
            root.remindedRead = true;
            root.scheduleReminder();
        }
    }

    Timer {
        id: remind

        onTriggered: root.sendReminders()
    }

    // refresh now and then; checking every minute also catches up after suspend
    Timer {
        interval: 60000
        repeat: true
        running: root.enabled
        onTriggered: if (Date.now() - root.lastRefresh > Math.max(1, Config.calendar.refresh) * 60000)
            root.refresh()
    }

    Process {
        id: fetcher

        property bool again: false

        onRunningChanged: {
            root.loading = running;
            if (!running && again) {
                again = false;
                root.refresh();
            }
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const out = JSON.parse(text);
                    root.events = out.events ?? [];
                    root.errors = out.errors ?? [];
                    root.accounts = Object.assign({}, root.accounts, out.accounts ?? {});
                } catch (e) {
                    root.errors = ["The calendar helper failed (is python3 installed?)"];
                }
                root.lastRefresh = Date.now();
            }
        }
    }
}
