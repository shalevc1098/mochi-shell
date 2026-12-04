pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Audio spectrum from cava (raw ascii output), shared by every bar. cava only runs while a
// visualizer module is shown (`watchers` > 0) and, when `bar.visualizer.onlyWhilePlaying` is set,
// while something is playing.
Singleton {
    id: root

    property int watchers: 0
    property bool available: false
    property var values: [] // 0..1 per bar
    readonly property int bars: Math.max(4, Math.min(32, Config.bar.visualizer.bars))
    readonly property bool playing: Players.active?.isPlaying ?? false
    readonly property bool wanted: available && watchers > 0 && (playing || !Config.bar.visualizer.onlyWhilePlaying)
    readonly property string configPath: `${Colors.cacheDir}/cava.conf`

    onWantedChanged: if (!wanted)
        values = []
    onBarsChanged: writeConfig()

    function writeConfig(): void {
        conf.setText(`[general]
framerate = 30
bars = ${bars}
autosens = 1

[input]
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 100
bar_delimiter = 59
frame_delimiter = 10

[smoothing]
noise_reduction = 70
`);
    }

    Component.onCompleted: {
        writeConfig();
        probe.running = true;
    }

    Process {
        id: probe

        command: ["sh", "-c", "command -v cava"]
        onExited: code => root.available = code === 0
    }

    FileView {
        id: conf

        path: root.configPath
        printErrors: false
        // a new config (bar count): restart cava. Through a flag: assigning cava.running directly
        // replaced its binding, so it stopped following whether it's wanted at all
        onSaved: if (cava.running) {
            root.restarting = true;
            restart.restart();
        }
    }

    property bool restarting: false

    Timer {
        id: restart

        interval: 200
        onTriggered: root.restarting = false
    }

    Process {
        id: cava

        running: root.wanted && !root.restarting
        command: Session.tied(["cava", "-p", root.configPath])
        stdout: SplitParser {
            onRead: line => {
                const parts = line.split(";");
                const out = [];
                for (let i = 0; i < parts.length; i++)
                    if (parts[i] !== "")
                        out.push(Math.min(1, Number(parts[i]) / 100));
                root.values = out;
            }
        }
    }
}
