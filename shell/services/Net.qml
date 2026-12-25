pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wifi: devices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var wired: devices.find(d => d.type === DeviceType.Wired && d.connected) ?? null
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool hasWifi: wifi !== null && Networking.wifiHardwareEnabled
    readonly property var networks: wifi ? wifi.networks.values.slice().sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength)) : []
    readonly property var activeWifi: networks.find(n => n.connected) ?? null
    readonly property bool online: wired !== null || activeWifi !== null

    readonly property string icon: {
        if (wired)
            return "lan";
        if (activeWifi)
            return wifiIcon(activeWifi.signalStrength);
        if (hasWifi && wifiEnabled)
            return "wifi_find";
        if (hasWifi)
            return "wifi_off";
        return "signal_disconnected";
    }

    readonly property string label: wired ? "Ethernet" : activeWifi ? activeWifi.name : hasWifi && wifiEnabled ? "Not connected" : hasWifi ? "Off" : "Offline"

    function wifiIcon(strength: real): string {
        if (strength >= 0.75)
            return "signal_wifi_4_bar";
        if (strength >= 0.5)
            return "network_wifi_3_bar";
        if (strength >= 0.25)
            return "network_wifi_2_bar";
        return "network_wifi_1_bar";
    }

    // Transfer rates in bytes per second, summed over real interfaces (a VPN's traffic goes through
    // one of those too: counting its own interface doubled it). Sampled once a second
    // while something shows them (`speedWatchers` > 0).
    property int speedWatchers: 0
    property real rxRate: 0
    property real txRate: 0
    property var lastSample: null

    function formatRate(bytesPerSec: real, bits: bool): string {
        let v = bits ? bytesPerSec * 8 : bytesPerSec;
        const units = bits ? ["b", "Kb", "Mb", "Gb"] : ["B", "K", "M", "G"];
        let i = 0;
        while (v >= 1000 && i < units.length - 1) {
            v /= 1024;
            i++;
        }
        return `${v >= 100 || i === 0 ? Math.round(v) : v.toFixed(1)}${units[i]}${bits ? "/s" : ""}`;
    }

    Timer {
        interval: 1000
        running: root.speedWatchers > 0
        repeat: true
        triggeredOnStart: true
        onTriggered: netDev.reload()
        onRunningChanged: if (!running)
            root.lastSample = null
    }

    FileView {
        id: netDev

        path: "/proc/net/dev"
        printErrors: false
        onLoaded: {
            let rx = 0, tx = 0;
            for (const line of text().split("\n").slice(2)) {
                const [name, rest] = line.split(":");
                const iface = (name ?? "").trim();
                if (!rest || /^(lo$|veth|docker|br-|br\d|virbr|vnet|tun|tap|tailscale|wg|nordlynx|proton|zt|ppp|dummy|ifb)/.test(iface))
                    continue;
                const f = rest.trim().split(/\s+/);
                rx += Number(f[0]);
                tx += Number(f[8]);
            }
            const now = Date.now();
            const last = root.lastSample;
            if (last && now > last.time) {
                const dt = (now - last.time) / 1000;
                root.rxRate = Math.max(0, (rx - last.rx) / dt);
                root.txRate = Math.max(0, (tx - last.tx) / dt);
            }
            root.lastSample = {
                time: now,
                rx,
                tx
            };
        }
    }

    function toggleWifi(): void {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function setScanning(on: bool): void {
        if (wifi)
            wifi.scannerEnabled = on;
    }
}
