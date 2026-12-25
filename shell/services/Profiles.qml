pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.config

// Named setups: copies of config.json in ~/.config/mochi-shell/profiles/<name>.json. Applying one
// first keeps what you had as `.previous.json`, so `undo()` brings it back. A profile file is a
// whole config; one written by hand may leave things out (they go back to their defaults).
// Share one by copying its file; put a file in the folder to add one.
Singleton {
    id: root

    readonly property string dir: `${Config.dir}/profiles`
    readonly property string previous: `${dir}/.previous.json`
    // the profile applied last (until the settings change by hand, it's what you have)
    property string current: ""
    readonly property var names: {
        const f = list.item;
        const out = [];
        for (let i = 0; i < (f?.count ?? 0); i++)
            out.push(String(f.get(i, "fileName")).replace(/\.json$/, ""));
        return out.sort((a, b) => a.localeCompare(b));
    }
    property bool canUndo: false

    // a file name from what was typed: letters, digits, spaces, - and _
    function clean(name: string): string {
        return name.trim().replace(/[^\p{L}\p{N} _-]/gu, "").slice(0, 60);
    }

    // (the name as it is: a file you put in the folder yourself, "Work (2).json", may have more in
    // its name than `clean` lets through)
    function fileOf(name: string): string {
        return `${dir}/${name}.json`;
    }

    function save(name: string): void {
        const n = clean(name);
        if (!n)
            return;
        Config.flush(); // a change made just now may not be in the file yet
        run(["sh", "-c", 'mkdir -p "$1" && cp "$2" "$3"', "sh", dir, Config.path, fileOf(n)]);
        current = n;
    }

    function apply(name: string): void {
        const n = names.includes(name) ? name : clean(name);
        if (!names.includes(n))
            return;
        Config.flush(); // else a change still waiting to be saved is written over the profile
        run(["sh", "-c", 'cp "$1" "$2" && cp "$3" "$1"', "sh", Config.path, previous, fileOf(n)]);
        current = n;
        canUndo = true;
    }

    function undo(): void {
        if (!canUndo)
            return;
        Config.flush();
        run(["sh", "-c", '[ -f "$1" ] && cp "$1" "$2"', "sh", previous, Config.path]);
        current = "";
        canUndo = false;
    }

    function remove(name: string): void {
        if (!names.includes(name))
            return;
        run(["rm", "-f", fileOf(name)]);
        if (current === name)
            current = "";
    }

    function rename(from: string, to: string): void {
        const a = from, b = clean(to);
        if (!names.includes(a) || !b || a === b || names.includes(b))
            return;
        run(["mv", fileOf(a), fileOf(b)]);
        if (current === a)
            current = b;
    }

    // one after another, so a save that follows a delete doesn't race it
    property var queue: []
    function run(command: var): void {
        queue = [...queue, command];
        if (!proc.running)
            next();
    }
    function next(): void {
        if (queue.length === 0)
            return;
        proc.command = queue[0];
        queue = queue.slice(1);
        proc.running = true;
    }

    Process {
        id: proc

        onExited: root.next()
    }

    // Qt's folder list shows the program's working folder when the folder it's given doesn't exist:
    // with no profiles saved yet, every .json in the home folder showed up as a profile. So the
    // list is made only once the folder is there, watched for in mochi's config folder.
    FolderListModel {
        id: configDir

        folder: `file://${Config.dir}`
        showFiles: false
    }
    readonly property bool dirExists: {
        for (let i = 0; i < configDir.count; i++)
            if (configDir.get(i, "fileName") === "profiles")
                return true;
        return false;
    }
    Loader {
        id: list

        active: root.dirExists
        sourceComponent: FolderListModel {
            folder: `file://${root.dir}`
            nameFilters: ["*.json"]
            showDirs: false
            showHidden: false
        }
    }
}
