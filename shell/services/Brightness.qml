pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// External monitor brightness over DDC/CI: read by helpers/brightness.py, set with ddcutil. Slow
// hardware, so writes are debounced and only the latest value per monitor is sent.
Singleton {
    id: root

    property var monitors: [] // { bus, name, model, value (0..1) }
    property var queue: ({})
    readonly property bool available: monitors.length > 0

    function detect(): void {
        if (Config.brightness.enabled)
            detectProc.running = true;
    }

    // a change from keys or scrolling, which the popup shows (not the control center slider)
    signal adjusted(string name, real value)

    // brightness keys: the focused monitor (all of them when linked), up or down a step
    function step(direction: int, name: string): void {
        const mon = monitors.find(m => m.name === (name || Ui.focusedScreen())) ?? monitors[0];
        if (mon)
            nudge(mon.name, mon.value + direction * Config.brightness.step);
    }

    function nudge(name: string, value: real): void {
        set(name, value);
        adjusted(name, Math.max(0, Math.min(1, value)));
    }

    function set(name: string, value: real): void {
        const v = Math.max(0, Math.min(1, value));
        monitors = monitors.map(m => (Config.brightness.linked || m.name === name) ? Object.assign({}, m, {
                value: v
            }) : m);
        const q = Object.assign({}, queue);
        for (const m of monitors)
            if (Config.brightness.linked || m.name === name)
                q[m.bus] = Math.round(v * 100);
        queue = q;
        flush.restart();
    }

    Timer {
        id: flush

        interval: 250
        onTriggered: {
            if (writer.running) {
                restart();
                return;
            }
            const cmds = Object.entries(root.queue).map(([bus, v]) => `ddcutil --noverify --sleep-multiplier 0.3 -b ${Number(bus)} setvcp 10 ${Number(v)}`);
            root.queue = {};
            if (cmds.length) {
                writer.command = ["sh", "-c", cmds.join(" & ") + "; wait"];
                writer.running = true;
            }
        }
    }

    Process {
        id: writer
    }

    Process {
        id: detectProc

        // (ddcutil where the helper finds no monitor, or can't tell two apart)
        command: ["sh", "-c", 'python3 -I "$1" 2>/dev/null || { ddcutil detect --brief 2>/dev/null; echo; for b in $(ddcutil detect --brief 2>/dev/null | sed -n "s|.*/dev/i2c-\\([0-9]*\\).*|\\1|p"); do echo "VCP $b $(ddcutil -b $b getvcp 10 --brief 2>/dev/null)"; done; }', "sh", `${Quickshell.shellDir}/helpers/brightness.py`]
        stdout: StdioCollector {
            id: det

            onStreamFinished: {
                const list = [];
                for (const block of det.text.split(/\n(?=Display )/)) {
                    const bus = block.match(/i2c-(\d+)/)?.[1];
                    const conn = block.match(/DRM connector:\s+card\d+-(\S+)/)?.[1];
                    const model = block.match(/Monitor:\s+[^:]*:([^:]+):/)?.[1] ?? "";
                    if (bus && conn)
                        list.push({
                            bus,
                            name: conn,
                            model,
                            value: 0.5
                        });
                }
                for (const line of det.text.split("\n")) {
                    const m = line.match(/^VCP (\d+) VCP 10 C (\d+) (\d+)/);
                    if (!m)
                        continue;
                    const mon = list.find(x => x.bus === m[1]);
                    if (mon)
                        mon.value = Number(m[2]) / Math.max(1, Number(m[3]));
                }
                root.monitors = list;
            }
        }
    }

    // The bar and the desktop widgets go first at startup: ddcutil, where it's needed, keeps mochi's
    // windows from opening on NVIDIA.
    Timer {
        running: Ui.started
        interval: 1000
        onTriggered: root.detect()
    }
}
