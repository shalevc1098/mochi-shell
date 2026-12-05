pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Caps / Num Lock state, read from the keyboard LEDs in /sys. The kernel doesn't announce
// changes, so the LED files are re-read four times a second (plain file reads, no processes),
// and only while something shows the state (`watchers` > 0). Keyboards plugged in later are
// picked up every few seconds.
// Polling alone showed a press up to a quarter second late, and missed presses in between when
// the key was tapped quickly. Hyprland doesn't announce lock keys either, so on Hyprland mochi
// adds two binds at runtime that let the keys through and send a custom event
// (`custom>>mochi-lockkeys`); the LEDs are read the moment it arrives.
Singleton {
    id: root

    property int watchers: 0
    property bool caps: false
    property bool num: false
    // the first reading is done (changes before it are just the state mochi found)
    property bool ready: false
    property var capsFiles: []
    property var numFiles: []

    signal toggled(string key, bool on)

    readonly property bool hyprBinds: Wm.hyprland && watchers > 0 && Hypr.rulesReady
    onHyprBindsChanged: if (hyprBinds)
        bind()

    // The files are read on the spot (`blockAllReads`): FileView's background reads came back out
    // of order, an older "on" landing after a newer "off", so quick taps lost their "off".
    function reload(): void {
        for (const f of capsLeds.instances)
            f.reload();
        for (const f of numLeds.instances)
            f.reload();
        update();
    }

    // Runtime binds are dropped when the Hyprland config reloads. The Lua ones are kept in a
    // global and unbound first, so a restarted mochi doesn't stack a second pair.
    function bind(): void {
        if (Hyprland.usingLua) {
            bindProc.command = ["hyprctl", "eval", `for _, b in ipairs(mochi_lock_binds or {}) do pcall(function() b:unbind() end) end
local o = { non_consuming = true, ignore_mods = true, submap_universal = true, description = "mochi: show Caps / Num Lock at once" }
mochi_lock_binds = { hl.bind("Caps_Lock", hl.dsp.event("mochi-lockkeys"), o), hl.bind("Num_Lock", hl.dsp.event("mochi-lockkeys"), o) }`];
        } else {
            bindProc.command = ["hyprctl", "--batch", "keyword bindni , Caps_Lock, event, mochi-lockkeys ; keyword bindni , Num_Lock, event, mochi-lockkeys"];
        }
        bindProc.running = true;
    }

    Process {
        id: bindProc
    }

    Connections {
        target: Wm.hyprland ? Hyprland : null

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "custom" && event.data === "mochi-lockkeys" && root.watchers > 0) {
                // the LED goes dark up to ~20 ms after the key: read now and a few times just after
                root.burst = 0;
                root.reload();
                again.restart();
            } else if (event.name === "configreloaded" && root.hyprBinds) {
                root.bind();
            }
        }
    }

    property int burst: 0

    Timer {
        id: again

        interval: 20
        repeat: true
        onTriggered: {
            root.reload();
            if (++root.burst >= 4)
                stop();
        }
    }

    function update(): void {
        const lit = files => files.some(f => (f.text() ?? "").trim() !== "" && (f.text() ?? "").trim() !== "0");
        const c = lit(capsLeds.instances);
        const n = lit(numLeds.instances);
        if (ready && c !== caps)
            toggled("caps", c);
        if (ready && n !== num)
            toggled("num", n);
        caps = c;
        num = n;
    }

    Timer {
        interval: 250
        running: root.watchers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: root.reload()
    }

    // find the LEDs (again every 10 s, for keyboards plugged in later)
    Timer {
        interval: 10000
        running: root.watchers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!find.running)
            find.running = true
    }

    Process {
        id: find

        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock /sys/class/leds/*::numlock 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const dirs = text.split("\n").filter(l => l);
                const caps = dirs.filter(d => d.endsWith("::capslock")).map(d => `${d}/brightness`);
                const num = dirs.filter(d => d.endsWith("::numlock")).map(d => `${d}/brightness`);
                if (JSON.stringify(caps) !== JSON.stringify(root.capsFiles))
                    root.capsFiles = caps;
                if (JSON.stringify(num) !== JSON.stringify(root.numFiles))
                    root.numFiles = num;
                settle.restart();
            }
        }
    }

    // the first full reading, once the files exist
    Timer {
        id: settle

        interval: 400
        onTriggered: {
            root.update();
            root.ready = true;
        }
    }

    Variants {
        id: capsLeds

        model: root.capsFiles

        FileView {
            required property string modelData

            path: modelData
            blockAllReads: true
            printErrors: false
        }
    }

    Variants {
        id: numLeds

        model: root.numFiles

        FileView {
            required property string modelData

            path: modelData
            blockAllReads: true
            printErrors: false
        }
    }
}
