pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// To-dos and quick notes (Google Keep style), shown in the notes panel, the bar's notes chip and
// the to-do desktop widget. Saved in ~/.local/state/mochi-shell/notes.json.
Singleton {
    id: root

    property var todos: [] // { id, text, done, at }
    property var notes: [] // { id, text, tone (0 plain, 1 primary, 2 secondary, 3 tertiary, 4 error), pinned, at }
    property bool restored: false

    readonly property var openTodos: todos.filter(t => !t.done)
    readonly property var doneTodos: todos.filter(t => t.done)
    // pinned first, then the newest
    readonly property var sortedNotes: notes.slice().sort((a, b) => (b.pinned - a.pinned) || b.at - a.at)

    readonly property string stateFile: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/notes.json`

    function uid(prefix: string): string {
        return `${prefix}${Date.now().toString(36)}${Math.floor(Math.random() * 1296).toString(36)}`;
    }

    // --- to-dos ---

    function addTodo(text: string): void {
        const t = (text ?? "").trim();
        if (!t)
            return;
        todos = [{
                id: uid("t"),
                text: t,
                done: false,
                at: Date.now()
            }, ...todos];
        save();
    }

    function setTodo(id: string, changes: var): void {
        todos = todos.map(t => t.id === id ? Object.assign({}, t, changes) : t);
        save();
    }

    function toggleTodo(id: string): void {
        todos = todos.map(t => t.id === id ? Object.assign({}, t, {
                    done: !t.done,
                    at: Date.now()
                }) : t);
        save();
    }

    function removeTodo(id: string): void {
        todos = todos.filter(t => t.id !== id);
        save();
    }

    function clearDone(): void {
        todos = todos.filter(t => !t.done);
        save();
    }

    // --- notes ---

    function addNote(text: string): string {
        const id = uid("n");
        notes = [{
                id,
                text: text ?? "",
                tone: 0,
                pinned: false,
                at: Date.now()
            }, ...notes];
        save();
        return id;
    }

    function setNote(id: string, changes: var): void {
        notes = notes.map(n => n.id === id ? Object.assign({}, n, changes) : n);
        save();
    }

    function removeNote(id: string): void {
        notes = notes.filter(n => n.id !== id);
        save();
    }

    // notes left empty (made, never written in) go away, like Google Keep's
    function dropEmpty(): void {
        if (notes.some(n => !n.text.trim())) {
            notes = notes.filter(n => n.text.trim());
            save();
        }
    }

    // --- storage ---

    function save(): void {
        if (restored)
            saveTimer.restart();
    }
    function write(): void {
        store.setText(JSON.stringify({
            todos: root.todos,
            notes: root.notes
        }));
    }
    // mochi is quitting (shell.qml): something not written yet is written now, waiting for it
    function flush(): void {
        if (!saveTimer.running)
            return;
        saveTimer.stop();
        store.blockWrites = true;
        write();
        store.blockWrites = false;
    }

    Timer {
        id: saveTimer

        interval: 400
        onTriggered: root.write()
    }

    FileView {
        id: store

        path: root.stateFile
        printErrors: false
        onLoaded: {
            // added before the file was read (`mochi ipc call notes add`): kept, on top
            const early = root.todos.length + root.notes.length > 0;
            try {
                const s = JSON.parse(store.text());
                root.todos = [...root.todos, ...(s.todos ?? [])];
                root.notes = [...root.notes, ...(s.notes ?? [])];
            } catch (e) {
                // damaged: the next save would write over whatever is still in it
                if (store.text().trim())
                    Quickshell.execDetached(["cp", "--", root.stateFile, `${root.stateFile}.damaged`]);
            }
            root.restored = true;
            if (early)
                root.save();
        }
        onLoadFailed: {
            root.restored = true;
            if (root.todos.length + root.notes.length > 0)
                root.save();
        }
    }
}
