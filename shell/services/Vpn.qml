pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// VPN connections from NetworkManager (VPN plugins and WireGuard; Tailscale has its own service and
// tile). Kept fresh by `nmcli monitor`; toggled with nmcli.
Singleton {
    id: root

    property var connections: [] // { id, name, type, active }
    readonly property var activeList: connections.filter(c => c.active)
    readonly property bool available: connections.length > 0
    readonly property bool connected: activeList.length > 0
    readonly property string label: connected ? (activeList.length === 1 ? activeList[0].name : `${activeList.length} connected`) : available ? "Off" : "None set up"
    property string busy: "" // id of the connection being switched
    property string lastUsed: ""

    function refresh(): void {
        if (!nm.running)
            nm.running = true;
    }

    function setActive(c: var, on: bool): void {
        if (!c || busy)
            return;
        busy = c.id;
        if (on)
            lastUsed = c.id;
        switcher.command = ["nmcli", "connection", on ? "up" : "down", "uuid", c.id];
        switcher.running = true;
    }

    // off if anything is connected, else connect the last used one (or the first)
    function toggle(): void {
        if (connected)
            setActive(activeList[0], false);
        else
            setActive(connections.find(c => c.id === lastUsed) ?? connections[0], true);
    }

    // nmcli -t escapes ":" inside values as "\:"
    function splitTerse(line: string): var {
        const out = [];
        let cur = "";
        for (let i = 0; i < line.length; i++) {
            const ch = line[i];
            if (ch === "\\" && i + 1 < line.length) {
                cur += line[++i];
            } else if (ch === ":") {
                out.push(cur);
                cur = "";
            } else {
                cur += ch;
            }
        }
        out.push(cur);
        return out;
    }

    Component.onCompleted: refresh()

    Process {
        id: nm

        command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE,UUID", "connection", "show"]
        stdout: StdioCollector {
            onStreamFinished: {
                const rows = [];
                for (const line of text.split("\n")) {
                    const [name, type, active, uuid] = root.splitTerse(line);
                    if (type === "vpn" || type === "wireguard")
                        rows.push({
                            id: uuid,
                            name,
                            type,
                            active: active === "yes"
                        });
                }
                root.connections = rows;
            }
        }
    }

    Process {
        id: switcher

        stderr: StdioCollector {
            id: switchErr
        }
        onExited: code => {
            const c = root.connections.find(x => x.id === root.busy);
            if (code !== 0)
                Notifs.notify("mochi-shell", "symbol:vpn_key_off", `Couldn't switch ${c?.name ?? "the VPN"}`, switchErr.text.trim().split("\n")[0].replace(/^Error: /, ""));
            root.busy = "";
            root.refresh();
        }
    }

    // NetworkManager reports every change; refresh shortly after a burst of them
    Process {
        id: monitor

        running: true
        command: Session.tied(["nmcli", "monitor"])
        stdout: SplitParser {
            onRead: debounce.restart()
        }
        onExited: retry.restart()
    }

    Timer {
        id: retry

        interval: 10000
        onTriggered: monitor.running = true
    }

    Timer {
        id: debounce

        interval: 400
        onTriggered: root.refresh()
    }
}
