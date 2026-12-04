pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memory, swap, temperature, disk and GPU. The cheap numbers (CPU / memory) are always
// sampled for the bar; the rest only while something shows them (`watchers` > 0).
Singleton {
    id: root

    property real cpu: 0 // 0..1
    property real memUsed: 0 // KiB
    property real memTotal: 1 // KiB
    property real swapUsed: 0
    property real swapTotal: 0
    readonly property real memRatio: memUsed / Math.max(1, memTotal)
    property real cpuTemp: NaN // °C
    property var cpuHistory: []
    property var memHistory: []
    readonly property int historyLength: 60

    property real diskUsed: 0 // bytes
    property real diskTotal: 1
    property bool hasGpu: false
    property string gpuName: ""
    property real gpuLoad: 0 // 0..1
    property real gpuTemp: NaN
    property real gpuMemUsed: 0 // MiB
    property real gpuMemTotal: 1

    property int watchers: 0
    property var last: null
    property string tempPath: ""

    function gib(kib: real): string {
        return `${(kib / 1048576).toFixed(1)} GiB`;
    }
    function bytes(b: real): string {
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < u.length - 1) {
            b /= 1024;
            i++;
        }
        return `${b.toFixed(i >= 3 ? 1 : 0)} ${u[i]}`;
    }
    function push(list: var, v: real): var {
        const out = list.slice(-(historyLength - 1));
        out.push(v);
        return out;
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            stat.reload();
            mem.reload();
            if (root.tempPath)
                temp.reload();
        }
    }

    Timer {
        interval: 30000
        running: root.watchers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: disk.running = true
    }

    FileView {
        id: stat

        path: "/proc/stat"
        onLoaded: {
            const f = text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number);
            const idle = f[3] + (f[4] ?? 0);
            const total = f.reduce((a, b) => a + b, 0);
            if (root.last) {
                const dt = total - root.last.total;
                if (dt > 0) {
                    root.cpu = Math.max(0, Math.min(1, 1 - (idle - root.last.idle) / dt));
                    root.cpuHistory = root.push(root.cpuHistory, root.cpu);
                }
            }
            root.last = {
                idle,
                total
            };
        }
    }

    FileView {
        id: mem

        path: "/proc/meminfo"
        onLoaded: {
            const t = text();
            const n = k => Number(t.match(new RegExp(`${k}:\\s+(\\d+)`))?.[1] ?? 0);
            root.memTotal = n("MemTotal") || 1;
            root.memUsed = root.memTotal - n("MemAvailable");
            root.swapTotal = n("SwapTotal");
            root.swapUsed = root.swapTotal - n("SwapFree");
            root.memHistory = root.push(root.memHistory, root.memRatio);
        }
    }

    FileView {
        id: temp

        path: root.tempPath
        printErrors: false
        onLoaded: root.cpuTemp = Number(text().trim()) / 1000
    }

    // find the CPU package sensor once (AMD k10temp / zenpower, Intel coretemp)
    Process {
        running: true
        command: ["sh", "-c", "for h in /sys/class/hwmon/hwmon*; do case \"$(cat $h/name)\" in k10temp|zenpower|coretemp|cpu_thermal) echo $h/temp1_input; exit;; esac; done"]
        stdout: StdioCollector {
            id: sensor

            onStreamFinished: root.tempPath = sensor.text.trim()
        }
    }

    Process {
        id: disk

        command: ["df", "-B1", "--output=used,size", "/"]
        stdout: StdioCollector {
            id: diskOut

            onStreamFinished: {
                const v = diskOut.text.trim().split("\n")[1]?.trim().split(/\s+/).map(Number);
                if (v) {
                    root.diskUsed = v[0];
                    root.diskTotal = v[1] || 1;
                }
            }
        }
    }

    // One nvidia-smi that keeps reporting every 2 s while something shows GPU stats, instead of
    // starting a new one each time (each start loads NVIDIA's management library and wakes the card).
    Process {
        id: gpu

        running: root.watchers > 0 && root.hasGpu
        command: Session.tied(["nvidia-smi", "--query-gpu=name,utilization.gpu,temperature.gpu,memory.used,memory.total", "--format=csv,noheader,nounits", "-lms", "2000"])
        stdout: SplitParser {
            onRead: line => {
                const f = line.split(",").map(s => s.trim());
                if (f.length >= 5) {
                    root.gpuName = f[0].replace(/^NVIDIA (GeForce )?/, "");
                    // smoothed: nvidia-smi's reading is a split-second sample and swings a lot
                    const load = Number(f[1]) / 100;
                    root.gpuLoad = root.gpuLoad > 0 ? root.gpuLoad * 0.6 + load * 0.4 : load;
                    root.gpuTemp = Number(f[2]);
                    root.gpuMemUsed = Number(f[3]);
                    root.gpuMemTotal = Number(f[4]) || 1;
                }
            }
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && nvidia-smi -L >/dev/null 2>&1 && echo yes"]
        stdout: StdioCollector {
            id: gpuCheck

            onStreamFinished: root.hasGpu = gpuCheck.text.includes("yes")
        }
    }
}
