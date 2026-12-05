pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

// Your own widgets: QML in a folder of ~/.config/mochi-shell/plugins, described by its
// plugin.json:
//   {
//     "name": "Hello", "icon": "waving_hand", "description": "Says hi",
//     "bar": "Bar.qml",           a bar widget (placed as "plugin:<folder>")
//     "desktop": "Desktop.qml",   a desktop widget (type "plugin:<folder>")
//     "options": [ { "key": "greeting", "label": "Greeting", "placeholder": "Hi" },
//                  { "key": "size", "label": "Size", "choices": [["", "Normal"], ["big", "Big"]] } ]
//   }
// A bar widget gets `bar`, `widgetId`, `plugin` (this manifest plus its `dir`) and `options`
// (its own settings, bar.widgets.<id>); a desktop widget gets `widget` (its settings in
// desktop.widgets), `editing` and `plugin`. Changes to plugin.json or the entry files load
// live; `reload()` (Settings, `mochi ipc call plugins reload`) restarts mochi to pick up the rest.
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config"}/mochi-shell/plugins`
    // folder -> manifest (plus `id`, `dir`, `error`)
    property var manifests: ({})
    // bumps when a plugin's files change, so what shows it loads them again
    property int revision: 0
    readonly property var list: Object.keys(manifests).sort().map(k => manifests[k])
    readonly property var barPlugins: list.filter(p => p.bar)
    readonly property var desktopPlugins: list.filter(p => p.desktop)
    // every folder looked at (so a plugin that isn't there can be told from one still loading)
    property var seen: ({})
    property bool started: false
    readonly property bool ready: started && folders.status !== FolderListModel.Loading && Object.keys(seen).length >= folders.count

    function find(id: string): var {
        return manifests[id] ?? null;
    }

    // where a plugin's bar / desktop widget is, cache-busted by `revision`
    function url(id: string, kind: string): string {
        const p = manifests[id];
        const entry = p?.[kind];
        if (!entry)
            return "";
        return `file://${p.dir}/${entry}?v=${revision}`;
    }

    function reload(): void {
        Quickshell.reload(false);
    }

    // an editor's save is often a truncate and then a write: one reload for both
    function changed(): void {
        settle.restart();
    }

    Timer {
        id: settle

        interval: 200
        onTriggered: root.revision++
    }

    function setManifest(id: string, m: var): void {
        const all = Object.assign({}, manifests);
        if (m)
            all[id] = m;
        else
            delete all[id];
        manifests = all;
    }

    function markSeen(id: string, yes: bool): void {
        const all = Object.assign({}, seen);
        if (yes)
            all[id] = true;
        else
            delete all[id];
        seen = all;
    }

    Timer {
        running: true
        interval: 500
        onTriggered: root.started = true
    }

    // a folder that isn't there can't be watched: when one appears in mochi's config folder (the
    // plugins folder, made just now), look again (a changed url makes the model rescan)
    property bool rescan: false

    FolderListModel {
        folder: `file://${root.dir.replace(/\/plugins$/, "")}`
        showFiles: false
        showDirs: true
        onCountChanged: root.rescan = !root.rescan
    }

    FolderListModel {
        id: folders

        folder: `file://${root.dir}${root.rescan ? "/" : ""}`
        showFiles: false
        showDirs: true
        showDotAndDotDot: false
        showHidden: false
    }

    // one per plugin folder: reads its manifest and watches it and its entry files
    Instantiator {
        model: folders

        delegate: QtObject {
            id: entry

            required property string fileName
            readonly property string folder: `${root.dir}/${fileName}`
            property var manifest: null

            Component.onDestruction: {
                root.setManifest(fileName, null);
                root.markSeen(fileName, false);
            }

            property FileView file: FileView {
                path: `${entry.folder}/plugin.json`
                watchChanges: true
                printErrors: false
                onFileChanged: reload()
                onLoaded: {
                    let m;
                    try {
                        m = JSON.parse(text());
                    } catch (e) {
                        m = {
                            error: `plugin.json: ${e.message}`
                        };
                    }
                    if (typeof m !== "object" || m === null || Array.isArray(m))
                        m = {
                            error: "plugin.json isn't an object"
                        };
                    m.id = entry.fileName;
                    m.dir = entry.folder;
                    m.name = m.name || entry.fileName;
                    m.icon = m.icon || "extension";
                    m.options = Array.isArray(m.options) ? m.options : [];
                    // the first read isn't a change (what shows it just loaded it)
                    const again = entry.manifest !== null;
                    entry.manifest = m;
                    root.setManifest(entry.fileName, m);
                    root.markSeen(entry.fileName, true);
                    if (again)
                        root.changed();
                }
                onLoadFailed: {
                    root.setManifest(entry.fileName, null);
                    root.markSeen(entry.fileName, true);
                }
            }

            // the entry files, so editing one shows right away
            property FileView barFile: FileView {
                path: entry.manifest?.bar ? `${entry.folder}/${entry.manifest.bar}` : ""
                watchChanges: true
                printErrors: false
                onFileChanged: root.changed()
            }
            property FileView desktopFile: FileView {
                path: entry.manifest?.desktop ? `${entry.folder}/${entry.manifest.desktop}` : ""
                watchChanges: true
                printErrors: false
                onFileChanged: root.changed()
            }
        }
    }
}
