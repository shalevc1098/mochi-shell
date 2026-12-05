import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.theme

// `mochi ipc call <target> <function> [args]`, e.g. `mochi ipc call launcher toggle`.
Scope {
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            Ui.toggle("launcher", "", undefined);
        }
        function open(): void {
            Ui.open("launcher", "", undefined);
        }
        function close(): void {
            Ui.close();
        }
        function clipboard(): void {
            Ui.openClipboard("", undefined);
        }
        // opened with this typed: "/" finds files, ":" emoji, "=" the calculator...
        function search(text: string): void {
            Ui.open("launcher", "", undefined);
            Ui.launcherPrefix = text;
        }
    }

    IpcHandler {
        target: "panel"

        // launcher | control | calendar | media | session | settings
        function toggle(name: string): void {
            Ui.toggle(name, "", undefined);
        }
        function close(): void {
            Ui.close();
        }
        function current(): string {
            return Ui.panel;
        }
        // open a panel on a specific monitor, e.g. `panel openOn overview DP-2`
        function openOn(name: string, screen: string): void {
            Ui.open(name, screen, undefined);
        }
    }

    IpcHandler {
        target: "settings"

        // look | motion | bar | layout | alerts | automation | system | displays
        function open(page: string): void {
            Ui.settingsPage = page;
            Ui.open("settings", "", undefined);
        }
        // Settings with this search filled in
        function search(text: string): void {
            Ui.settingsQuery = text;
            Ui.open("settings", "", undefined);
        }
    }

    IpcHandler {
        target: "overview"

        function toggle(): void {
            Ui.toggle("overview", "", undefined);
        }
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            Ui.toggle("wallpaper", "", undefined);
        }
        function set(path: string): void {
            Wall.set(path, "");
        }
        // on one screen only (its name, as in `hyprctl monitors`)
        function setOn(path: string, monitor: string): void {
            Wall.set(path, monitor);
        }
        function random(): void {
            Wall.refresh();
            randomTimer.restart();
        }
    }

    Timer {
        id: randomTimer

        interval: 400
        onTriggered: Wall.random("")
    }

    IpcHandler {
        target: "system"

        // sort: cpu | memory
        function toggle(sort: string): void {
            if (sort !== "cpu" && sort !== "memory")
                sort = "";
            // already open sorted the other way: re-sort instead of closing
            if (sort && Ui.panel === "system" && Procs.sortBy !== sort) {
                Ui.systemSort = sort;
                Procs.sortBy = sort;
                return;
            }
            Ui.systemSort = sort || "cpu";
            Ui.toggle("system", "", undefined);
        }
    }

    IpcHandler {
        target: "desktop"

        // arrange the desktop widgets (they float above windows until done)
        function edit(): void {
            Ui.close();
            Desktop.editing = true;
        }
        function done(): void {
            Desktop.editing = false;
        }
        function toggle(): void {
            Ui.close();
            Desktop.editing = !Desktop.editing;
        }
        function undo(): void {
            Desktop.undo();
        }
        function redo(): void {
            Desktop.redo();
        }
    }

    IpcHandler {
        target: "replay"

        // save the last replay.seconds (bind a key to this)
        function save(): void {
            Replay.save();
        }
        function start(): void {
            Replay.start();
        }
        function stop(): void {
            Replay.stop();
        }
        function toggle(): void {
            Replay.toggle();
        }
        function isRunning(): bool {
            return Replay.running;
        }
    }

    IpcHandler {
        target: "ai"

        function toggle(): void {
            Ui.toggle("ai", "", undefined);
        }
        // opens the chat and asks this
        function ask(question: string): void {
            Ui.open("ai", "", undefined);
            Ai.send(question);
        }
        // stops the answer being written
        function stop(): void {
            Ai.stop();
        }
        function newChat(): void {
            Ai.newChat();
        }
    }

    IpcHandler {
        target: "osk"

        // the on-screen keyboard, on the focused screen
        function toggle(): void {
            Osk.toggle("");
        }
        // ("show" is the ipc command's own word: `ipc call osk show` lists the functions)
        function open(): void {
            Osk.show("");
        }
        function hide(): void {
            Osk.hide();
        }
        function isOpen(): bool {
            return Osk.open;
        }
    }

    IpcHandler {
        target: "recognize"

        // "what's this song?": listens recognize.seconds, the answer comes as a notification
        function start(): void {
            Recognize.start("");
        }
        // through the microphone instead of what the computer plays
        function mic(): void {
            Recognize.start("mic");
        }
        function isBusy(): bool {
            return Recognize.busy;
        }
    }

    IpcHandler {
        target: "screentime"

        function toggle(): void {
            Ui.toggle("screentime", "", undefined);
        }
        // today's time per app, one per line
        function today(): string {
            return ScreenTime.totals(1).map(([a, s]) => `${a}\t${ScreenTime.format(s)}`).join("\n");
        }
    }

    IpcHandler {
        target: "calendar"

        function refresh(): void {
            Agenda.refresh();
        }
        // today's events, one per line: time, title
        function today(): string {
            return Agenda.on(new Date()).map(e => `${Agenda.timeRange(e)}\t${e.title}`).join("\n");
        }
        // the next timed event within a day: "Dentist in 20 min"
        function next(): string {
            const e = Agenda.upcoming(Date.now(), 24);
            return e ? `${e.title} ${Agenda.relative(e, Date.now())}` : "";
        }
        function errors(): string {
            return Agenda.errors.join("\n");
        }
    }

    IpcHandler {
        target: "switcher"

        // Alt + Tab: open on the window before this one, then move along
        function next(): void {
            Switcher.next();
        }
        // Alt + Shift + Tab
        function prev(): void {
            Switcher.prev();
        }
        // switch to the selected window (letting go of Alt does this too)
        function commit(): void {
            Switcher.commit();
        }
        function cancel(): void {
            Switcher.cancel();
        }
    }

    IpcHandler {
        target: "profiles"

        // the saved setups, one per line
        function list(): string {
            return Profiles.names.join("\n");
        }
        // switch to one (what you had is kept: undo brings it back)
        function apply(name: string): void {
            Profiles.apply(name);
        }
        // save what you have under a name (over an existing one too)
        function save(name: string): void {
            Profiles.save(name);
        }
        function undo(): void {
            Profiles.undo();
        }
    }

    IpcHandler {
        target: "plugins"

        // the plugins found, one per line: folder, name, what they add (or why they don't load)
        function list(): string {
            return Plugins.list.map(p => `${p.id}\t${p.name}\t${p.error ? `error: ${p.error}` : [p.bar ? "bar" : "", p.desktop ? "desktop" : ""].filter(s => s).join(",")}`).join("\n");
        }
        // restart mochi, picking up every plugin file
        function reload(): void {
            Plugins.reload();
        }
    }

    IpcHandler {
        target: "record"

        // mode: area | screen | "" (= tools.recordMode); stops a running recording instead
        function toggle(mode: string): void {
            Tools.toggleRecording(mode);
        }
        function isRecording(): bool {
            return Tools.recording;
        }
    }

    IpcHandler {
        target: "keybinds"

        function toggle(): void {
            Ui.toggle("keybinds", "", undefined);
        }
    }

    IpcHandler {
        target: "lock"

        // locks with the built-in lock screen, whatever session.lock says
        function lock(): void {
            Ui.afterClose(() => Lock.lock());
        }
        function preview(): void {
            Ui.afterClose(() => Lock.startPreview());
        }
        // closes the preview (what Escape does in it)
        function endPreview(): void {
            if (Lock.preview)
                Lock.finish();
        }
        function isLocked(): bool {
            return Lock.locked;
        }
    }

    IpcHandler {
        target: "session"

        function toggle(): void {
            Ui.toggle("session", "", undefined);
        }
        function lock(): void {
            Session.lock();
        }
    }

    IpcHandler {
        target: "notifs"

        function toggle(): void {
            Ui.toggle("notifications", "", undefined);
        }
        function toggleDnd(): void {
            Notifs.toggleDnd();
        }
        function clear(): void {
            Notifs.clear();
        }
        function test(summary: string, body: string): void {
            Notifs.test(summary, body);
        }
        // clear one app's notifications
        function clearApp(appName: string): void {
            Notifs.clearApp(appName);
        }
        // show a notification in mochi itself (works even when another app owns notifications)
        function send(appName: string, icon: string, summary: string, body: string): void {
            Notifs.notify(appName, icon, summary, body);
        }
    }

    IpcHandler {
        target: "volume"

        function up(): void {
            Audio.step(1);
        }
        function down(): void {
            Audio.step(-1);
        }
        function mute(): void {
            Audio.toggleMute();
        }
        function micMute(): void {
            Audio.toggleMicMute();
        }
    }

    IpcHandler {
        target: "brightness"

        // the focused monitor (every monitor when linked) up / down a step, with the popup
        function up(): void {
            Brightness.step(1, "");
        }
        function down(): void {
            Brightness.step(-1, "");
        }
        // 0-100
        function set(percent: real): void {
            const mon = Brightness.monitors.find(m => m.name === Ui.focusedScreen()) ?? Brightness.monitors[0];
            if (mon)
                Brightness.nudge(mon.name, percent / 100);
        }
    }

    IpcHandler {
        target: "displays"

        // show each monitor's name on it for a moment
        function identify(): void {
            Displays.identify();
        }
    }

    IpcHandler {
        target: "notes"

        // open or close the notes panel on a tab: todo | notes ("" = the last one)
        function toggle(page: string): void {
            // already open on another tab: go to that tab instead of closing
            if (page && Ui.panel === "notes" && Ui.notesPage !== page) {
                Ui.notesPage = page;
                return;
            }
            if (page)
                Ui.notesPage = page;
            Ui.toggle("notes", "", undefined);
        }
        // add a to-do
        function add(text: string): void {
            Notes.addTodo(text);
        }
        // add a note
        function note(text: string): void {
            Notes.addNote(text);
        }
    }

    IpcHandler {
        target: "clock"

        // open or close the clock panel on a tab: alarms | timers | stopwatch ("" = the last one)
        function toggle(page: string): void {
            // already open on another tab: go to that tab instead of closing
            if (page && Ui.panel === "clock" && Ui.clockPage !== page) {
                Ui.clockPage = page;
                return;
            }
            if (page)
                Ui.clockPage = page;
            Ui.toggle("clock", "", undefined);
        }
        // start a timer: "5m", "1h30m", "90s", "1:30"; returns what it understood
        function timer(length: string): string {
            const ms = Timers.parseDuration(length);
            if (ms <= 0)
                return `not a length: ${length}`;
            Timers.addTimer(ms, "");
            return `${Timers.describe(ms)} timer started`;
        }
        // add a one-time alarm: "07:30" (24-hour)
        function alarm(time: string): string {
            const m = (time ?? "").trim().match(/^(\d{1,2}):(\d{2})$/);
            if (!m || Number(m[1]) > 23 || Number(m[2]) > 59)
                return `not a time: ${time}`;
            Timers.addAlarm(Number(m[1]), Number(m[2]));
            return `alarm set for ${m[1].padStart(2, "0")}:${m[2]}`;
        }
        function stopwatch(): void {
            Timers.toggleStopwatch();
        }
        // whatever is ringing: stop it, or snooze it / give the timer another minute
        function stop(): void {
            Timers.stopRinging();
        }
        function snooze(): void {
            Timers.again();
        }
    }

    IpcHandler {
        target: "snip"

        // pick an area of the screen, then: show its text (with translate / search buttons)
        function text(): void {
            Snip.start("text");
        }
        // copy the text in it
        function copy(): void {
            Snip.start("copy");
        }
        // translate the text in it
        function translate(): void {
            Snip.start("translate");
        }
        // search the web for the text in it
        function search(): void {
            Snip.start("search");
        }
        // search for the picture itself with Google Lens
        function lens(): void {
            Snip.start("lens");
        }
    }

    IpcHandler {
        target: "theme"

        function regenerate(): void {
            Colors.regenerate();
        }
        function toggleMode(): void {
            Config.theme.mode = Config.theme.mode === "light" ? "dark" : "light";
        }
        // dark | light (anything else is ignored: it ended up in the config as the mode)
        function setMode(mode: string): void {
            if (mode === "dark" || mode === "light")
                Config.theme.mode = mode;
        }
        function setWallpaper(path: string): void {
            Config.theme.wallpaper = path;
        }
    }

    IpcHandler {
        target: "rules"

        // the automation rules applying right now, by name (one per line)
        function active(): string {
            return Rules.activeRules.map(r => r.name || "(unnamed)").join("\n");
        }
    }

    IpcHandler {
        target: "keepAwake"

        function toggle(): void {
            Ui.keepAwake = !Ui.keepAwake;
        }
    }
}
