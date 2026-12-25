pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Lock, screens off and sleep after a while without input (`idle` in the config). Each step has its
// own timer from your last input, and anything that holds the screen awake (a playing video,
// keep awake) holds them all off. Moving the mouse or typing turns the screens back on.
Singleton {
    id: root

    readonly property bool enabled: Config.idle.enabled
    // true while mochi turned the screens off
    property bool screensOff: false

    // seconds for a step, or 0 when it's off
    function after(minutes: real): real {
        return root.enabled && minutes > 0 ? minutes * 60 : 0;
    }

    // Each monitor is made fresh whenever its setting changes: an IdleMonitor that is switched on
    // (or given a new timeout) after it was created never reports idle, so turning idle on in
    // Settings did nothing until a restart. A Variants delegate per timeout gets rebuilt instead.
    Variants {
        model: root.after(Config.idle.lockAfter) > 0 ? [root.after(Config.idle.lockAfter)] : []

        IdleMonitor {
            required property real modelData

            timeout: modelData
            respectInhibitors: true
            onIsIdleChanged: if (isIdle)
                Session.lock()
        }
    }

    Variants {
        model: root.after(Config.idle.screenOffAfter) > 0 ? [root.after(Config.idle.screenOffAfter)] : []

        IdleMonitor {
            required property real modelData

            timeout: modelData
            respectInhibitors: true
            onIsIdleChanged: {
                if (isIdle && !root.screensOff) {
                    root.screensOff = true;
                    Hypr.dpms(false);
                } else if (!isIdle && root.screensOff) {
                    root.screensOff = false;
                    Hypr.dpms(true);
                }
            }
            // switched off or changed while the screens are off: bring them back
            Component.onDestruction: if (root.screensOff) {
                root.screensOff = false;
                Hypr.dpms(true);
            }
        }
    }

    Variants {
        model: root.after(Config.idle.suspendAfter) > 0 ? [root.after(Config.idle.suspendAfter)] : []

        IdleMonitor {
            required property real modelData

            timeout: modelData
            respectInhibitors: true
            onIsIdleChanged: {
                if (!isIdle)
                    return;
                // wake up locked when locking is on
                if (root.after(Config.idle.lockAfter) > 0)
                    Session.lockAndSuspend();
                else
                    Session.suspend();
            }
        }
    }
}
