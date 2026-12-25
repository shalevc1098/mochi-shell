pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// The power profile (power-profiles-daemon). Everything reads it here, never `PowerProfiles`
// directly: Quickshell calls the daemon the first time that's touched and the whole shell stops
// until it answers. The daemon starts only once the boot is done, so logging in before that left
// the screen without a bar for seconds. A command in the background asks for it first.
Singleton {
    id: root

    // the daemon runs, so `PowerProfiles` answers at once
    property bool up: false
    // its profile has been read too (a change before this is only mochi finding out what it is)
    property bool ready: false
    readonly property int profile: up ? PowerProfiles.profile : PowerProfile.Balanced
    readonly property bool hasPerformance: up && PowerProfiles.hasPerformanceProfile

    function set(value: int): void {
        if (ready && (value !== PowerProfile.Performance || hasPerformance))
            PowerProfiles.profile = value;
    }

    function cycle(): void {
        const order = [PowerProfile.PowerSaver, PowerProfile.Balanced];
        if (hasPerformance)
            order.push(PowerProfile.Performance);
        set(order[(order.indexOf(profile) + 1) % order.length]);
    }

    // starts the daemon if it isn't running, and ends once it is (without busctl, which comes with
    // systemd, there's nothing to wait with: go straight on). With no daemon installed it fails.
    Process {
        running: true
        command: ["sh", "-c", "command -v busctl > /dev/null || exit 0; exec busctl --system --timeout=120 call org.freedesktop.DBus /org/freedesktop/DBus org.freedesktop.DBus StartServiceByName su org.freedesktop.UPower.PowerProfiles 0 > /dev/null 2>&1"]
        onExited: code => root.up = code === 0
    }

    // Quickshell reads the profile in the background and doesn't say when it has
    Timer {
        running: root.up
        interval: 500
        onTriggered: root.ready = true
    }
}
