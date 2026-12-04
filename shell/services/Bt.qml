pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter?.enabled ?? false
    // nearby devices that don't send a name would only show as an address ("2B-1E-FB-..."): hidden
    // unless they're already paired
    readonly property var devices: Bluetooth.devices.values.filter(d => d.paired || d.connected || !!d.deviceName).sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || (a.name ?? "").localeCompare(b.name ?? ""))
    readonly property var connected: devices.filter(d => d.connected)

    readonly property string icon: !enabled ? "bluetooth_disabled" : connected.length > 0 ? "bluetooth_connected" : "bluetooth"
    readonly property string label: !available ? "Unavailable" : !enabled ? "Off" : connected.length === 1 ? (connected[0].name || connected[0].deviceName) : connected.length > 1 ? `${connected.length} devices` : "On"

    function toggle(): void {
        if (adapter)
            adapter.enabled = !adapter.enabled;
    }

    function setScanning(on: bool): void {
        if (adapter && adapter.enabled)
            adapter.discovering = on;
    }

    function deviceIcon(d: var): string {
        const i = d?.icon ?? "";
        if (i.includes("headset") || i.includes("headphone"))
            return "headphones";
        if (i.includes("audio"))
            return "speaker";
        if (i.includes("mouse"))
            return "mouse";
        if (i.includes("keyboard"))
            return "keyboard";
        if (i.includes("phone"))
            return "smartphone";
        if (i.includes("gaming") || i.includes("joystick"))
            return "stadia_controller";
        return "bluetooth";
    }
}
