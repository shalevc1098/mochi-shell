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

        // look | motion | bar | layout | alerts | system | displays
        function open(page: string): void {
            Ui.settingsPage = page;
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
            Wall.set(path);
        }
        function random(): void {
            Wall.refresh();
            randomTimer.restart();
        }
    }

    Timer {
        id: randomTimer

        interval: 400
        onTriggered: Wall.random()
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
        target: "keepAwake"

        function toggle(): void {
            Ui.keepAwake = !Ui.keepAwake;
        }
    }
}
