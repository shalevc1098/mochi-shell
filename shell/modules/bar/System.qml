import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// CPU and memory at a glance. Clicking the CPU or memory part opens the system popout sorted
// by it; middle click opens the full system monitor app from the config.
Chip {
    id: root

    function open(sort: string): void {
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

    available: Config.bar.system.cpu || Config.bar.system.memory

    active: Ui.isOpen("system", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton && Config.bar.systemMonitor)
            Hypr.exec(Config.bar.systemMonitor);
        else
            // only one shown: the whole pill is that one
            open(!Config.bar.system.memory || (Config.bar.system.cpu && (root.vertical ? mouse.y < cpuPart.y + cpuPart.height + inner.spacing / 2 + root.padding : mouse.x < cpuPart.x + cpuPart.width + inner.spacing / 2 + root.padding)) ? "cpu" : "memory");
    }

    ChipLayout {
        id: inner

        chip: root
        spacing: Style.space(Config.bar.system.gap)

        ChipLayout {
            id: cpuPart

            chip: root
            visible: Config.bar.system.cpu
            spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

            Icon {
                icon: "developer_board"
                size: root.bar.iconFor(root.widgetId) - 1
                color: SysStats.cpu > 0.85 ? Colors.error : Colors.surfaceVariantContent
            }
            MText {
                id: cpuText

                // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
                // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
                property real widest: 0
                width: root.vertical ? implicitWidth : Math.max(implicitWidth, widest)
                onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
                readonly property bool sideways: root.vertical
                onSidewaysChanged: widest = 0
                text: `${Math.round(SysStats.cpu * 100)}%`
                font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
                font.features: ({
                        "tnum": 1
                    })
            }
        }

        ChipLayout {
            chip: root
            visible: Config.bar.system.memory
            spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

            Icon {
                icon: "memory"
                size: root.bar.iconFor(root.widgetId) - 1
                color: SysStats.memRatio > 0.9 ? Colors.error : Colors.surfaceVariantContent
            }
            MText {
                id: memText

                // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
                // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
                property real widest: 0
                width: root.vertical ? implicitWidth : Math.max(implicitWidth, widest)
                onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
                readonly property bool sideways: root.vertical
                onSidewaysChanged: widest = 0
                // down a side bar the units shrink to fit: 28.2 GiB -> 28G
                text: root.vertical ? SysStats.gib(SysStats.memUsed).replace(/^([\d.]+)\s*([KMGT])i?B$/, (m, n, u) => `${Number(n) >= 10 ? Math.round(Number(n)) : n}${u}`) : SysStats.gib(SysStats.memUsed)
                font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
                font.features: ({
                        "tnum": 1
                    })
            }
        }
    }
}
