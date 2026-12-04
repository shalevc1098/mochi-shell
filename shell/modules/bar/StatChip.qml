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

    implicitWidth: stat === "gpu" && !SysStats.hasGpu ? 0 : inner.width + padding * 2
    padding: Style.gapSm + 2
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

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: root.icon
            size: root.bar.iconSize - 1
            color: root.warn > 0.9 ? Colors.error : Colors.surfaceVariantContent
        }

        MText {
            id: value

            anchors.verticalCenter: parent.verticalCenter
            // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
            // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
            property real widest: 0
            width: Math.max(implicitWidth, widest)
            onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
            text: root.label
            font.pixelSize: root.bar.textSmall
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
