pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config

// Hyprland dispatch helpers that work with both the classic and the Lua config syntax.
Singleton {
    id: root

    readonly property bool lua: Hyprland.usingLua
    // the key mode (submap) you're in; "" for the normal keys. Hyprland only says when it changes,
    // so one entered before mochi started shows from the next change on
    property string submap: ""

    function quote(s: string): string {
        return String(s).replace(/\\/g, "\\\\").replace(/"/g, '\\"');
    }

    function focusWorkspace(id: var): void {
        Hyprland.dispatch(lua ? `hl.dsp.focus({ workspace = "${quote(id)}" })` : `workspace ${id}`);
    }

    function addressOf(t: var): string {
        const a = t?.lastIpcObject?.address || (t?.address ? `0x${t.address}` : "");
        return a.startsWith("0x") ? a : `0x${a}`;
    }

    // Run a dispatcher, then put the cursor back where it was. Hyprland warps the cursor to the
    // window that gets focus (unless cursor:no_warps), which yanks it out from under you while
    // you're working in a panel, like dragging windows around the overview. Both go in one
    // batch, so no frame shows the jump.
    function dispatchStill(cmd: string): void {
        const back = lua ? "hl.dsp.cursor.move({ x = $x, y = $y })" : "movecursor $x $y";
        Quickshell.execDetached(["sh", "-c", 'p=$(hyprctl cursorpos) || exit 1; x=${p%%,*}; y=${p##* }; exec hyprctl --batch "dispatch $1 ; dispatch ' + back + '" >/dev/null', "sh", cmd]);
    }

    function run(cmd: string, still: var): void {
        if (still)
            dispatchStill(cmd);
        else
            Hyprland.dispatch(cmd);
    }

    // move a specific window to a workspace without following it (still: keep the cursor put)
    function moveWindow(t: var, workspace: var, still: var): void {
        const a = addressOf(t);
        run(lua ? `hl.dsp.window.move({ workspace = "${quote(workspace)}", window = "address:${a}", follow = false })` : `movetoworkspacesilent ${workspace},address:${a}`, still);
    }

    // swap two windows' places in the layout
    function swapWindows(a: var, b: var, still: var): void {
        run(lua ? `hl.dsp.window.swap({ window = "address:${addressOf(a)}", target = "address:${addressOf(b)}" })` : `swapwindow address:${addressOf(b)}`, still);
    }

    function focusWindow(t: var): void {
        const a = addressOf(t);
        Hyprland.dispatch(lua ? `hl.dsp.focus({ window = "address:${a}" })` : `focuswindow address:${a}`);
    }

    function closeWindow(t: var, still: var): void {
        const a = addressOf(t);
        run(lua ? `hl.dsp.window.close({ window = "address:${a}" })` : `closewindow address:${a}`, still);
    }

    // back to the normal keys
    function resetSubmap(): void {
        Hyprland.dispatch(lua ? `hl.dsp.submap("reset")` : "submap reset");
    }

    // (under Niri or Sway these go through Wm, so their callers needn't care)
    function exit(): void {
        if (!Wm.hyprland) {
            Wm.exit();
            return;
        }
        Hyprland.dispatch(lua ? "hl.dsp.exit()" : "exit");
    }

    // turn every monitor off (dpms) or back on
    function dpms(on: bool): void {
        if (!Wm.hyprland) {
            Wm.dpms(on);
            return;
        }
        Hyprland.dispatch(lua ? `hl.dsp.dpms({ action = "${on ? "enable" : "disable"}" })` : `dpms ${on ? "on" : "off"}`);
    }

    function exec(cmd: string): void {
        if (!Wm.hyprland) {
            Wm.launch(cmd);
            return;
        }
        Hyprland.dispatch(lua ? `hl.dsp.exec_cmd("${quote(cmd)}")` : `exec ${cmd}`);
    }

    // Layer rules for mochi's own surfaces: blur behind them (where they're see-through), blur
    // what's really behind them rather than the wallpaper (xray off), and no compositor
    // open/close animation, since mochi animates itself. Re-applied whenever the
    // Hyprland config reloads, because that drops rules added at runtime.
    readonly property string barNamespace: "^mochi-bar$"
    readonly property string otherNamespaces: "^mochi-(panels|notifications|osd|dock|osk)$"
    // desktop widgets sit on the wallpaper: xray blur (just the wallpaper, which Hyprland blurs
    // once and reuses) keeps a ticking clock from re-blurring the screen on every frame
    readonly property string desktopNamespace: "^mochi-desktop$"
    // the screen-area picker is a still frame of the screen: it must appear at once, unblurred
    readonly property string snipRule: 'hl.layer_rule({ ["no_anim"] = true, ["match"] = { ["namespace"] = "^mochi-snip$" } })'

    // Blur only where a surface is about as opaque as its background: just below the background's
    // opacity. A lower threshold also blurs behind the half-transparent anti-aliased edge of
    // rounded shapes, and with xray that edge picks up the wallpaper as a colored rim.
    function ignoreAlpha(opacity: real): string {
        return Math.max(0.01, Math.min(0.95, opacity - 0.05)).toFixed(2);
    }

    // The bar's least opaque fill, for where its blur stops: its background (or islands) and, with
    // separate pills, theirs, on every monitor's style. A fill hidden at 0 doesn't count, and
    // with none left nothing is blurred: a threshold near 0 blurred behind the shadows and the
    // soft edges of the pills, which showed as a bright ring around them.
    readonly property real barOpacity: {
        const bar = Config.bar;
        const styles = [bar.style, ...Object.values(bar.monitors ?? {}).map(m => m?.style ?? bar.style)];
        const fills = [];
        for (const style of styles) {
            const islands = style === "islands";
            if (!(islands && bar.pills))
                fills.push(bar.opacity);
            // Auto pills are the bar's islands on an islands bar, their own solid color elsewhere
            if (bar.pills)
                fills.push(bar.pillOpacity * (!bar.pillColor && islands ? bar.opacity : 1));
        }
        const shown = fills.filter(a => a > 0);
        return shown.length > 0 ? Math.min(...shown) : 1;
    }

    function rule(ns: string, xray: bool, opacity: real): string {
        return `hl.layer_rule({ ["blur"] = ${Config.appearance.blur}, ["ignore_alpha"] = ${ignoreAlpha(opacity)}, ["xray"] = ${xray}, ["no_anim"] = true, ["match"] = { ["namespace"] = "${ns}" } })`;
    }

    // Layer rules only affect surfaces created after them, so the bar waits for this.
    property bool rulesReady: !Wm.hyprland // nothing to wait for elsewhere

    // Hyprland answers these only when asked (on another compositor each one logged an error)
    function refreshMonitors(): void {
        if (Wm.hyprland)
            Hyprland.refreshMonitors();
    }
    function refreshToplevels(): void {
        if (Wm.hyprland)
            Hyprland.refreshToplevels();
    }
    function refreshWorkspaces(): void {
        if (Wm.hyprland)
            Hyprland.refreshWorkspaces();
    }

    property bool rulesAgain: false // asked for while they were being applied
    function applyRules(): void {
        if (!Wm.hyprland) {
            rulesReady = true;
            return;
        }
        if (rulesProc.running) {
            rulesAgain = true;
            return;
        }
        const blur = Config.appearance.blur;
        if (Hyprland.usingLua) {
            rulesProc.command = ["sh", "-c", `hyprctl eval ${quoteSh(rule(barNamespace, Config.appearance.barXray, root.barOpacity))} ; hyprctl eval ${quoteSh(rule(otherNamespaces, Config.appearance.panelXray, Config.appearance.panelOpacity))} ; hyprctl eval ${quoteSh(rule(desktopNamespace, true, Config.appearance.panelOpacity))} ; hyprctl eval ${quoteSh(snipRule)}`];
        } else {
            const all = "^mochi-(bar|panels|notifications|osd|dock|osk|desktop)$";
            rulesProc.command = ["hyprctl", "--batch", `keyword layerrule ${blur ? "blur" : "unset"},${all} ; keyword layerrule ignorealpha ${ignoreAlpha(root.barOpacity)},${barNamespace} ; keyword layerrule ignorealpha ${ignoreAlpha(Config.appearance.panelOpacity)},${otherNamespaces} ; keyword layerrule noanim,${all} ; keyword layerrule xray ${Config.appearance.barXray ? 1 : 0},${barNamespace} ; keyword layerrule xray ${Config.appearance.panelXray ? 1 : 0},${otherNamespaces} ; keyword layerrule xray 1,${desktopNamespace} ; keyword layerrule ignorealpha ${ignoreAlpha(Config.appearance.panelOpacity)},${desktopNamespace} ; keyword layerrule noanim,^mochi-snip$`];
        }
        rulesProc.running = true;
    }

    function quoteSh(s: string): string {
        return `'${s.replace(/'/g, "'\\''")}'`;
    }

    Process {
        id: rulesProc

        onExited: {
            root.rulesReady = true;
            if (root.rulesAgain) {
                root.rulesAgain = false;
                Qt.callLater(root.applyRules);
            }
        }
    }

    // Lua configs: as soon as the IPC knows it's Lua. Classic configs: shortly after start.
    // (through `lua`, as Quickshell never sends `usingLuaChanged`: the bar waited for a timer instead)
    onLuaChanged: if (lua && !rulesReady)
        applyRules()

    Timer {
        running: true
        interval: 700
        onTriggered: if (!root.rulesReady)
            root.applyRules()
    }

    // never keep the bar hidden if hyprctl is missing or hangs
    Timer {
        running: true
        interval: 2500
        onTriggered: root.rulesReady = true
    }

    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "configreloaded") {
                root.applyRules();
                root.submap = ""; // a reload drops you back to the normal keys
            } else if (event.name === "submap") {
                root.submap = event.data;
            }
        }
    }

    Connections {
        target: Config.appearance

        function onBlurChanged(): void {
            root.applyRules();
        }
        function onBarXrayChanged(): void {
            root.applyRules();
        }
        function onPanelXrayChanged(): void {
            root.applyRules();
        }
        function onPanelOpacityChanged(): void {
            reapply.restart();
        }
    }

    onBarOpacityChanged: reapply.restart()

    // opacity sliders fire on every step; apply once they settle
    Timer {
        id: reapply

        interval: 400
        onTriggered: root.applyRules()
    }
}
