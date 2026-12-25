pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.UPower
import qs.config

// Automation rules (automation.rules): "when these all hold, do these", undone when they stop
// holding. Each rule:
//   { id, name, enabled, when: { ... }, then: { ... } }
// when (every one given must hold; a rule with none never applies):
//   fullscreen: true|false   a window is fullscreen (any monitor)
//   app: "regex"             the focused window's app id or title matches (any case)
//   battery: "battery" | "plugged" | "below:N"   on battery / plugged in / on battery under N %
//   media: "playing" | "stopped"
//   time: "HH:MM-HH:MM"      (may wrap midnight: "22:00-07:00")
//   sun: "day" | "night"     from the weather's sunrise / sunset
//   workspace: "1 2 3"       the focused workspace is one of these
// then (while it applies):
//   dnd, keepAwake, nightLight, hideBar, gameMode: true
//   theme: "dark" | "light";  powerProfile: "performance" | "balanced" | "power-saver"
//   onEnter / onExit: commands run when it starts / stops applying
Singleton {
    id: root

    readonly property var rules: Config.automation.rules ?? []

    // what the conditions look at
    readonly property bool anyFullscreen: Quickshell.screens.some(s => Hyprland.monitorFor(s)?.activeWorkspace?.hasFullscreen ?? false)
    // (`var`: a reload tears the services down under this binding, which then gives undefined)
    readonly property var focusedApp: {
        const t = Hyprland.activeToplevel;
        return t ? `${Apps.appIdOf(t)} ${t.title ?? ""}` : "";
    }
    readonly property bool onBattery: UPower.onBattery
    readonly property real batteryPercent: (UPower.displayDevice?.percentage ?? 1) * 100
    readonly property bool mediaPlaying: Players.active?.isPlaying ?? false
    readonly property string hhmm: Qt.formatDateTime(Time.now, "HH:mm")
    readonly property bool night: Weather.sunrise !== "" && Weather.sunset !== "" && (hhmm < Weather.sunrise || hhmm >= Weather.sunset)
    readonly property int workspace: Hyprland.focusedWorkspace?.id ?? 0

    function inWindow(range: string): bool {
        const m = /^(\d\d?:\d\d)\s*-\s*(\d\d?:\d\d)$/.exec(range.trim());
        if (!m)
            return false;
        const pad = t => t.length === 4 ? `0${t}` : t;
        const [from, to] = [pad(m[1]), pad(m[2])];
        return from <= to ? hhmm >= from && hhmm < to : hhmm >= from || hhmm < to;
    }

    function holds(rule: var): bool {
        if (!rule || rule.enabled === false)
            return false;
        const w = rule.when ?? {};
        let any = false;
        if (w.fullscreen !== undefined) {
            any = true;
            if (w.fullscreen !== anyFullscreen)
                return false;
        }
        if (w.app) {
            any = true;
            try {
                if (!new RegExp(w.app, "i").test(String(focusedApp ?? "")))
                    return false;
            } catch (e) {
                return false;
            }
        }
        if (w.battery) {
            any = true;
            if (w.battery === "battery" && !onBattery)
                return false;
            if (w.battery === "plugged" && onBattery)
                return false;
            if (w.battery.startsWith("below:") && !(onBattery && batteryPercent < Number(w.battery.slice(6))))
                return false;
        }
        if (w.media) {
            any = true;
            if ((w.media === "playing") !== mediaPlaying)
                return false;
        }
        if (w.time) {
            any = true;
            if (!inWindow(w.time))
                return false;
        }
        if (w.sun) {
            any = true;
            if ((w.sun === "night") !== night)
                return false;
        }
        if (w.workspace) {
            any = true;
            if (!String(w.workspace).split(/[\s,]+/).map(Number).includes(workspace))
                return false;
        }
        return any;
    }

    // per rule, whether it applies right now (same order as `rules`)
    readonly property var active: rules.map(r => holds(r))
    readonly property var activeRules: rules.filter((r, i) => active[i])

    function any(key: string): bool {
        return activeRules.some(r => r.then?.[key] === true);
    }
    // the last applying rule that sets it wins
    function last(key: string): string {
        const r = activeRules.filter(r => r.then?.[key]).pop();
        return r ? String(r.then[key]) : "";
    }

    readonly property bool dnd: any("dnd")
    readonly property bool keepAwake: any("keepAwake")
    readonly property bool nightLight: any("nightLight")
    readonly property bool hideBar: any("hideBar")
    readonly property bool gameMode: any("gameMode")
    readonly property string theme: last("theme")
    readonly property string powerProfile: last("powerProfile")

    // the theme goes through Config (the theme module can't read services)
    Binding {
        target: Config
        property: "modeOverride"
        value: root.theme
    }

    // commands when a rule starts / stops applying
    property var was: ({}) // the applying rules' keys -> what each runs when it stops
    function key(r: var, i: int): string {
        return r?.id ?? `${i}:${r?.name ?? ""}`;
    }
    onActiveChanged: {
        const now = {}, exits = {};
        rules.forEach((r, i) => {
            const k = key(r, i);
            exits[k] = r.then?.onExit ?? "";
            if (!active[i])
                return;
            now[k] = exits[k];
            if (was[k] === undefined && r.then?.onEnter)
                Apps.run(r.then.onEnter);
        });
        // (a rule deleted while it applied stops too)
        for (const k in was)
            if (now[k] === undefined && (exits[k] ?? was[k]))
                Apps.run(exits[k] ?? was[k]);
        was = now;
    }

    // power profile: set while a rule asks for one, then put back what it was (a rule that already
    // applies at login waits for the daemon)
    property int savedProfile: -1

    // What rules changed and has to go back (the power profile, Hyprland's look before game mode),
    // kept on disk: restarted while a rule applied, mochi took the rule's own values for yours.
    property bool restored: false // the file is read
    // a moment after that: a rule that still applies shows it by then, one that doesn't is undone
    property bool settled: false
    readonly property string hyprSession: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""

    function remember(): void {
        store.setText(JSON.stringify({
            profile: savedProfile,
            options: savedOptions,
            session: hyprSession
        }));
    }
    function begin(): void {
        restored = true;
        applyPowerProfile();
        applyGameMode();
    }

    FileView {
        id: store

        path: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/rules.json`
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(text());
                root.savedProfile = s.profile ?? -1;
                // a new Hyprland starts with its own settings
                root.savedOptions = s.session === root.hyprSession ? s.options ?? null : null;
            } catch (e) {}
            root.begin();
        }
        onLoadFailed: root.begin()
    }
    Timer {
        interval: 5000
        running: root.restored && root.optionsReady && !root.settled
        onTriggered: {
            root.settled = true;
            root.applyPowerProfile();
            root.applyGameMode();
        }
    }

    readonly property bool powerReady: PowerMode.ready
    onPowerReadyChanged: applyPowerProfile()
    onPowerProfileChanged: applyPowerProfile()

    function applyPowerProfile(): void {
        if (!powerReady || !restored)
            return;
        const map = {
            "performance": PowerProfile.Performance,
            "balanced": PowerProfile.Balanced,
            "power-saver": PowerProfile.PowerSaver
        };
        if (powerProfile && map[powerProfile] !== undefined) {
            if (savedProfile < 0) {
                savedProfile = PowerMode.profile;
                remember();
            }
            PowerMode.set(map[powerProfile]);
        } else if (savedProfile >= 0 && settled) {
            PowerMode.set(savedProfile);
            savedProfile = -1;
            remember();
        }
    }

    // game mode: Hyprland's animations, blur, shadows and gaps off; the values it had come back
    // after (live changes only: a Hyprland reload brings them back too)
    readonly property var gameOptions: ["animations:enabled", "decoration:blur:enabled", "decoration:shadow:enabled", "general:gaps_in", "general:gaps_out"]
    property var savedOptions: null
    readonly property var plainLook: ({
            "animations:enabled": 0,
            "decoration:blur:enabled": 0,
            "decoration:shadow:enabled": 0,
            "general:gaps_in": 0,
            "general:gaps_out": 0
        })
    readonly property bool optionsReady: Hypr.rulesReady // (which syntax Hyprland takes is known)
    onOptionsReadyChanged: applyGameMode()
    onGameModeChanged: applyGameMode()
    function applyGameMode(): void {
        if (!restored || !optionsReady)
            return;
        if (gameMode) {
            if (savedOptions)
                setOptions(plainLook);
            else
                saveOptions.running = true;
        } else if (savedOptions && settled) {
            setOptions(savedOptions);
            savedOptions = null;
            remember();
        }
    }
    // gaps: one number, or [top, right, bottom, left] when the sides differ
    function gap(v: var): string {
        if (!Array.isArray(v))
            return String(v);
        return Hypr.lua ? `{ top = ${v[0]}, right = ${v[1]}, bottom = ${v[2]}, left = ${v[3]} }` : v.join(" ");
    }
    function setOptions(values: var): void {
        const gapsIn = gap(values["general:gaps_in"]), gapsOut = gap(values["general:gaps_out"]);
        if (Hypr.lua) {
            const lua = `hl.config({ animations = { enabled = ${!!values["animations:enabled"]} }, decoration = { blur = { enabled = ${!!values["decoration:blur:enabled"]} }, shadow = { enabled = ${!!values["decoration:shadow:enabled"]} } }, general = { gaps_in = ${gapsIn}, gaps_out = ${gapsOut} } })`;
            Quickshell.execDetached(["hyprctl", "eval", lua]);
        } else {
            const b = v => v ? 1 : 0;
            Quickshell.execDetached(["hyprctl", "--batch", `keyword animations:enabled ${b(values["animations:enabled"])} ; keyword decoration:blur:enabled ${b(values["decoration:blur:enabled"])} ; keyword decoration:shadow:enabled ${b(values["decoration:shadow:enabled"])} ; keyword general:gaps_in ${gapsIn} ; keyword general:gaps_out ${gapsOut}`]);
        }
    }
    Process {
        id: saveOptions

        // one getoption per line, as JSON
        command: ["sh", "-c", root.gameOptions.map(o => `hyprctl -j getoption ${o}`).join(" ; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const vals = {};
                const objs = text.trim().split(/\n(?=\{)/);
                root.gameOptions.forEach((o, i) => {
                    try {
                        const j = JSON.parse(objs[i]);
                        // gaps come back as css "7 7 7 7", switches as bool
                        const css = j.css ?? j.custom;
                        const sides = css !== undefined ? String(css).trim().split(/\s+/).map(Number) : [];
                        vals[o] = css !== undefined ? (sides.length === 4 && sides.some(v => v !== sides[0]) ? sides : sides[0]) : j.bool !== undefined ? (j.bool ? 1 : 0) : (j.int ?? j.float ?? 0);
                    } catch (e) {
                        vals[o] = o.startsWith("general:") ? 0 : 1;
                    }
                });
                if (!root.gameMode)
                    return;
                root.savedOptions = vals;
                root.remember();
                root.setOptions(root.plainLook);
            }
        }
    }
}
