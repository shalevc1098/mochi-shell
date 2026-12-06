pragma Singleton

import QtQuick
import Quickshell
import qs.config

// Motion tokens. The spatial curves are the Material 3 Expressive spring approximations with
// their overshoot scaled by `animation.bounce`, so one setting makes the whole shell calmer or
// jellier. `animation.speed` scales every duration.
Singleton {
    id: root

    readonly property bool enabled: Config.animation.enabled
    readonly property real speed: Math.max(0.1, Config.animation.speed)
    readonly property real bounce: Math.max(0, Config.animation.bounce)
    // the farthest a move may swing past where it stops, in px (see curveFor)
    readonly property real overshoot: Math.max(0, Config.animation.overshoot)
    // How far hand-made shakes and hops swing (the dock's launch hop, the ringing bell, the lock
    // screen's wrong-password shake): 1 at the default bounciness, calmer below, wilder above.
    readonly property real sway: 0.4 + 0.5 * bounce

    // Spatial (position / size / shape): overshoot once, then glide back onto the target. Never
    // dip short of it after the overshoot: on small things (the workspace pill, a bar island's
    // edge) that second swing read as a 1-2 px wiggle before it settled.
    readonly property list<real> springFast: [0.42, 1 + 0.67 * bounce, 0.21, 1.0, 1, 1]
    readonly property list<real> spring: [0.38, 1 + 0.21 * bounce * 1.4, 0.22, 1.0, 1, 1]
    readonly property list<real> springSlow: [0.39, 1 + 0.29 * bounce * 1.3, 0.35, 1.0, 1, 1]
    // Effects (opacity / color): no overshoot.
    readonly property list<real> effects: [0.34, 0.8, 0.34, 1.0, 1, 1]
    readonly property list<real> effectsFast: [0.31, 0.94, 0.34, 1.0, 1, 1]
    // Exits: accelerate away, never bounce.
    readonly property list<real> exit: [0.3, 0.0, 0.8, 0.15, 1, 1]
    readonly property list<real> emphasized: [0.05, 0.7, 0.1, 1.0, 1, 1]
    // A panel closing: eases in and slows to a stop as it shrinks away. (The exit curve ended at
    // full speed, and the fade, done in the last quarter of the shrink, lasted only a few frames:
    // the panel seemed to stop and vanish instead of finishing.)
    readonly property list<real> close: [0.4, 0.0, 0.2, 1.0, 1, 1]
    readonly property list<real> standard: [0.2, 0.0, 0.0, 1.0, 1, 1]
    // Press feedback (squish and back): quick, and never past the resting size, where everything
    // scaled up would look blurry for a moment.
    readonly property list<real> press: [0.2, 0.0, 0.0, 1.0, 1, 1]

    readonly property int fast: d(Config.animation.timing.fast)
    readonly property int normal: d(Config.animation.timing.normal)
    readonly property int slow: d(Config.animation.timing.slow)
    readonly property int effectFast: d(Config.animation.timing.fadeFast)
    readonly property int effect: d(Config.animation.timing.fade)
    readonly property int effectSlow: d(Config.animation.timing.fadeSlow)
    readonly property int exitTime: d(Config.animation.timing.exit)

    function d(ms: real): int {
        return enabled ? Math.round(ms / speed) : 0;
    }

    function duration(kind: string): int {
        switch (kind) {
        case "fast":
            return fast;
        case "slow":
            return slow;
        case "effect":
            return effect;
        case "effectFast":
            return effectFast;
        case "effectSlow":
            return effectSlow;
        case "exit":
            return exitTime;
        case "close":
            return d(Config.animation.timing.close);
        case "emphasized":
            return d(Config.animation.timing.emphasized);
        case "press":
            return d(Config.animation.timing.press);
        default:
            return normal;
        }
    }

    // `curve(kind)` with a smaller bounce where it's needed for a move of `distance` px to swing
    // at most `room` px past its end. A spring's overshoot grows with the distance: in the same few
    // hundred ms a long move flew far past its target and snapped back fast while a short one
    // barely bounced (the workspace pill caps its own spring the same way). A spring curve
    // [x1, 1 + a, x2, 1] peaks 4a³ / (3a + 1)² past its target, whatever x1 and x2 are.
    function curveFor(kind: string, distance: real, room: real): list<real> {
        const c = curve(kind);
        const a = c[1] - 1;
        if (a <= 0 || c[3] !== 1 || !(distance > 0) || !(room > 0))
            return c;
        const most = room / distance;
        if (springPeak(a) <= most)
            return c;
        let lo = 0;
        let hi = a;
        for (let i = 0; i < 16; i++) {
            const mid = (lo + hi) / 2;
            if (springPeak(mid) > most)
                hi = mid;
            else
                lo = mid;
        }
        return [c[0], 1 + lo, c[2], c[3], 1, 1];
    }

    function springPeak(a: real): real {
        return a > 0 ? 4 * a * a * a / ((3 * a + 1) * (3 * a + 1)) : 0;
    }
    // how far past its end a kind of motion swings, as a share of the distance
    function peak(kind: string): real {
        const c = curve(kind);
        return c[3] === 1 ? springPeak(c[1] - 1) : 0;
    }

    function curve(kind: string): list<real> {
        switch (kind) {
        case "fast":
            return springFast;
        case "slow":
            return springSlow;
        case "effect":
        case "effectSlow":
            return effects;
        case "effectFast":
            return effectsFast;
        case "exit":
            return exit;
        case "close":
            return close;
        case "emphasized":
            return emphasized;
        case "standard":
            return standard;
        case "press":
            return press;
        default:
            return spring;
        }
    }
}
