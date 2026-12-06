pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Tailscale: the connection and the tailnet's devices, from `tailscale status --json`. Read at
// startup and when the control center opens, then every 5 s while it's open: nothing runs otherwise.
// Switching it needs the user to be Tailscale's operator (`sudo tailscale set --operator=$USER`).
Singleton {
    id: root

    property bool available: false // installed, and tailscaled answered
    property string backend: "" // Running | Stopped | NeedsLogin | Starting...
    readonly property bool connected: backend === "Running"
    property var me: null
    property var peers: [] // the other devices: online first, then by name
    property bool lanAccess: false
    property string busy: "" // up | down | exit | lan while a command runs
    property string error: ""

    readonly property var exitNodes: peers.filter(p => p.exitOption)
    readonly property var exitNode: peers.find(p => p.exitNode) ?? null
    readonly property int online: peers.filter(p => p.online).length
    readonly property string label: !connected ? (backend === "NeedsLogin" ? "Signed out" : "Off") : exitNode ? `Through ${exitNode.name}` : `${online} online`
    readonly property bool watching: Ui.panel === "control"

    function refresh(): void {
        if (!status.running)
            status.running = true;
    }

    function setUp(on: bool): void {
        run(on ? "up" : "down", ["tailscale", on ? "up" : "down"]);
    }
    // "" stops using one
    function useExitNode(ip: string): void {
        run("exit", ["tailscale", "set", `--exit-node=${ip}`]);
    }
    function setLanAccess(on: bool): void {
        run("lan", ["tailscale", "set", `--exit-node-allow-lan-access=${on}`]);
    }

    function run(what: string, command: var): void {
        if (busy)
            return;
        busy = what;
        error = "";
        action.command = command;
        action.running = true;
    }

    function device(p: var, mine: bool): var {
        const dns = String(p.DNSName ?? "").replace(/\.$/, "");
        const ips = p.TailscaleIPs ?? [];
        return {
            key: p.PublicKey ?? p.ID ?? dns,
            name: dns.split(".")[0] || p.HostName || "?",
            dns: dns,
            ip: ips.find(a => !a.includes(":")) ?? ips[0] ?? "",
            os: p.OS ?? "",
            online: p.Online === true,
            exitNode: p.ExitNode === true,
            exitOption: p.ExitNodeOption === true,
            mine: mine,
            active: p.Active === true, // traffic lately: a direct path (CurAddr) or a relay
            direct: !!p.CurAddr,
            relay: p.Relay ?? "",
            lastSeen: Date.parse(p.LastSeen ?? "") || 0
        };
    }

    function parse(text: string): void {
        let s;
        try {
            s = JSON.parse(text);
        } catch (e) {
            // not installed, or tailscaled isn't running: nothing old stays on show
            available = false;
            backend = "";
            me = null;
            peers = [];
            return;
        }
        available = true;
        backend = s.BackendState ?? "";
        const myUser = s.Self?.UserID;
        me = s.Self ? device(s.Self, true) : null;
        peers = Object.values(s.Peer ?? {}).map(p => device(p, p.UserID === myUser)).sort((a, b) => (b.online - a.online) || a.name.localeCompare(b.name));
        // the LAN access switch only matters (and only shows) while an exit node is in use
        if (exitNode && !prefs.running)
            prefs.running = true;
    }

    onWatchingChanged: if (watching)
        refresh()
    Component.onCompleted: refresh()

    Process {
        id: status

        // not installed: no warning in the log, just no Tailscale tile
        command: ["sh", "-c", "command -v tailscale >/dev/null && exec tailscale status --json"]
        stdout: StdioCollector {
            onStreamFinished: root.parse(text)
        }
    }

    Process {
        id: prefs

        command: ["tailscale", "debug", "prefs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.lanAccess = JSON.parse(text).ExitNodeAllowLANAccess === true;
                } catch (e) {}
            }
        }
    }

    Process {
        id: action

        stderr: StdioCollector {
            id: actionErr
        }
        onExited: code => {
            root.busy = "";
            if (code !== 0) {
                const why = actionErr.text.trim();
                root.error = /access denied/i.test(why) ? "Not allowed: run sudo tailscale set --operator=$USER once" : why.split("\n")[0] || `tailscale failed (exit code ${code})`;
            }
            root.refresh();
        }
    }

    Timer {
        interval: 5000
        running: root.watching && root.available
        repeat: true
        onTriggered: root.refresh()
    }
}
