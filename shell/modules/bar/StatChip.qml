import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// One system stat as its own pill (cpu / memory / gpu / temperature / disk).
// Click opens the System popout (sorted by this stat when it can be); middle click opens the
// system monitor app.
Chip {
    id: root

    tip: ({ cpu: "CPU", memory: "Memory", gpu: "Graphics card", temperature: "CPU temperature", disk: "Disk" })[stat] ?? ""

    required property string stat
    readonly property bool needsPolling: stat === "gpu" || stat === "disk"
    readonly property real warn: stat === "cpu" ? SysStats.cpu : stat === "memory" ? SysStats.memRatio : stat === "gpu" ? SysStats.gpuLoad : stat === "disk" ? SysStats.diskUsed / SysStats.diskTotal : (SysStats.cpuTemp - 40) / 50
    readonly property string icon: ({
            cpu: "developer_board",
            memory: "memory",
            gpu: "videogame_asset",
            temperature: "thermostat",
            disk: "hard_drive"
        })[stat] ?? "monitoring"
    readonly property string label: {
        switch (stat) {
        case "cpu":
            return `${Math.round(SysStats.cpu * 100)}%`;
        case "memory":
            return SysStats.gib(SysStats.memUsed);
        case "gpu":
            return `${Math.round(SysStats.gpuLoad * 100)}%`;
        case "temperature":
            return isNaN(SysStats.cpuTemp) ? "-" : `${Math.round(SysStats.cpuTemp)}°C`;
        case "disk":
            return `${Math.round(SysStats.diskUsed / SysStats.diskTotal * 100)}%`;
        }
        return "";
    }

    available: !(stat === "gpu" && !SysStats.hasGpu)
    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    active: Ui.isOpen("system", bar.screen?.name)

    Component.onCompleted: if (needsPolling)
        SysStats.watchers++
    Component.onDestruction: if (needsPolling)
        SysStats.watchers = Math.max(0, SysStats.watchers - 1)

    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton && Config.bar.systemMonitor) {
            Hypr.exec(Config.bar.systemMonitor);
            return;
        }
        const sort = stat === "memory" ? "memory" : "cpu";
        const isOpen = Ui.isOpen("system", bar.screen?.name);
        if (isOpen && Procs.sortBy === sort) {
            Ui.close();
            return;
        }
        Ui.systemSort = sort;
        Procs.sortBy = sort;
        if (!isOpen)
            bar.toggle("system", root);
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: root.icon
            size: root.bar.iconFor(root.widgetId) - 1
            color: root.warn > 0.9 ? Colors.error : Colors.surfaceVariantContent
        }

        MText {
            id: value

            visible: root.bar.opt(root.widgetId, "showValue", true)
            // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
            // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
            property real widest: 0
            width: root.vertical ? implicitWidth : Math.max(implicitWidth, widest)
            onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
            readonly property bool sideways: root.vertical
            onSidewaysChanged: widest = 0
            // down a side bar the units shrink to fit: 28.2 GiB -> 28G
            text: root.vertical ? root.label.replace(/^([\d.]+)\s*([KMGT])i?B$/, (m, n, u) => `${Number(n) >= 10 ? Math.round(Number(n)) : n}${u}`) : root.label
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
