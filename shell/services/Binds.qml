pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Keybinds for the cheatsheet. With a Lua Hyprland config the binds are read straight from the
// config files (hyprctl only reports opaque ids there); otherwise `hyprctl binds -j` is used.
Singleton {
    id: root

    property var binds: [] // { keys: [..], action: string, group: string }

    function refresh(): void {
        if (Hyprland.usingLua)
            lua.running = true;
        else
            classic.running = true;
    }

    function prettyKey(k: string): string {
        const map = {
            "SUPER": "Super",
            "SHIFT": "Shift",
            "CTRL": "Ctrl",
            "CONTROL": "Ctrl",
            "ALT": "Alt",
            "Return": "Enter",
            "BracketLeft": "[",
            "BracketRight": "]",
            "mouse:272": "Left click",
            "mouse:273": "Right click",
            "mouse_down": "Scroll down",
            "mouse_up": "Scroll up",
            "Page_Up": "Page Up",
            "Page_Down": "Page Down",
            "Print": "Print Screen",
            "Escape": "Esc"
        };
        if (map[k])
            return map[k];
        const xf = k.match(/^XF86(Audio|MonBrightness)?(.*)$/);
        if (xf)
            return (xf[2] || k).replace(/([a-z])([A-Z])/g, "$1 $2");
        return k.length === 1 ? k.toUpperCase() : k;
    }

    function shortCmd(cmd: string): string {
        return cmd.replace(/\/nix\/store\/[a-z0-9]{32}-([^/\s]+)(\/[^\s]*)?/g, (m, name, rest) => rest ? rest.slice(rest.lastIndexOf("/") + 1) : name.replace(/\.sh$/, "")).replace(/\s+/g, " ").trim();
    }

    // turn "hl.dsp.window.move({ workspace = "r+1" })" into words
    function describe(expr: string): var {
        let m = expr.match(/hl\.dsp\.exec_cmd\(\s*"((?:[^"\\]|\\.)*)"/);
        if (m) {
            const cmd = shortCmd(m[1].replace(/\\"/g, '"'));
            const ws = cmd.match(/workspace_action (workspace|movetoworkspacesilent) (\d+)/);
            if (ws)
                return {
                    action: ws[1] === "workspace" ? `Go to workspace ${ws[2]}` : `Move window to workspace ${ws[2]}`,
                    group: "Workspaces"
                };
            return {
                action: `Run ${cmd}`,
                group: "Apps & commands"
            };
        }
        m = expr.match(/hl\.dsp\.([\w.]+)\(\s*(\{[^}]*\})?/);
        if (!m)
            return {
                action: expr.trim(),
                group: "Other"
            };
        const fn = m[1];
        const args = {};
        (m[2] ?? "").replace(/(\w+)\s*=\s*("([^"]*)"|[\w.]+)/g, (_, k, v, q) => args[k] = q ?? v);
        const dir = {
            l: "left",
            r: "right",
            u: "up",
            d: "down"
        };
        const wsName = w => w.startsWith("r+") || w.startsWith("+") ? "next" : w.startsWith("r-") || w.startsWith("-") ? "previous" : w.startsWith("m+") ? "next on monitor" : w.startsWith("m-") ? "previous on monitor" : w;
        switch (fn) {
        case "focus":
            if (args.direction)
                return {
                    action: `Focus ${dir[args.direction] ?? args.direction}`,
                    group: "Windows"
                };
            if (args.workspace)
                return {
                    action: `Go to ${wsName(args.workspace)} workspace`,
                    group: "Workspaces"
                };
            break;
        case "window.move":
            if (args.direction)
                return {
                    action: `Move window ${dir[args.direction] ?? args.direction}`,
                    group: "Windows"
                };
            if (args.workspace)
                return {
                    action: `Move window to ${wsName(args.workspace)} workspace`,
                    group: "Workspaces"
                };
            break;
        case "window.close":
            return {
                action: "Close window",
                group: "Windows"
            };
        case "window.float":
            return {
                action: "Toggle floating",
                group: "Windows"
            };
        case "window.fullscreen":
            return {
                action: args.mode === "maximized" ? "Maximize" : "Fullscreen",
                group: "Windows"
            };
        case "window.fullscreen_state":
            return {
                action: "Fake fullscreen",
                group: "Windows"
            };
        case "window.drag":
            return {
                action: "Drag window",
                group: "Windows"
            };
        case "window.resize":
            return {
                action: "Resize window",
                group: "Windows"
            };
        }
        const words = fn.replace(/[._]/g, " ");
        const extra = Object.entries(args).map(([k, v]) => `${k} ${v}`).join(", ");
        return {
            action: (words.charAt(0).toUpperCase() + words.slice(1)) + (extra ? ` (${extra})` : ""),
            group: "Other"
        };
    }

    function parseLua(text: string): void {
        const out = [];
        for (const line of text.split("\n")) {
            const m = line.match(/hl\.bind\(\s*"([^"]+)"\s*,\s*(.*)$/);
            if (!m || line.trim().startsWith("--"))
                continue;
            const d = describe(m[2]);
            out.push({
                keys: m[1].split("+").map(k => prettyKey(k.trim())),
                action: d.action,
                group: d.group
            });
        }
        root.binds = out;
    }

    Process {
        id: lua

        command: ["sh", "-c", "find -L \"${XDG_CONFIG_HOME:-$HOME/.config}/hypr\" -name '*.lua' -exec cat {} + 2>/dev/null"]
        stdout: StdioCollector {
            id: luaOut

            onStreamFinished: root.parseLua(luaOut.text)
        }
    }

    Process {
        id: classic

        command: ["hyprctl", "binds", "-j"]
        stdout: StdioCollector {
            id: classicOut

            onStreamFinished: {
                try {
                    const mods = [[64, "Super"], [4, "Ctrl"], [8, "Alt"], [1, "Shift"]];
                    // mochi's own runtime binds (LockKeys) aren't the user's shortcuts
                    root.binds = JSON.parse(classicOut.text).filter(b => b.arg !== "mochi-lockkeys").map(b => ({
                                keys: [...mods.filter(([bit]) => b.modmask & bit).map(([, n]) => n), root.prettyKey(b.key)],
                                action: b.description || `${b.dispatcher} ${root.shortCmd(b.arg ?? "")}`.trim(),
                                group: b.dispatcher === "exec" ? "Apps & commands" : b.dispatcher.includes("workspace") ? "Workspaces" : "Windows"
                            }));
                } catch (e) {}
            }
        }
    }
}
