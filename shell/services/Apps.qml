pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// App search for the launcher: fuzzy matching, launch counts, a calculator and a command runner.
// "/" searches files (services/Files.qml).
Singleton {
    id: root

    readonly property var apps: DesktopEntries.applications.values.filter(a => !a.noDisplay).sort((a, b) => a.name.localeCompare(b.name))
    readonly property string stateDir: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell`
    property var usage: ({})

    function score(app: var, q: string): int {
        const name = app.name.toLowerCase();
        if (name === q)
            return 1000;
        if (name.startsWith(q))
            return 900 - name.length;
        const words = name.split(/[\s\-_.]+/);
        if (words.some(w => w.startsWith(q)))
            return 700 - name.length;
        const at = name.indexOf(q);
        if (at >= 0)
            return 500 - at;
        const extra = [app.genericName, app.id, ...(app.keywords ?? [])].join(" ").toLowerCase();
        if (extra.includes(q))
            return 300;
        // in-order subsequence, fewer gaps is better
        let pos = -1, gaps = 0;
        for (const ch of q) {
            const next = name.indexOf(ch, pos + 1);
            if (next < 0)
                return -1;
            gaps += next - pos - 1;
            pos = next;
        }
        return 150 - gaps * 4;
    }

    // what the calculator knows besides + - * / % ^ and parentheses (all angles in radians)
    readonly property var mathNames: ({
            sqrt: Math.sqrt,
            cbrt: Math.cbrt,
            abs: Math.abs,
            round: Math.round,
            floor: Math.floor,
            ceil: Math.ceil,
            min: Math.min,
            max: Math.max,
            pow: Math.pow,
            exp: Math.exp,
            ln: Math.log,
            log: Math.log10,
            log2: Math.log2,
            sin: Math.sin,
            cos: Math.cos,
            tan: Math.tan,
            asin: Math.asin,
            acos: Math.acos,
            atan: Math.atan,
            pi: Math.PI,
            e: Math.E
        })

    function calculate(text: string): var {
        let e = text.trim();
        const forced = e.startsWith("=");
        if (forced)
            e = e.slice(1).trim();
        if (!e || !/^[\d\s+\-*/%^().,a-z]+$/i.test(e))
            return null;
        // only known names: nothing else can reach the evaluator
        const words = (e.match(/[a-z]\w*/gi) ?? []).map(w => w.toLowerCase()).filter(w => !/^e\d*$/.test(w) || w === "e");
        if (words.some(w => !(w in mathNames)))
            return null;
        // without "=", only things that clearly are math: "2+2", "sqrt(2)", not "2048" or "log"
        if (!forced && !/\d\s*[+\-*/%^]\s*[\d(.a-z]/i.test(e) && !/[a-z]\w*\s*\(/i.test(e))
            return null;
        // a comma separates a function's arguments; else it groups thousands where numbers are
        // written that way (1,000), or it's a decimal comma
        if (!/[a-z]\w*\s*\(/i.test(e)) {
            if (Qt.locale().decimalPoint === ".")
                e = e.replace(/(^|[^\d.,])([1-9]\d{0,2}(?:,\d{3})+)(?![\d,])/g, (m, before, n) => before + n.replace(/,/g, ""));
            e = e.replace(/,/g, ".");
        }
        e = e.replace(/\*\*/g, "^");
        // JavaScript refuses -2^2: spelled out as -1*2^2 (a power goes before the minus)
        if (e.includes("^"))
            e = e.replace(/(^|[(,+\-*])\s*-(?=\s*[\d.(a-z])/gi, "$1 -1*");
        e = e.replace(/\^/g, "**").replace(/[a-z]\w*/gi, w => /^e\d+$/i.test(w) ? w : w.toLowerCase());
        try {
            const names = Object.keys(mathNames);
            const v = Function(...names, `"use strict"; return (${e});`)(...names.map(n => mathNames[n]));
            if (typeof v === "number" && isFinite(v))
                return String(Number(v.toPrecision(12)));
        } catch (err) {}
        return null;
    }

    function search(text: string): var {
        const q = text.trim();
        const out = [];
        if (q.startsWith(";")) {
            const f = q.slice(1).trim().toLowerCase();
            // pinned ones first; history entries that are a pinned one aren't listed twice
            const history = Clip.entries.filter(e => !Clip.pinned(e));
            return [...Clip.pins, ...history].filter(e => !f || e.text.toLowerCase().includes(f)).slice(0, 80).map(e => ({
                        kind: "clip",
                        title: e.text.replace(/\s+/g, " ").slice(0, 300),
                        subtitle: e.pinned ? "Pinned" : "",
                        icon: e.image ? "image" : "content_paste",
                        entry: e
                    }));
        }
        if (q.startsWith(":")) {
            return Emoji.search(q.slice(1), 60).map(e => ({
                        kind: "emoji",
                        title: e.n.charAt(0).toUpperCase() + e.n.slice(1),
                        subtitle: `${e.g} - Enter copies`,
                        icon: e.c,
                        value: e.c
                    }));
        }
        if (q.startsWith("?")) {
            const w = q.slice(1).trim();
            return w ? [webResult(w)] : [];
        }
        if (q.startsWith("/") && Config.launcher.files) {
            const f = q.slice(1).trim();
            const where = Files.folders.map(d => Files.short(d)).join(", ");
            if (!f)
                return [hint("Type a file or folder name", `Looks in ${where}; Shift+Enter opens the folder it's in`, "folder_open")];
            if (!Files.hits.length)
                return [Files.busy ? hint("Searching...", `In ${where}`, "hourglass_top") : hint("Nothing by that name", `In ${where} (hidden folders are skipped)`, "search_off")];
            return Files.hits.map(h => ({
                        kind: "file",
                        title: h.name,
                        subtitle: h.dir,
                        icon: Files.icon(h.name, h.folder),
                        path: h.path
                    }));
        }
        if (q.startsWith(">")) {
            const cmd = q.slice(1).trim();
            out.push({
                kind: "command",
                title: cmd || "Type a command to run",
                subtitle: cmd ? "Run command" : "Runs in the background through Hyprland",
                icon: "terminal",
                command: cmd
            });
            return out;
        }
        if (Config.launcher.calculator) {
            const v = calculate(q);
            if (v !== null)
                out.push({
                    kind: "calc",
                    title: v,
                    subtitle: `${q.replace(/^=/, "").trim()} - Enter copies the result`,
                    icon: "calculate",
                    value: v
                });
        }
        if (q.startsWith("="))
            return out;
        const ql = q.toLowerCase();
        out.push(...windowResults(ql));
        out.push(...actionResults(ql));
        const scored = [];
        for (const app of apps) {
            const s = ql ? score(app, ql) : 0;
            if (s >= 0)
                scored.push({
                    app,
                    s: s + Math.min(160, (usage[app.id] ?? 0) * 8)
                });
        }
        scored.sort((a, b) => b.s - a.s || a.app.name.localeCompare(b.app.name));
        scored.slice(0, 60).forEach((r, i) => {
            out.push({
                kind: "app",
                title: r.app.name,
                subtitle: r.app.genericName || r.app.comment || "",
                icon: r.app.icon,
                app: r.app
            });
            // the best match also offers its desktop actions ("New private window", ...)
            if (i === 0 && ql && r.s >= 700)
                for (const a of (r.app.actions ?? []).slice(0, 3))
                    out.push({
                        kind: "appAction",
                        title: a.name,
                        subtitle: r.app.name,
                        icon: a.icon || r.app.icon,
                        app: r.app,
                        desktopAction: a
                    });
        });
        if (ql && Config.launcher.webSearch)
            out.push(webResult(q));
        return out;
    }

    // shell actions reachable by typing their name
    readonly property var actions: [
        { name: "Lock", note: "Lock the screen", keys: "lock screen", icon: "lock", run: () => Session.lock() },
        { name: "Sleep", note: "Suspend the computer", keys: "suspend sleep", icon: "bedtime", run: () => Session.suspend() },
        { name: "Log out", note: "End the Hyprland session", keys: "logout log out exit", icon: "logout", run: () => Session.logout() },
        { name: "Restart", note: "Reboot the computer", keys: "reboot restart", icon: "restart_alt", run: () => Session.reboot() },
        { name: "Shut down", note: "Power off the computer", keys: "shutdown power off poweroff", icon: "power_settings_new", run: () => Session.poweroff() },
        { name: "Settings", note: "mochi settings", keys: "settings preferences config mochi", icon: "settings", run: () => Ui.open("settings", "", undefined) },
        { name: "Wallpapers", note: "Pick a wallpaper", keys: "wallpaper background", icon: "wallpaper", run: () => Ui.open("wallpaper", "", undefined) },
        { name: "Keybinds", note: "Your Hyprland shortcuts", keys: "keybinds shortcuts keys cheatsheet", icon: "keyboard", run: () => Ui.open("keybinds", "", undefined) },
        { name: "Window overview", note: "All workspaces and windows", keys: "overview windows expose", icon: "overview_key", run: () => Ui.open("overview", "", undefined) },
        { name: "Clipboard history", note: "Copied text and images", keys: "clipboard paste history", icon: "content_paste", run: () => Ui.openClipboard("", undefined) },
        { name: "Record an area", note: "Screen recording", keys: "record recording screencast area region video", icon: "screen_record", run: () => Tools.toggleRecording("area") },
        { name: "Record the screen", note: "Screen recording", keys: "record recording screencast screen monitor video", icon: "screen_record", run: () => Tools.toggleRecording("screen") },
        { name: "Arrange desktop widgets", note: "Move, add and remove widgets", keys: "desktop widgets clock edit arrange", icon: "widgets", run: () => { Desktop.editing = true; } },
        { name: "Notifications", note: "Notification history", keys: "notifications history bell", icon: "notifications", run: () => Ui.open("notifications", "", undefined) },
        { name: "Copy text from the screen", note: "Pick an area to read", keys: "ocr text read scan copy screen area", icon: "document_scanner", run: () => Snip.start("copy") },
        { name: "Translate text on the screen", note: "Pick an area to translate", keys: "translate translation ocr screen area", icon: "translate", run: () => Snip.start("translate") },
        { name: "Search the screen", note: "Pick an area for Google Lens", keys: "search lens google image ocr screen area find", icon: "image_search", run: () => Snip.start("lens") },
        { name: "AI chat", note: "Ask a model (Settings > AI chat picks which)", keys: "ai chat assistant ask claude gpt gemini llm ollama", icon: "auto_awesome", run: () => Ui.open("ai", "", undefined) },
        { name: "On-screen keyboard", note: "Type by tapping the screen", keys: "osk on screen keyboard virtual touch type", icon: "keyboard", run: () => Osk.toggle("") },
        { name: "What's this song?", note: "Listen and name the music playing", keys: "shazam recognize identify song music what playing", icon: "graphic_eq", run: () => Recognize.start("") },
        { name: "What's this song? (microphone)", note: "Listen through the microphone", keys: "shazam recognize identify song music mic microphone", icon: "mic", run: () => Recognize.start("mic") },
        { name: "Do not disturb", note: "Silence notification popups", keys: "dnd do not disturb quiet notifications", icon: "do_not_disturb_on", run: () => Notifs.toggleDnd() },
        { name: "Toggle dark theme", note: "Switch between dark and light", keys: "dark light theme mode", icon: "dark_mode", run: () => Config.theme.mode = Config.theme.mode === "light" ? "dark" : "light" }
    ]

    function windowResults(q: string): var {
        if (!Config.launcher.windows || !q)
            return [];
        const out = [];
        for (const t of Hyprland.toplevels.values) {
            const appId = appIdOf(t);
            const title = t.title ?? "";
            const hay = `${title} ${appId}`.toLowerCase();
            if (!hay.includes(q))
                continue;
            const entry = entryFor(appId);
            out.push({
                kind: "window",
                title: title || appId,
                subtitle: `Switch to ${entry?.name ?? appId} - workspace ${t.workspace?.name ?? "?"}`,
                icon: iconFor(appId),
                toplevel: t
            });
        }
        return out.slice(0, 4);
    }

    function actionResults(q: string): var {
        if (!Config.launcher.actions || q.length < 2)
            return [];
        return actions.filter(a => a.name.toLowerCase().startsWith(q) || a.keys.split(" ").some(k => k.startsWith(q))).slice(0, 3).map(a => ({
                    kind: "action",
                    title: a.name,
                    subtitle: a.note,
                    icon: a.icon,
                    action: a
                }));
    }

    // a row that only says something (Enter does nothing)
    function hint(title: string, subtitle: string, icon: string): var {
        return {
            kind: "hint",
            title,
            subtitle,
            icon
        };
    }

    function webResult(q: string): var {
        return {
            kind: "web",
            title: `Search the web for "${q}"`,
            subtitle: Config.launcher.searchUrl.replace(/^https?:\/\//, "").split("/")[0],
            icon: "travel_explore",
            query: q
        };
    }

    function openWeb(q: string): void {
        Quickshell.execDetached(["xdg-open", Config.launcher.searchUrl.replace("%s", encodeURIComponent(q))]);
    }

    // Steam runs a game under a class like steam_app_252950, which no desktop entry names: the
    // shortcut Steam made for it (Exec=steam steam://rungameid/252950) has its name and icon.
    readonly property var steamGames: {
        const m = {};
        for (const e of DesktopEntries.applications.values) {
            const g = (e.execString ?? "").match(/rungameid\/(\d+)/);
            if (g)
                m[g[1]] = e;
        }
        return m;
    }

    // The desktop entry for a window's app id (use this, not DesktopEntries.heuristicLookup, for
    // windows: it knows Steam games)
    function entryFor(appId: string): var {
        if (!appId)
            return null;
        const game = appId.match(/^steam_app_(\d+)$/);
        return (game ? steamGames[game[1]] : null) ?? DesktopEntries.heuristicLookup(appId);
    }

    // Best icon for a window's app id: the desktop entry's icon, else the id itself, keeping the
    // first candidate that really exists in the icon theme. A Steam game without a shortcut
    // still has the icon Steam saved for it.
    function iconFor(appId: string): string {
        const id = appId || "";
        const entry = entryFor(id);
        const game = id.match(/^steam_app_(\d+)$/);
        for (const c of [entry?.icon, game ? `steam_icon_${game[1]}` : "", id, id.toLowerCase(), entry?.id])
            if (c && Icons.has(c))
                return c;
        return entry?.icon || id;
    }

    function appIdOf(t: var): string {
        return t?.wayland?.appId || t?.lastIpcObject?.class || t?.lastIpcObject?.initialClass || "";
    }

    function focusWindow(t: var): void {
        if (t?.wayland)
            t.wayland.activate();
        else if (t)
            Hypr.focusWindow(t);
    }

    function shellQuote(args: var): string {
        return args.map(a => `'${String(a).replace(/'/g, "'\\''")}'`).join(" ");
    }

    function launch(app: var): void {
        const u = Object.assign({}, usage);
        u[app.id] = (u[app.id] ?? 0) + 1;
        usage = u;
        usageFile.setText(JSON.stringify(u));
        let cmd = app.command;
        if (app.runInTerminal)
            cmd = [Config.launcher.terminal, "-e", ...cmd];
        let line = shellQuote(cmd);
        if (app.workingDirectory)
            line = `cd ${shellQuote([app.workingDirectory])} && ${line}`;
        // Launch through Hyprland so apps get the compositor's environment, not the shell's.
        Hypr.exec(app.workingDirectory ? `sh -c ${shellQuote([line])}` : line);
    }

    function launchAction(app: var, action: var): void {
        const line = shellQuote(action.command);
        Hypr.exec(line);
    }

    function run(command: string): void {
        if (command)
            Hypr.exec(`sh -c ${shellQuote([command])}`);
    }

    FileView {
        id: usageFile

        path: `${root.stateDir}/usage.json`
        printErrors: false
        onLoaded: {
            try {
                root.usage = JSON.parse(usageFile.text()) ?? {};
            } catch (e) {}
        }
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", root.stateDir])
}
