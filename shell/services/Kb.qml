pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Active keyboard layout of Hyprland's main keyboard.
Singleton {
    id: root

    property var layouts: [] // e.g. ["us", "il"]
    property int index: 0
    property string keymap: ""
    readonly property string code: (layouts[index] ?? "").toUpperCase()

    function next(): void {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "current", "next"]);
    }

    function refresh(): void {
        devices.running = true;
    }

    Process {
        id: devices

        command: ["hyprctl", "devices", "-j"]
        stdout: StdioCollector {
            id: out

            onStreamFinished: {
                try {
                    const kbs = JSON.parse(out.text).keyboards;
                    const kb = kbs.find(k => k.main) ?? kbs[0];
                    root.layouts = (kb.layout ?? "").split(",").map(s => s.trim());
                    root.index = kb.active_layout_index ?? 0;
                    root.keymap = kb.active_keymap ?? "";
                } catch (e) {}
            }
        }
    }

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "activelayout")
                root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
