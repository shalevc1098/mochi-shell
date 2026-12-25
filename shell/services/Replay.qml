pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Replay buffer (replay.*): gpu-screen-recorder keeps the last replay.seconds in memory and
// writes them to replay.dir when asked (`save()`: SIGUSR1). It runs while replay.enabled is on
// (or after `start()` until `stop()`), tied to mochi so it ends with it.
Singleton {
    id: root

    // started by hand this session (IPC / control center), apart from the setting
    property bool manual: false
    readonly property bool wanted: Config.replay.enabled || manual
    readonly property bool running: proc.running
    property string lastSaved: ""
    readonly property string dir: Config.replay.dir.replace(/^~(?=\/|$)/, Quickshell.env("HOME"))
    readonly property string tokenFile: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/replay-portal-token`

    function start(): void {
        manual = true;
    }
    function stop(): void {
        manual = false;
        if (Config.replay.enabled)
            Config.replay.enabled = false;
    }
    function toggle(): void {
        if (running || wanted)
            stop();
        else
            start();
    }
    function save(): void {
        if (running && proc.processId > 0)
            Quickshell.execDetached(["kill", "-USR1", String(proc.processId)]);
        else if (Config.replay.notify)
            Notifs.notify("Replay", "symbol:replay", "The replay buffer isn't running", "Start it in Settings > Screenshots and recording, or with mochi ipc call replay start");
    }

    function args(): var {
        const a = [Config.replay.command, "-w", Config.replay.capture || "portal", "-c", "mp4", "-r", String(Math.max(2, Config.replay.seconds)), "-f", String(Config.replay.fps), "-q", Config.replay.quality, "-replay-storage", "ram", "-o", root.dir];
        if (Config.replay.codec && Config.replay.codec !== "auto")
            a.push("-k", Config.replay.codec);
        if (Config.replay.audio)
            a.push("-a", Config.replay.audio);
        if ((Config.replay.capture || "portal") === "portal")
            a.push("-restore-portal-session", "yes", "-portal-session-token-filepath", root.tokenFile);
        return a;
    }

    Process {
        id: proc

        // (made where it starts: a command bound to the settings could still hold old ones)
        running: false
        stdout: SplitParser {
            // it prints each saved replay's path
            onRead: line => {
                const p = line.trim();
                if (!p.endsWith(".mp4"))
                    return;
                root.lastSaved = p;
                if (Config.replay.notify)
                    Notifs.notify("Replay", "symbol:movie", "Replay saved", p.replace(Quickshell.env("HOME"), "~"));
            }
        }
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            // stopped to start again with new settings: not a failure (it was taken for one, and
            // changing a setting turned the replay off)
            if (root.restarting) {
                root.restarting = false;
                Qt.callLater(root.restart);
                return;
            }
            // gave up (no portal choice, a missing recorder...): say why, and don't retry in a loop
            if (root.wanted && code !== 0) {
                const why = errors.text.trim().split("\n").pop() || `exit code ${code}`;
                Notifs.notify("Replay", "symbol:error", "The replay buffer stopped", why);
                root.manual = false;
                if (Config.replay.enabled)
                    Config.replay.enabled = false;
            }
        }
    }

    property bool restarting: false
    function restart(): void {
        if (proc.running) {
            restarting = true; // onExited comes back here
            proc.running = false;
            return;
        }
        if (!wanted)
            return;
        proc.command = Session.tied(["sh", "-c", 'mkdir -p "$1" "$(dirname "$2")"; shift 2; exec "$@"', "sh", root.dir, root.tokenFile, ...args()]);
        proc.running = true;
    }

    // (re)start when it's wanted or a setting changes; stop when it isn't
    onWantedChanged: restartSoon.restart()
    Connections {
        target: Config.replay

        function onSecondsChanged(): void {
            restartSoon.restart();
        }
        function onCaptureChanged(): void {
            restartSoon.restart();
        }
        function onFpsChanged(): void {
            restartSoon.restart();
        }
        function onQualityChanged(): void {
            restartSoon.restart();
        }
        function onAudioChanged(): void {
            restartSoon.restart();
        }
        function onCodecChanged(): void {
            restartSoon.restart();
        }
        function onDirChanged(): void {
            restartSoon.restart();
        }
    }
    Timer {
        id: restartSoon

        interval: 600
        onTriggered: root.restart()
    }
    Component.onCompleted: if (wanted)
        restartSoon.restart()
}
