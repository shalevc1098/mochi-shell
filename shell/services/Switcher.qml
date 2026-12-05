pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config

// The window switcher's list and selection (modules/switcher). Windows in the order they were
// last used (seeded from Hyprland's own focus history), or by workspace; `next()` / `prev()`
// open it on the window before this one and move along, `commit()` switches.
Singleton {
    id: root

    // addresses, last used first
    property var recent: []
    property int index: 0
    readonly property var windows: {
        const mon = Hyprland.focusedMonitor;
        let list = Hyprland.toplevels.values.filter(t => t.lastIpcObject?.mapped !== false && (t.workspace?.id ?? 0) > 0);
        if (Config.switcher.scope === "monitor")
            list = list.filter(t => t.monitor === mon);
        else if (Config.switcher.scope === "workspace")
            list = list.filter(t => t.workspace === mon?.activeWorkspace);
        if (Config.switcher.order === "workspace")
            return list.sort((a, b) => (a.workspace.id - b.workspace.id) || ((a.lastIpcObject?.at?.[0] ?? 0) - (b.lastIpcObject?.at?.[0] ?? 0)));
        const rank = a => {
            const i = recent.indexOf(Hypr.addressOf(a));
            return i < 0 ? 1000 + (a.lastIpcObject?.focusHistoryID ?? 999) : i;
        };
        return list.sort((a, b) => rank(a) - rank(b));
    }
    readonly property var selected: windows[index] ?? null

    // keep the recent list as windows get focus (Hyprland's history seeds it)
    readonly property var active: Hyprland.activeToplevel
    onActiveChanged: {
        const a = Hypr.addressOf(active);
        if (a)
            recent = [a, ...recent.filter(x => x !== a)].slice(0, 100);
    }
    Component.onCompleted: seed()
    function seed(): void {
        const list = Hyprland.toplevels.values.slice().sort((a, b) => (a.lastIpcObject?.focusHistoryID ?? 999) - (b.lastIpcObject?.focusHistoryID ?? 999));
        recent = list.map(t => Hypr.addressOf(t)).filter(a => a);
    }

    function open(step: int): void {
        if (Ui.panel === "switcher") {
            move(step);
            return;
        }
        Hyprland.refreshToplevels();
        const n = windows.length;
        if (n === 0)
            return;
        // the window before this one (what Alt + Tab is for), or the last one going backwards
        index = step > 0 ? (n > 1 ? 1 : 0) : n - 1;
        Ui.open("switcher", "", undefined);
    }
    function next(): void {
        open(1);
    }
    function prev(): void {
        open(-1);
    }
    function move(step: int): void {
        const n = windows.length;
        if (n > 0)
            index = (index + step + n) % n;
    }
    function commit(): void {
        const t = selected;
        if (Ui.panel !== "switcher")
            return;
        Ui.close();
        if (t)
            Apps.focusWindow(t);
    }
    function cancel(): void {
        if (Ui.panel === "switcher")
            Ui.close();
    }
}
