pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.services
import qs.theme
import qs.components
import qs.modules.settings

// Tailscale: switch it on and off, pick an exit node, and see the tailnet's devices. Tap a device
// to copy its address.
PageFrame {
    id: root

    property string show: "online" // online | mine | all
    property bool picking: false // the exit node list is open
    property string copied: "" // the device whose address was just copied
    readonly property var shown: Tailscale.peers.filter(p => show === "all" || (show === "mine" ? p.mine : p.online))

    title: "Tailscale"
    showSwitch: Tailscale.backend !== "NeedsLogin"
    checked: Tailscale.connected
    onToggled: Tailscale.setUp(!Tailscale.connected)

    function osName(os: string): string {
        return ({
                linux: "Linux",
                windows: "Windows",
                macOS: "macOS",
                iOS: "iOS",
                android: "Android",
                tvOS: "tvOS"
            })[os] ?? os;
    }
    function osIcon(os: string): string {
        return ({
                linux: "computer",
                windows: "desktop_windows",
                macOS: "laptop_mac",
                iOS: "phone_iphone",
                android: "phone_android",
                tvOS: "tv"
            })[os] ?? "devices";
    }
    function ago(ms: real): string {
        const m = Math.floor((Date.now() - ms) / 60000);
        if (ms <= 0 || m < 0)
            return "offline";
        if (m < 1)
            return "seen just now";
        if (m < 60)
            return `seen ${m} min ago`;
        if (m < 1440)
            return `seen ${Math.floor(m / 60)} h ago`;
        return `seen ${Math.floor(m / 1440)} d ago`;
    }
    function copy(d: var): void {
        Quickshell.execDetached(["wl-copy", "--", d.ip]);
        copied = d.key;
        copiedTimer.restart();
    }

    // tailscaled stopped answering: its tile is gone, so its page goes too
    Connections {
        target: Tailscale

        function onAvailableChanged(): void {
            if (!Tailscale.available)
                Ui.controlPage = "";
        }
    }

    Timer {
        id: copiedTimer

        interval: 1500
        onTriggered: root.copied = ""
    }

    MText {
        visible: Tailscale.error !== ""
        width: parent.width
        leftPadding: Style.gapMd
        rightPadding: Style.gapMd
        bottomPadding: Style.gapSm
        text: Tailscale.error
        color: Colors.error
        font.pixelSize: Style.textSm
        wrapMode: Text.Wrap
    }

    MText {
        visible: !Tailscale.connected
        width: parent.width
        height: 44
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: Tailscale.busy === "up" ? "Connecting..." : Tailscale.backend === "NeedsLogin" ? "Signed out: run tailscale login" : "Tailscale is off"
        color: Colors.surfaceVariantContent
    }

    // exit node: one of the devices that offers to carry all traffic
    ListRow {
        visible: Tailscale.connected && Tailscale.exitNodes.length > 0
        icon: "alt_route"
        title: "Exit node"
        subtitle: Tailscale.busy === "exit" ? "Switching..." : Tailscale.exitNode?.name ?? "None"
        trailing: root.picking ? "expand_less" : "expand_more"
        selected: Tailscale.exitNode !== null
        busy: Tailscale.busy === "exit"
        onClicked: root.picking = !root.picking
    }

    Repeater {
        model: root.picking && Tailscale.connected ? [null, ...Tailscale.exitNodes] : []

        ListRow {
            required property var modelData

            icon: modelData ? root.osIcon(modelData.os) : "block"
            title: modelData?.name ?? "None"
            subtitle: !modelData ? "Straight to the internet" : modelData.online ? modelData.ip : "Offline"
            trailing: (modelData ? modelData.exitNode : !Tailscale.exitNode) ? "check" : ""
            onClicked: {
                Tailscale.useExitNode(modelData?.ip ?? "");
                root.picking = false;
            }
        }
    }

    ListRow {
        visible: Tailscale.connected && Tailscale.exitNode !== null
        icon: "lan"
        title: "Allow LAN access"
        subtitle: "Reach your local network while using the exit node"
        selected: Tailscale.lanAccess
        busy: Tailscale.busy === "lan"
        onClicked: Tailscale.setLanAccess(!Tailscale.lanAccess)
    }

    Item {
        visible: Tailscale.connected
        width: parent.width
        height: 48

        Choice {
            anchors.left: parent.left
            anchors.leftMargin: Style.gapXs
            anchors.verticalCenter: parent.verticalCenter
            value: root.show
            options: [
                {
                    value: "online",
                    label: "Online"
                },
                {
                    value: "mine",
                    label: "Mine"
                },
                {
                    value: "all",
                    label: "All"
                }
            ]
            onPicked: v => root.show = v
        }
    }

    ListRow {
        visible: Tailscale.connected && Tailscale.me !== null
        icon: root.osIcon(Tailscale.me?.os ?? "")
        title: Tailscale.me?.name ?? ""
        subtitle: root.copied === Tailscale.me?.key ? `Copied ${Tailscale.me.ip}` : `This device · ${Tailscale.me?.ip ?? ""}`
        trailing: "content_copy"
        selected: true
        onClicked: root.copy(Tailscale.me)
    }

    Repeater {
        // keyed: the list is read again every 5 s, and a plain array model rebuilt the rows under
        // the pointer
        model: ScriptModel {
            values: Tailscale.connected ? root.shown : []
            objectProp: "key"
        }

        ListRow {
            required property var modelData

            opacity: modelData.online ? 1 : 0.6
            icon: root.osIcon(modelData.os)
            title: modelData.name
            subtitle: {
                const d = modelData;
                if (root.copied === d.key)
                    return `Copied ${d.ip}`;
                if (!d.online)
                    return `${d.ip} · ${root.ago(d.lastSeen)}`;
                const path = d.direct ? "direct" : d.active && d.relay ? `relayed (${d.relay})` : "";
                return [d.ip, root.osName(d.os), path].filter(x => x).join(" · ");
            }
            trailing: "content_copy"
            onClicked: root.copy(modelData)
        }
    }

    MText {
        visible: Tailscale.connected && root.shown.length === 0
        width: parent.width
        height: 44
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.show === "online" ? "No other devices online" : "No other devices"
        color: Colors.surfaceVariantContent
    }
}
