pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.I3

// Which compositor mochi runs under, and what the everyday parts need from it, in one shape:
// workspaces, the focused screen, launching apps, logging out, screens off. Hyprland is read
// through Quickshell.Hyprland (Hyprland-only features keep using it directly); Niri through
// `niri msg --json event-stream`; Sway (and i3) through Quickshell.I3.
Singleton {
    id: root

    readonly property string kind: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ? "hyprland" : Quickshell.env("NIRI_SOCKET") ? "niri" : Quickshell.env("SWAYSOCK") || Quickshell.env("I3SOCK") ? "sway" : "other"
    readonly property bool hyprland: kind === "hyprland"
    readonly property bool niri: kind === "niri"
    readonly property bool sway: kind === "sway"

    // [{ id: the number on the bar, output, windows: how many, urgent }]. Niri numbers its
    // workspaces per screen (1, 2... on each); Hyprland's and Sway's numbers are global.
    readonly property var workspaces: hyprland ? Hyprland.workspaces.values.map(ws => ({
                id: ws.id,
                output: ws.monitor?.name ?? "",
                windows: ws.toplevels.values.length,
                urgent: false
            })) : niri ? niriState.workspaces : sway ? I3.workspaces.values.filter(ws => ws.number > 0).map(ws => ({
                id: ws.number,
                output: ws.monitor?.name ?? "",
                // sway describes what a workspace holds ("H[kitty firefox]"); empty ones have none
                windows: ws.lastIpcObject?.representation ? 1 : 0,
                urgent: ws.urgent
            })) : []

    // output name -> the workspace showing there
    readonly property var active: {
        const m = {};
        if (hyprland) {
            for (const mon of Hyprland.monitors.values)
                m[mon.name] = mon.activeWorkspace?.id ?? 1;
        } else if (niri) {
            return niriState.active;
        } else if (sway) {
            for (const ws of I3.workspaces.values)
                if (ws.active && ws.monitor)
                    m[ws.monitor.name] = ws.number;
        }
        return m;
    }

    readonly property string focusedOutput: hyprland ? Hyprland.focusedMonitor?.name ?? "" : niri ? niriState.focusedOutput : sway ? I3.focusedMonitor?.name ?? "" : ""

    function activeOn(output: string): int {
        return active[output] ?? 1;
    }

    // `output`: the screen whose bar was clicked (Niri and Sway focus it first)
    function focusWorkspace(id: int, output: string): void {
        if (hyprland)
            Hypr.focusWorkspace(id);
        else if (niri)
            Quickshell.execDetached(["sh", "-c", 'if [ -n "$1" ]; then niri msg action focus-monitor "$1"; fi; niri msg action focus-workspace "$2"', "sh", output && output !== focusedOutput ? output : "", String(id)]);
        else if (sway)
            I3.dispatch(`${output && output !== focusedOutput ? `focus output "${output}"; ` : ""}workspace number ${id}`);
    }

    // starts a shell command the way the compositor starts things (its environment)
    function launch(cmd: string): void {
        if (niri)
            Quickshell.execDetached(["niri", "msg", "action", "spawn", "--", "sh", "-c", cmd]);
        else
            Quickshell.execDetached(["sh", "-c", cmd]);
    }

    function exit(): void {
        if (niri)
            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
        else if (sway)
            I3.dispatch("exit");
    }

    function dpms(on: bool): void {
        if (niri)
            Quickshell.execDetached(["niri", "msg", "action", on ? "power-on-monitors" : "power-off-monitors"]);
        else if (sway)
            I3.dispatch(`output * power ${on ? "on" : "off"}`);
    }

    // --- Niri: its event stream sends the whole state first, then every change ---
    QtObject {
        id: niriState

        property var rawWorkspaces: [] // as niri sends them
        property var windows: ({}) // id -> window
        property var workspaces: []
        property var active: ({})
        property string focusedOutput: ""

        function update(): void {
            const count = {};
            for (const id in windows) {
                const w = windows[id].workspace_id;
                if (w !== null && w !== undefined)
                    count[w] = (count[w] ?? 0) + 1;
            }
            const act = {};
            let focused = focusedOutput;
            workspaces = rawWorkspaces.map(ws => {
                if (ws.is_active && ws.output)
                    act[ws.output] = ws.idx;
                if (ws.is_focused && ws.output)
                    focused = ws.output;
                return {
                    id: ws.idx,
                    output: ws.output ?? "",
                    windows: count[ws.id] ?? 0,
                    urgent: ws.is_urgent ?? false
                };
            });
            active = act;
            focusedOutput = focused;
        }

        function event(line: string): void {
            let e = null;
            try {
                e = JSON.parse(line);
            } catch (err) {
                return;
            }
            if (e.WorkspacesChanged) {
                rawWorkspaces = e.WorkspacesChanged.workspaces;
            } else if (e.WorkspaceActivated) {
                const a = e.WorkspaceActivated;
                const out = rawWorkspaces.find(ws => ws.id === a.id)?.output;
                rawWorkspaces = rawWorkspaces.map(ws => Object.assign({}, ws, {
                    is_active: ws.id === a.id || (ws.output !== out && ws.is_active),
                    is_focused: a.focused ? ws.id === a.id : ws.is_focused
                }));
            } else if (e.WorkspaceUrgencyChanged) {
                const u = e.WorkspaceUrgencyChanged;
                rawWorkspaces = rawWorkspaces.map(ws => ws.id === u.id ? Object.assign({}, ws, {
                    is_urgent: u.urgent
                }) : ws);
            } else if (e.WindowsChanged) {
                const w = {};
                for (const win of e.WindowsChanged.windows)
                    w[win.id] = win;
                windows = w;
            } else if (e.WindowOpenedOrChanged) {
                const win = e.WindowOpenedOrChanged.window;
                const w = Object.assign({}, windows);
                w[win.id] = win;
                windows = w;
            } else if (e.WindowClosed) {
                const w = Object.assign({}, windows);
                delete w[e.WindowClosed.id];
                windows = w;
            } else {
                return;
            }
            update();
        }
    }

    Process {
        id: niriEvents

        running: root.niri
        command: Session.tied(["niri", "msg", "--json", "event-stream"])
        stdout: SplitParser {
            onRead: line => niriState.event(line)
        }
        // niri restarted (or the stream broke): listen again in a moment
        onExited: if (root.niri)
            niriRetry.restart()
    }

    Timer {
        id: niriRetry

        interval: 2000
        onTriggered: niriEvents.running = true
    }

    // Sway's workspace events don't cover a window opening or closing: re-read them on window events
    LazyLoader {
        active: root.sway

        I3IpcListener {
            subscriptions: ["window"]
            onIpcEvent: I3.refreshWorkspaces()
        }
    }
}
