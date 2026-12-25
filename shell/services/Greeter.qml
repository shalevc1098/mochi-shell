pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import qs.config
import qs.theme

// The login screen's side (greeter.qml, run by greetd): who can log in, the desktop sessions,
// and the greetd conversation. Each user's look (colors, wallpaper, picture) comes from what
// their own mochi left in <dir>/users/<name> (services/GreeterSync.qml): the greeter runs as its
// own user and can't read their home.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("MOCHI_GREETER_DIR") || "/var/lib/mochi-greeter"
    readonly property string stateFile: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/greeter.json`

    property var users: [] // [{ name, display }]
    property var sessions: [] // [{ name, exec, desktop }]
    property int userIndex: 0
    property int sessionIndex: 0
    readonly property var user: users[userIndex] ?? null
    readonly property var session: sessions[sessionIndex] ?? null
    readonly property string userDir: user ? `${dir}/users/${user.name}` : ""

    // a question PAM asks after the password (a code, "7 + 2:"...): the field asks it next
    property string prompt: ""
    property bool echo: false
    property bool awaiting: false
    property bool busy: false
    property bool leaving: false
    property string message: ""
    property bool error: false
    property string pending: ""

    signal failed

    function pickUser(i: int): void {
        if (busy || i < 0 || i >= users.length)
            return;
        reset();
        userIndex = i;
    }

    function reset(): void {
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        prompt = "";
        echo = false;
        awaiting = false;
        pending = "";
        message = "";
        error = false;
    }

    function submit(text: string): void {
        if (!user || busy)
            return;
        busy = true;
        error = false;
        message = "";
        if (awaiting) {
            // answering a follow-up question
            awaiting = false;
            prompt = "";
            Greetd.respond(text);
        } else {
            // the first question is the password: answered with what was typed, like the lock
            if (Greetd.state !== GreetdState.Inactive)
                Greetd.cancelSession();
            pending = text;
            Greetd.createSession(user.name);
        }
    }

    function launch(): void {
        const s = session;
        // a session file's Exec is a command line; field codes (%U...) mean nothing here
        const line = s ? s.exec.replace(/%[a-zA-Z]/g, "").trim() : "sh -l";
        // (one with quotes is left to sh: split at the spaces, a quoted argument came apart)
        const command = /["'\\]/.test(line) ? ["sh", "-c", `exec ${line}`] : line.split(/\s+/);
        const env = ["XDG_SESSION_TYPE=wayland"];
        if (s?.desktop)
            env.push(`XDG_CURRENT_DESKTOP=${s.desktop}`, `XDG_SESSION_DESKTOP=${s.desktop.split(":")[0]}`);
        remember.setText(JSON.stringify({
            user: user?.name ?? "",
            session: s?.name ?? ""
        }));
        leaving = true;
        // greetd starts the session once this greeter (and its compositor) exits: Quickshell
        // quits right after, and the wrapper script closes Hyprland
        Greetd.launch(command, env, true);
    }

    Connections {
        target: Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (!responseRequired) {
                root.message = message;
                root.error = error;
                return;
            }
            if (root.pending !== "") {
                Greetd.respond(root.pending);
                root.pending = "";
                return;
            }
            root.prompt = message.trim().replace(/:$/, "");
            root.echo = echoResponse;
            root.awaiting = true;
            root.busy = false;
        }
        function onAuthFailure(message: string): void {
            root.busy = false;
            root.awaiting = false;
            root.prompt = "";
            root.pending = "";
            root.message = message || "That didn't work. Try again.";
            root.error = true;
            root.failed();
        }
        function onReadyToLaunch(): void {
            root.launch();
        }
        function onError(error: string): void {
            root.busy = false;
            root.awaiting = false;
            root.prompt = "";
            root.pending = "";
            root.message = error;
            root.error = true;
            root.failed();
        }
    }

    // people who can log in: regular accounts (uid 1000+) with a real shell. MOCHI_GREETER_PASSWD
    // points it at a stand-in list (greetd's fakegreet only lets "user" in)
    FileView {
        path: Quickshell.env("MOCHI_GREETER_PASSWD") || "/etc/passwd"
        onLoaded: {
            const list = [];
            for (const line of text().split("\n")) {
                const f = line.split(":");
                const uid = Number(f[2]);
                if (f.length < 7 || uid < 1000 || uid >= 60000 || /(nologin|false)$/.test(f[6]))
                    continue;
                list.push({
                    name: f[0],
                    display: f[4].split(",")[0] || f[0]
                });
            }
            root.users = list;
            root.restore();
        }
    }

    // the desktop sessions, from the NixOS module's list or the usual data dirs
    Process {
        running: true
        command: {
            const fromEnv = Quickshell.env("MOCHI_GREETER_SESSIONS");
            const dirs = fromEnv ? fromEnv.split(":") : [...(Quickshell.env("XDG_DATA_DIRS") || "/usr/local/share:/usr/share").split(":").map(d => `${d}/wayland-sessions`), "/run/current-system/sw/share/wayland-sessions"];
            return ["sh", "-c", 'for d in "$@"; do for f in "$d"/*.desktop; do [ -f "$f" ] || continue; echo "@@"; grep -E "^(Name|Exec|DesktopNames|Hidden|NoDisplay)=" "$f"; done; done', "sh", ...dirs];
        }
        stdout: StdioCollector {
            onStreamFinished: {
                const list = [];
                for (const block of text.split("@@\n")) {
                    const e = {};
                    for (const line of block.split("\n")) {
                        const i = line.indexOf("=");
                        if (i > 0 && !(line.slice(0, i) in e))
                            e[line.slice(0, i)] = line.slice(i + 1).trim();
                    }
                    if (!e.Name || !e.Exec || e.Hidden === "true" || e.NoDisplay === "true" || list.some(s => s.name === e.Name))
                        continue;
                    list.push({
                        name: e.Name,
                        exec: e.Exec,
                        desktop: (e.DesktopNames ?? "").replace(/;/g, ":").replace(/:$/, "")
                    });
                }
                root.sessions = list;
                root.restore();
            }
        }
    }

    // who logged in last, and with which session
    FileView {
        id: remember

        path: root.stateFile
        printErrors: false
        onLoaded: root.restore()
    }

    function restore(): void {
        let last = {};
        try {
            last = JSON.parse(remember.text() || "{}");
        } catch (e) {}
        const u = users.findIndex(x => x.name === last.user);
        if (u >= 0 && !busy)
            userIndex = u;
        const s = sessions.findIndex(x => x.name === last.session);
        if (s >= 0)
            sessionIndex = s;
    }

    // the chosen user's look: their palette fades in when you switch users
    FileView {
        path: root.userDir ? `${root.userDir}/theme.json` : ""
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const t = JSON.parse(text());
                Config.modeOverride = t.mode === "light" ? "light" : "dark";
                Colors.apply(t.palette);
            } catch (e) {}
        }
    }
}
