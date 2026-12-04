pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Caps / Num Lock state, read from the keyboard LEDs in /sys. The kernel doesn't announce
// changes, so the LED files are re-read four times a second (plain file reads, no processes),
// and only while something shows the state (`watchers` > 0). Keyboards plugged in later are
// picked up every few seconds.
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
        onTriggered: {
            for (const f of capsLeds.instances)
                f.reload();
            for (const f of numLeds.instances)
                f.reload();
        }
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
            printErrors: false
            onLoaded: root.update()
        }
    }

    Variants {
        id: numLeds

        model: root.numFiles

        FileView {
            required property string modelData

            path: modelData
            printErrors: false
            onLoaded: root.update()
        }
    }
}
