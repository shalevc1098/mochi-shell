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

    // (asked while it's reading: read once more after, or a quick second switch was missed)
    property bool again: false
    function refresh(): void {
        if (devices.running)
            again = true;
        else
            devices.running = true;
    }

    Process {
        id: devices

        command: ["hyprctl", "devices", "-j"]
        onExited: if (root.again) {
            root.again = false;
            Qt.callLater(root.refresh);
        }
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

        // Every wtype run (the on-screen keyboard's keys) makes a virtual keyboard that announces
        // its own keymap ("none", "error"): that isn't the layout changing, and reading it popped
        // the layout OSD on each key. A real switch is announced by the physical keyboards too.
        function onRawEvent(event: HyprlandEvent): void {
            // (a config reload can change the list of layouts)
            if (event.name === "configreloaded" || (event.name === "activelayout" && !event.data.startsWith("hl-virtual-keyboard-")))
                root.refresh();
        }
    }

    Component.onCompleted: refresh()
}
