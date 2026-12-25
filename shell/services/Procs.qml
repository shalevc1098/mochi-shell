pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Live process list (current CPU %, not lifetime averages) while `active`.
// Every process is sampled and sorted here, so switching the sort is instant.
Singleton {
    id: root

    property bool active: false
    property string sortBy: "cpu" // cpu | memory
    property var all: [] // { pid, name, cpu, mem (KiB), memPct }, unsorted
    // While the pointer rests on the list (`hold`), rows keep their places and only their numbers
    // change: re-sorting every refresh slid another process under the cursor just before a click
    // on End or Force. New processes join at the bottom, gone ones drop out.
    property bool hold: false
    property var lastOrder: []
    readonly property var list: {
        const fresh = sorted(all, sortBy);
        if (!hold || lastOrder.length === 0)
            return fresh;
        const byPid = {};
        for (const p of fresh)
            byPid[p.pid] = p;
        const out = [];
        for (const pid of lastOrder)
            if (byPid[pid]) {
                out.push(byPid[pid]);
                delete byPid[pid];
            }
        for (const p of fresh)
            if (byPid[p.pid])
                out.push(p);
        return out;
    }
    onListChanged: if (!hold)
        lastOrder = list.map(p => p.pid)
    onSortByChanged: hold = false

    function sorted(rows: var, key: string): var {
        const k = key === "memory" ? "mem" : "cpu";
        const other = k === "mem" ? "cpu" : "mem";
        return rows.slice().sort((a, b) => b[k] - a[k] || b[other] - a[other]);
    }

    function kill(pid: int, force: bool): void {
        Quickshell.execDetached(["kill", force ? "-KILL" : "-TERM", String(pid)]);
        all = all.filter(p => p.pid !== pid);
    }

    function refresh(): void {
        if (!proc.running) {
            // the first sample is shorter so the list shows up quickly
            const delay = all.length ? "1" : "0.5";
            proc.command = ["sh", "-c", `top -b -n 2 -d ${delay} -e k -w 512 | awk '/^top -/{n++} n==2 && $1 ~ /^[0-9]+$/ {name=$12; for (i=13; i<=NF; i++) name=name" "$i; print $1"\\t"name"\\t"$9"\\t"$6"\\t"$10}'`];
            proc.running = true;
        }
    }

    function parseMem(s: string): real {
        const m = s.match(/^([\d.]+)([kmgt]?)$/i);
        if (!m)
            return 0;
        const mult = {
            "": 1,
            k: 1,
            m: 1024,
            g: 1048576,
            t: 1073741824
        }[m[2].toLowerCase()];
        return Number(m[1]) * mult;
    }

    onActiveChanged: if (active)
        refresh()

    Timer {
        interval: 2500
        running: root.active
        repeat: true
        onTriggered: root.refresh()
    }

    Process {
        id: proc

        stdout: StdioCollector {
            id: out

            onStreamFinished: {
                const rows = [];
                for (const line of out.text.split("\n")) {
                    const f = line.split("\t");
                    if (f.length < 5)
                        continue;
                    rows.push({
                        pid: Number(f[0]),
                        // NixOS wraps programs as ".name-wrapped" (cut to 15 chars by top)
                        name: f[1].replace(/^\.(.+?)-w(r(a(p(p(e(d)?)?)?)?)?)?$/, "$1").replace(/^\./, ""),
                        cpu: Number(f[2].replace(",", ".")),
                        mem: root.parseMem(f[3]),
                        memPct: Number(f[4].replace(",", "."))
                    });
                }
                root.all = rows;
            }
        }
    }
}
