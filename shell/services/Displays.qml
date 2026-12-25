pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.config

// Monitor settings (Settings > Displays): resolution, refresh rate, scale, rotation, VRR and the
// arrangement. Like Windows, every change applies right away through Hyprland and starts a 15 s
// "keep these settings?" countdown (modules/displays/ConfirmDisplays) that goes back to the last
// kept settings unless confirmed; more changes meanwhile restart it. Hyprland forgets runtime changes
// when its config reloads, so with `displays.keep` mochi re-applies the kept settings after every
// start and reload; "Copy for Nix" / "Copy as Lua" give lines for a declarative config instead.
Singleton {
    id: root

    // { name, desc, make, model, width, height, refresh, x, y, scale, transform, vrr, disabled, modes: [{ w, h, hz, text }] }
    property var monitors: []
    property var draft: ({}) // name -> { mode, x, y, scale, transform, vrr, disabled }
    property var previous: null // the settings to go back to while confirming
    property int countdown: 0
    readonly property bool confirming: previous !== null
    property bool identifying: false
    // which config this setup uses, for "Copy config": nix (Hyprland's config comes from the Nix
    // store, e.g. home-manager) | lua | conf
    property string configKind: Hypr.lua ? "lua" : "conf"
    readonly property var scales: [1, 1.2, 1.25, 1.333333, 1.5, 1.6, 1.666667, 1.75, 1.875, 2, 2.5, 3]

    function byName(name: string): var {
        return monitors.find(m => m.name === name) ?? null;
    }

    // the output names Hyprland matches by: the monitor's description survives port changes
    function ident(m: var): string {
        return m.desc ? `desc:${m.desc}` : m.name;
    }

    function parseMode(text: string): var {
        const m = (text ?? "").match(/^(\d+)x(\d+)@([\d.]+)/);
        return m ? {
            w: Number(m[1]),
            h: Number(m[2]),
            hz: Number(m[3])
        } : null;
    }

    // what a monitor is set to now, as a draft entry
    function live(m: var): var {
        const same = m.modes.filter(x => x.w === m.width && x.h === m.height);
        const best = same.sort((a, b) => Math.abs(a.hz - m.refresh) - Math.abs(b.hz - m.refresh))[0];
        return {
            mode: best?.text ?? `${m.width}x${m.height}@${m.refresh.toFixed(2)}Hz`,
            x: m.x,
            y: m.y,
            scale: m.scale,
            transform: m.transform,
            vrr: m.vrr ? 1 : 0,
            disabled: m.disabled
        };
    }

    // the logical (scaled, rotated) size a draft entry takes on the desktop
    function logical(entry: var): var {
        const mode = parseMode(entry.mode) ?? {
            w: 1920,
            h: 1080
        };
        const w = Math.round(mode.w / entry.scale), h = Math.round(mode.h / entry.scale);
        return entry.transform % 2 === 1 ? {
            w: h,
            h: w
        } : {
            w,
            h
        };
    }

    // scales that give a whole-pixel desktop size for a mode (Hyprland refuses the rest)
    function scalesFor(modeText: string): var {
        const mode = parseMode(modeText);
        if (!mode)
            return [1];
        return scales.filter(s => Math.abs(mode.w / s - Math.round(mode.w / s)) < 0.01 && Math.abs(mode.h / s - Math.round(mode.h / s)) < 0.01);
    }

    function resetDraft(): void {
        const d = {};
        for (const m of monitors)
            d[m.name] = live(m);
        draft = d;
    }

    function differs(name: string): bool {
        const m = byName(name), e = draft[name];
        if (!m || !e)
            return false;
        const l = live(m);
        return e.disabled !== l.disabled || !e.disabled && (e.mode !== l.mode || e.x !== l.x || e.y !== l.y || Math.abs(e.scale - l.scale) > 0.001 || e.transform !== l.transform || e.vrr !== l.vrr);
    }

    // change one monitor; when its size changes, the monitors beside / below it move along
    function set(name: string, changes: var): void {
        const d = Object.assign({}, draft);
        const before = d[name];
        if (!before)
            return;
        const after = Object.assign({}, before, changes);
        if (!("scale" in changes) && "mode" in changes && !scalesFor(after.mode).some(s => Math.abs(s - after.scale) < 0.001))
            after.scale = scalesFor(after.mode).reduce((a, b) => Math.abs(b - after.scale) < Math.abs(a - after.scale) ? b : a, 1);
        const a = logical(before), b = logical(after);
        if (!("x" in changes) && (a.w !== b.w || a.h !== b.h)) {
            for (const other in d) {
                if (other === name || d[other].disabled)
                    continue;
                const o = Object.assign({}, d[other]);
                if (o.x >= before.x + a.w - 1)
                    o.x += b.w - a.w;
                if (o.y >= before.y + a.h - 1)
                    o.y += b.h - a.h;
                d[other] = o;
            }
        }
        d[name] = after;
        draft = normalized(d);
        apply();
    }

    // shift everything so the arrangement starts at 0,0
    function normalized(d: var): var {
        const on = Object.keys(d).filter(n => !d[n].disabled);
        if (on.length === 0)
            return d;
        const minX = Math.min(...on.map(n => d[n].x)), minY = Math.min(...on.map(n => d[n].y));
        if (minX === 0 && minY === 0)
            return d;
        const out = {};
        for (const n in d)
            out[n] = Object.assign({}, d[n], d[n].disabled ? {} : {
                x: d[n].x - minX,
                y: d[n].y - minY
            });
        return out;
    }

    // --- config text ---

    // `full`: spell out rotation, VRR and "not disabled" even when they're the default. Applied
    // live, a rule that leaves them out keeps the monitor's current ones, so reverting a rotation
    // or turning a monitor back on did nothing. Copied into a config, the defaults are left out.
    function luaLine(m: var, e: var, full: bool): string {
        if (e.disabled)
            return `hl.monitor({ output = ${JSON.stringify(ident(m))}, disabled = true })`;
        const parts = [`output = ${JSON.stringify(ident(m))}`, `mode = ${JSON.stringify(e.mode)}`, `position = "${e.x}x${e.y}"`, `scale = ${+e.scale.toFixed(6)}`];
        if (e.transform || full)
            parts.push(`transform = ${e.transform ?? 0}`);
        if (e.vrr || full)
            parts.push(`vrr = ${e.vrr ?? 0}`);
        // a monitor that was turned off stays off unless the rule says otherwise
        if (full)
            parts.push("disabled = false");
        return `hl.monitor({ ${parts.join(", ")} })`;
    }

    // the classic config's `monitor = ...` value
    function keywordLine(m: var, e: var, full: bool): string {
        if (e.disabled)
            return `${ident(m)},disable`;
        return `${ident(m)},${e.mode.replace(/Hz$/, "")},${e.x}x${e.y},${+e.scale.toFixed(6)}${e.transform || full ? `,transform,${e.transform ?? 0}` : ""}${e.vrr || full ? `,vrr,${e.vrr ?? 0}` : ""}`;
    }

    function luaConfig(): string {
        return monitors.map(m => luaLine(m, draft[m.name] ?? live(m))).join("\n");
    }

    // `monitor = ...` lines for the classic hyprland.conf
    function confConfig(): string {
        return monitors.map(m => `monitor = ${keywordLine(m, draft[m.name] ?? live(m))}`).join("\n");
    }

    // in the shape of a home-manager list of monitor attrsets (Lua-config Hyprland)
    function nixConfig(): string {
        const out = ["["];
        for (const m of monitors) {
            const e = draft[m.name] ?? live(m);
            out.push("  {");
            out.push(`    output = ${JSON.stringify(ident(m))};`);
            if (e.disabled) {
                out.push("    disabled = true;");
            } else {
                out.push(`    mode = ${JSON.stringify(e.mode)};`);
                out.push(`    position = "${e.x}x${e.y}";`);
                out.push(`    scale = ${+e.scale.toFixed(6)};`);
                if (e.transform)
                    out.push(`    transform = ${e.transform};`);
                if (e.vrr)
                    out.push(`    vrr = ${e.vrr};`);
            }
            out.push("  }");
        }
        out.push("]");
        return out.join("\n");
    }

    // --- applying ---

    property var waiting: null
    function run(entries: var): void {
        const cmds = [];
        for (const m of monitors) {
            const e = entries[m.name];
            if (!e)
                continue;
            if (Hypr.lua)
                cmds.push(`hyprctl eval ${Hypr.quoteSh(luaLine(m, e, true))}`);
            else
                cmds.push(`hyprctl keyword monitor ${Hypr.quoteSh(keywordLine(m, e, true))}`);
        }
        if (cmds.length === 0)
            return;
        // still applying the last ones: these go after them
        if (applier.running) {
            waiting = Object.assign({}, waiting ?? {}, entries);
            return;
        }
        applier.command = ["sh", "-c", cmds.join(" ; ")];
        applier.running = true;
    }

    // put the draft on screen; the first change since the last kept settings remembers them
    function apply(): void {
        const next = {};
        for (const m of monitors)
            if (differs(m.name))
                next[m.name] = draft[m.name];
        // never turn every monitor off
        if (monitors.every(m => (draft[m.name] ?? live(m)).disabled)) {
            resetDraft();
            return;
        }
        if (Object.keys(next).length === 0)
            return;
        if (!confirming) {
            const prev = {};
            for (const m of monitors)
                prev[m.name] = live(m);
            previous = prev;
        }
        countdown = 15;
        confirmTimer.restart();
        run(next);
    }

    function keep(): void {
        confirmTimer.stop();
        previous = null;
        if (Config.displays.keep)
            save();
    }

    // back to the last kept settings (only the monitors that changed)
    function revert(): void {
        confirmTimer.stop();
        const prev = previous;
        previous = null;
        if (!prev)
            return;
        const back = {};
        for (const m of monitors) {
            const was = prev[m.name], now = live(m);
            if (was && JSON.stringify(was) !== JSON.stringify(now))
                back[m.name] = was;
        }
        draft = Object.assign({}, draft, prev);
        run(back);
    }

    // what `displays.keep` re-applies: every monitor as it is in the draft, by description (the
    // ones not plugged in right now keep theirs)
    function save(): void {
        const out = Object.assign({}, Config.displays.monitors ?? {});
        for (const m of monitors)
            out[ident(m)] = draft[m.name] ?? live(m);
        Config.displays.monitors = out;
    }

    property bool reapplyPending: false

    function reapplySaved(): void {
        const saved = Config.displays.monitors ?? {};
        if (!Config.displays.keep || Object.keys(saved).length === 0)
            return;
        // the monitor list isn't read yet: do it once it is
        if (monitors.length === 0) {
            reapplyPending = true;
            return;
        }
        reapplyPending = false;
        const entries = {};
        for (const m of monitors)
            if (saved[ident(m)])
                entries[m.name] = saved[ident(m)];
        // never turn every monitor off (a laptop's screen kept off beside one that's not here now)
        if (monitors.some(m => !(entries[m.name] ?? live(m)).disabled))
            run(entries);
    }

    // monitors just plugged in: their kept settings, once they're in the list
    property var arrived: []
    function welcome(): void {
        const names = arrived;
        arrived = [];
        if (!Config.displays.keep || confirming)
            return;
        const saved = Config.displays.monitors ?? {}, entries = {};
        for (const m of monitors) {
            const e = saved[ident(m)];
            if (names.includes(m.name) && e && JSON.stringify(e) !== JSON.stringify(live(m)))
                entries[m.name] = e;
        }
        // never turn every monitor off
        if (monitors.some(m => !(entries[m.name] ?? live(m)).disabled))
            run(entries);
    }

    function identify(): void {
        identifying = true;
        identifyTimer.restart();
    }

    function refresh(): void {
        if (!reader.running)
            reader.running = true;
    }

    Timer {
        id: confirmTimer

        interval: 1000
        repeat: true
        onTriggered: {
            root.countdown--;
            if (root.countdown <= 0)
                root.revert();
        }
    }

    Timer {
        id: identifyTimer

        interval: 2500
        onTriggered: root.identifying = false
    }

    // read the monitors again once a change has settled (a mode switch takes a moment; once more
    // a bit later in case the first read was too early)
    Timer {
        id: settle

        interval: 700
        onTriggered: {
            root.refresh();
            settleAgain.restart();
        }
    }
    Timer {
        id: settleAgain

        interval: 1800
        onTriggered: root.refresh()
    }

    Process {
        id: applier

        onRunningChanged: {
            if (running)
                return;
            settle.restart();
            const next = root.waiting;
            root.waiting = null;
            if (next)
                Qt.callLater(root.run, next);
        }
    }

    Process {
        id: reader

        command: ["hyprctl", "monitors", "all", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.monitors = JSON.parse(text).map(m => ({
                                name: m.name,
                                desc: m.description ?? "",
                                make: m.make ?? "",
                                model: m.model ?? "",
                                width: m.width,
                                height: m.height,
                                refresh: m.refreshRate,
                                x: m.x,
                                y: m.y,
                                scale: m.scale,
                                transform: m.transform ?? 0,
                                vrr: !!m.vrr,
                                disabled: !!m.disabled,
                                modes: (m.availableModes ?? []).map(t => {
                                    const p = root.parseMode(t);
                                    return p ? Object.assign(p, {
                                        text: t
                                    }) : null;
                                }).filter(x => x)
                            })).sort((a, b) => a.x - b.x);
                } catch (e) {
                    root.monitors = [];
                }
                root.resetDraft();
                if (root.reapplyPending)
                    root.reapplySaved();
                if (root.arrived.some(n => root.byName(n)))
                    root.welcome();
            }
        }
    }

    // monitors plugged in or out, and the config reloading (which drops runtime changes)
    Connections {
        target: Hyprland

        function onRawEvent(event: HyprlandEvent): void {
            if (event.name === "monitoradded")
                root.arrived = [...root.arrived, event.data];
            if (["monitoradded", "monitorremoved", "monitoraddedv2", "monitorremovedv2"].includes(event.name)) {
                root.refresh();
                settle.restart();
            }
            else if (event.name === "configreloaded") {
                root.reapplySaved();
                settle.restart();
            }
        }
    }

    // kept settings come back when mochi starts (Hyprland started with its own config)
    Connections {
        target: Hypr

        function onRulesReadyChanged(): void {
            if (Hypr.rulesReady)
                root.reapplySaved();
        }
    }

    Process {
        running: true
        command: ["sh", "-c", "for f in \"${XDG_CONFIG_HOME:-$HOME/.config}\"/hypr/hyprland.lua \"${XDG_CONFIG_HOME:-$HOME/.config}\"/hypr/hyprland.conf; do [ -e \"$f\" ] && readlink -f \"$f\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.includes("/nix/store/"))
                    root.configKind = "nix";
            }
        }
    }

    Component.onCompleted: {
        refresh();
        if (Hypr.rulesReady)
            reapplySaved();
    }
}
