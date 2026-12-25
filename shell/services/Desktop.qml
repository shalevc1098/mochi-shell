pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Desktop widgets: what can be placed (`catalog`), the placed ones (`desktop.widgets` in the
// config) and edit mode, where widgets float above windows to be dragged, resized and removed.
Singleton {
    id: root

    property bool editing: false

    // Undo / redo while arranging (Ctrl+Z, Ctrl+Shift+Z or Ctrl+Y): snapshots of the widget list.
    // Rapid changes to the same thing (scrolling to resize) count as one step.
    property var undoStack: []
    property var redoStack: []
    property string lastKey: ""
    property double lastTime: 0
    readonly property bool canUndo: undoStack.length > 0
    readonly property bool canRedo: redoStack.length > 0

    onEditingChanged: if (editing) {
        undoStack = [];
        redoStack = [];
        lastKey = "";
    }

    function record(key: string): void {
        const now = Date.now();
        if (key && key === lastKey && now - lastTime < 800) {
            lastTime = now;
            return;
        }
        undoStack = [...undoStack.slice(-49), JSON.stringify(list())];
        redoStack = [];
        lastKey = key;
        lastTime = now;
    }

    function undo(): void {
        if (!canUndo)
            return;
        redoStack = [...redoStack, JSON.stringify(list())];
        Config.desktop.widgets = JSON.parse(undoStack[undoStack.length - 1]);
        undoStack = undoStack.slice(0, -1);
        lastKey = "";
    }

    function redo(): void {
        if (!canRedo)
            return;
        undoStack = [...undoStack, JSON.stringify(list())];
        Config.desktop.widgets = JSON.parse(redoStack[redoStack.length - 1]);
        redoStack = redoStack.slice(0, -1);
        lastKey = "";
    }

    // the analog faces after Google Clock's four dials, then mochi's own
    readonly property var clockStyles: [
        {
            value: "stacked",
            label: "Stacked"
        },
        {
            value: "digital",
            label: "Digital"
        },
        {
            value: "analog",
            label: "Scallop"
        },
        {
            value: "numeral",
            label: "Numeral"
        },
        {
            value: "day",
            label: "Day"
        },
        {
            value: "clover",
            label: "Clover"
        },
        {
            value: "dots",
            label: "Minimal"
        },
        {
            value: "metro",
            label: "Metro"
        },
        {
            value: "words",
            label: "Words"
        }
    ]
    readonly property var dialStyles: ["analog", "numeral", "day", "clover", "dots"]

    // `defaults` become the new widget's options
    readonly property var catalog: [
        {
            type: "clock",
            label: "Stacked clock",
            icon: "schedule",
            defaults: {
                style: "stacked"
            }
        },
        {
            type: "clock",
            label: "Digital clock",
            icon: "nest_clock_farsight_digital",
            defaults: {
                style: "digital"
            }
        },
        {
            type: "clock",
            label: "Scallop clock",
            icon: "nest_clock_farsight_analog",
            defaults: {
                style: "analog"
            }
        },
        {
            type: "clock",
            label: "Numeral clock",
            icon: "123",
            defaults: {
                style: "numeral"
            }
        },
        {
            type: "clock",
            label: "Day clock",
            icon: "today",
            defaults: {
                style: "day"
            }
        },
        {
            type: "clock",
            label: "Clover clock",
            icon: "filter_vintage",
            defaults: {
                style: "clover"
            }
        },
        {
            type: "clock",
            label: "Minimal clock",
            icon: "radio_button_unchecked",
            defaults: {
                style: "dots"
            }
        },
        {
            type: "clock",
            label: "Metro clock",
            icon: "timer",
            defaults: {
                style: "metro"
            }
        },
        {
            type: "clock",
            label: "Word clock",
            icon: "text_fields",
            defaults: {
                style: "words"
            }
        },
        {
            type: "glance",
            label: "At a glance",
            icon: "wb_sunny",
            defaults: {}
        },
        {
            type: "weather",
            label: "Weather",
            icon: "partly_cloudy_day",
            defaults: {}
        },
        {
            type: "calendar",
            label: "Calendar",
            icon: "calendar_month",
            defaults: {}
        },
        {
            type: "media",
            label: "Now playing",
            icon: "music_note",
            defaults: {}
        },
        {
            type: "sysmon",
            label: "System",
            icon: "monitoring",
            defaults: {}
        },
        {
            type: "photo",
            label: "Photo frame",
            icon: "photo",
            defaults: {
                dir: "~/Pictures",
                minutes: 10,
                shape: "rounded"
            }
        },
        {
            type: "todo",
            label: "To-do",
            icon: "checklist",
            defaults: {}
        },
        {
            type: "note",
            label: "Note",
            icon: "sticky_note_2",
            defaults: {
                text: "Write your note in Settings > Look > Desktop widgets"
            }
        },
        {
            type: "countdown",
            label: "Countdown",
            icon: "hourglass_top",
            defaults: {
                title: "New Year",
                date: `${new Date().getFullYear() + 1}-01-01`
            }
        },
        {
            type: "visualizer",
            label: "Audio visualizer",
            icon: "graphic_eq",
            defaults: {}
        },
        ...Plugins.desktopPlugins.map(p => ({
                    type: `plugin:${p.id}`,
                    label: p.name,
                    icon: p.icon,
                    defaults: {}
                }))
    ]

    // text clocks sit on a tinted card ("solid", Google's default for its digital clocks) or
    // straight on the wallpaper ("transparent"); the lock screen styles default to transparent
    function solid(w: var): bool {
        const style = w.style ?? "stacked";
        if (w.type !== "clock" || dialStyles.includes(style))
            return false;
        return (w.background ?? (["stacked", "digital"].includes(style) ? "solid" : "transparent")) === "solid";
    }

    // nothing to click, and redrawn every couple of seconds at most: these share a window
    // (DesktopWidgets)
    function quiet(w: var): bool {
        if (w.type === "clock")
            return !dialStyles.includes(w.style ?? "stacked") || w.seconds === false;
        return ["glance", "weather", "calendar", "countdown", "note", "sysmon"].includes(w.type);
    }

    // text right on the wallpaper, which gets a soft shadow so it reads on any picture
    function frameless(w: var): bool {
        return w.type === "glance" || (w.type === "clock" && !dialStyles.includes(w.style ?? "stacked") && !solid(w));
    }

    // which of a widget's own colors mean something for it (Settings shows just those): the card
    // behind it, and the accent its numbers, hands and highlights take
    function hasCard(w: var): bool {
        if (w.type === "clock")
            return dialStyles.includes(w.style ?? "stacked") || solid(w);
        if (w.type === "photo")
            return w.shape === "clover";
        return ["weather", "calendar", "media", "sysmon", "todo", "countdown", "note"].includes(w.type);
    }
    function hasAccent(w: var): bool {
        return w.type !== "photo" && !String(w.type ?? "").startsWith("plugin:");
    }

    function list(): var {
        return (Config.desktop.widgets ?? []).map(w => Object.assign({}, w));
    }

    function info(w: var): var {
        return catalog.find(c => c.type === w.type && (w.type !== "clock" || c.defaults.style === w.style)) ?? catalog.find(c => c.type === w.type) ?? {
            label: w.type,
            icon: "widgets"
        };
    }

    function add(entry: var, screenName: string): void {
        record("");
        const l = list();
        // a little offset so several new ones don't land exactly on top of each other
        const n = l.length % 5;
        l.push(Object.assign({
            id: `${entry.type}-${Date.now().toString(36)}`,
            type: entry.type,
            screen: screenName ?? "",
            x: 0.5 + n * 0.03,
            y: 0.45 + n * 0.04,
            scale: 1
        }, entry.defaults));
        Config.desktop.widgets = l;
    }

    function update(id: string, changes: var): void {
        record(`${id}:${Object.keys(changes).sort().join(",")}`);
        // a change to undefined takes the key away (it was saved as null)
        Config.desktop.widgets = list().map(w => {
            if (w.id !== id)
                return w;
            Object.assign(w, changes);
            for (const k in changes)
                if (changes[k] === undefined)
                    delete w[k];
            return w;
        });
    }

    function remove(id: string): void {
        record("");
        Config.desktop.widgets = list().filter(w => w.id !== id);
    }

    function nextClockStyle(w: var): void {
        const i = clockStyles.findIndex(s => s.value === w.style);
        update(w.id, {
            style: clockStyles[(i + 1) % clockStyles.length].value
        });
    }
}
