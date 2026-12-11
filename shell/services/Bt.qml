pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import qs.config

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

    // connected devices that tell their battery (headphones, controllers, mice...)
    readonly property var batteries: connected.filter(d => level(d) >= 0)
    // 0..1, or -1 when the device doesn't say
    function level(d: var): real {
        if (!d)
            return -1;
        if (d.batteryAvailable)
            return d.battery;
        return kernel[d.address] ?? -1;
    }
    function batteryText(d: var): string {
        const l = level(d);
        return l >= 0 ? `${Math.round(l * 100)}%` : "";
    }

    // Game controllers (hid-playstation, hid-sony, hid-nintendo) and some HID mice and keyboards
    // tell their battery to the kernel, not to BlueZ: a power supply named after their address
    // (ps-controller-battery-d0:bc:...). Read while one is connected; one that has none after a
    // few tries (a speaker) isn't asked again until it reconnects. The kernel registers it about
    // a second after BlueZ says connected, so the first reads come quickly.
    property var kernel: ({}) // address -> 0..1
    property var misses: ({}) // address -> reads that found nothing
    readonly property var kernelAsk: connected.filter(d => !d.batteryAvailable && (misses[d.address] ?? 0) < 8)
    onConnectedChanged: {
        const m = {};
        for (const d of connected)
            if (misses[d.address] !== undefined)
                m[d.address] = misses[d.address];
        if (Object.keys(m).length !== Object.keys(misses).length)
            misses = m;
    }

    Timer {
        running: root.kernelAsk.length > 0
        // quick while a device just connected hasn't shown up there yet
        interval: root.kernelAsk.every(d => root.kernel[d.address] !== undefined) ? 60000 : 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: kernelRead.running = true
    }

    Process {
        id: kernelRead

        command: ["sh", "-c", "grep -Hs . /sys/class/power_supply/*/capacity"]
        stdout: StdioCollector {
            onStreamFinished: root.readKernel(text)
        }
    }

    function readKernel(text: string): void {
        const found = [];
        for (const line of text.split("\n")) {
            const m = line.match(/^\/sys\/class\/power_supply\/([^/]+)\/capacity:(\d+)$/);
            if (m)
                found.push([m[1].toLowerCase(), Number(m[2]) / 100]);
        }
        const k = {};
        const miss = Object.assign({}, misses);
        for (const d of kernelAsk) {
            const hit = found.find(f => f[0].includes(d.address.toLowerCase()));
            if (hit) {
                k[d.address] = hit[1];
                delete miss[d.address];
            } else {
                miss[d.address] = (miss[d.address] ?? 0) + 1;
            }
        }
        kernel = k;
        misses = miss;
    }
    function batteryIcon(level: real): string {
        if (level <= 0.1)
            return "battery_alert";
        const bars = Math.min(6, Math.floor(level * 7));
        return level >= 0.95 ? "battery_full" : `battery_${bars}_bar`;
    }

    // a device running low: one notification, again only after it has charged a bit
    property var warned: ({})
    Timer {
        running: Config.bluetooth.lowBattery > 0 && root.batteries.length > 0
        interval: 60000
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            const w = Object.assign({}, root.warned);
            for (const d of root.batteries) {
                const pct = Math.round(root.level(d) * 100);
                const key = d.address;
                if (pct <= Config.bluetooth.lowBattery && !w[key]) {
                    w[key] = true;
                    Notifs.notify("Bluetooth", "symbol:battery_alert", `${d.name || d.deviceName} battery low`, `${pct}% left`);
                } else if (pct > Config.bluetooth.lowBattery + 5) {
                    delete w[key];
                }
            }
            root.warned = w;
        }
    }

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
