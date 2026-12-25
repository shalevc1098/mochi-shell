pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config
import qs.theme

// Quick actions: screenshots, color picker, screen recording, night light.
Singleton {
    id: root

    property bool canRecord: false
    property bool canNightLight: false
    // `selecting` while the area is being picked, `recording` once frames are being written
    property bool started: false
    readonly property bool recording: recorder.running && started
    readonly property bool selecting: recorder.running && !started
    property date recordStart: new Date()
    property string lastRecording: ""
    property bool nightLight: false

    // run after the panel is gone so it isn't in the screenshot / picker
    function afterClose(cmd: string): void {
        Ui.afterClose(() => {
            // no stdin: a tool that reads it when it isn't a terminal (slurp does) would wait forever
            pending.command = ["sh", "-c", `exec < /dev/null; ${cmd}`];
            pending.running = true;
        });
    }

    function screenshotArea(): void {
        afterClose(Config.tools.screenshotArea);
    }
    function screenshotScreen(): void {
        afterClose(Config.tools.screenshotScreen);
    }
    // on its own: `pending` stayed busy for as long as the editor was open, and every other
    // screenshot or color pick did nothing meanwhile
    function screenshotEdit(): void {
        Ui.afterClose(() => Quickshell.execDetached(["sh", "-c", `exec < /dev/null; ${Config.tools.screenshotEdit}`]));
    }
    function pickColor(): void {
        afterClose(Config.tools.colorPicker);
    }

    // mode: "area" | "screen" | "" (= tools.recordMode). Stops a running recording instead.
    function toggleRecording(mode: string): void {
        if (recorder.running) {
            // SIGINT lets wf-recorder finish the file; while picking an area just give up
            recorder.signal(started ? 2 : 15);
            return;
        }
        const area = (mode || Config.tools.recordMode) === "area";
        const dir = Colors.expand(Config.tools.recordDir);
        const file = `${dir}/mochi-${Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")}.mp4`;
        const output = Hyprland.focusedMonitor?.name ?? "";
        const audio = Config.tools.recordAudio ? "--audio" : "";
        // "START" tells the shell the picking is over and frames are being recorded
        // slurp waits for boxes on stdin when it isn't a terminal: give it none. It runs in the
        // background so stopping while you pick (TERM) takes it down too instead of orphaning it.
        const pick = `g=$(mktemp); slurp -d < /dev/null > "$g" & s=$!; trap 'kill $s 2>/dev/null; rm -f "$g"; exit 3' TERM INT; wait $s || { rm -f "$g"; exit 3; }; trap - TERM INT; geo=$(cat "$g"); rm -f "$g"; [ -n "$geo" ] || exit 3`;
        // the folder and monitor are quoted for the shell (a ' in a folder name broke recording)
        const target = area ? `${pick}; echo START; exec wf-recorder ${audio} -g "$geo" -f ${Hypr.quoteSh(file)}` : `echo START; exec wf-recorder ${audio} ${output ? `-o ${Hypr.quoteSh(output)}` : ""} -f ${Hypr.quoteSh(file)}`;
        Ui.afterClose(() => {
            root.lastRecording = file;
            root.started = false;
            recorder.command = Session.tied(["sh", "-c", `mkdir -p ${Hypr.quoteSh(dir)} && ${target}`]);
            recorder.running = true;
        });
    }

    function toggleNightLight(): void {
        nightLight = !nightLight;
    }


    Process {
        id: pending
    }

    Process {
        id: recorder

        stdout: SplitParser {
            onRead: line => {
                if (line.trim() === "START") {
                    root.recordStart = new Date();
                    root.started = true;
                }
            }
        }
        onExited: (code, status) => {
            if (root.started && root.lastRecording) {
                saved.command = ["test", "-s", root.lastRecording];
                saved.file = root.lastRecording;
                saved.running = true;
            }
            root.started = false;
        }
    }

    // is there really a recording? (wf-recorder may have failed right away)
    Process {
        id: saved

        property string file: ""

        onExited: code => {
            if (code === 0)
                Notifs.notify("mochi-shell", "symbol:videocam", "Screen recording saved", file);
            else
                Notifs.notify("mochi-shell", "symbol:videocam_off", "Screen recording failed", "Nothing was saved");
        }
    }

    // A running process doesn't pick up a new command: a warmth change restarts wlsunset once the
    // slider settles. The old one keeps running until then (stopping it on every step turned the
    // night light off for the whole drag), and the new one starts as soon as the old one exited.
    readonly property int warmth: Config.nightLight.temperature
    property int appliedWarmth: 0
    property bool sunsetRestarting: false
    Component.onCompleted: appliedWarmth = warmth
    onWarmthChanged: sunsetSettle.restart()

    Timer {
        id: sunsetSettle

        interval: 400
        onTriggered: {
            if (root.appliedWarmth === root.warmth)
                return;
            if (sunset.running)
                root.sunsetRestarting = true;
            root.appliedWarmth = root.warmth;
        }
    }

    Process {
        id: sunset

        running: (root.nightLight || Rules.nightLight) && root.canNightLight && root.appliedWarmth > 0 && !root.sunsetRestarting
        command: Session.tied(["wlsunset", "-t", String(root.appliedWarmth), "-T", String(root.appliedWarmth + 1)])
        onExited: root.sunsetRestarting = false
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v wf-recorder >/dev/null && command -v slurp >/dev/null && echo rec; command -v wlsunset >/dev/null && echo sun"]
        stdout: StdioCollector {
            id: caps

            onStreamFinished: {
                root.canRecord = caps.text.includes("rec");
                root.canNightLight = caps.text.includes("sun");
            }
        }
    }
}
