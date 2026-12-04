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

    implicitWidth: Config.bar.system.cpu || Config.bar.system.memory ? inner.width + padding * 2 : 0

    active: Ui.isOpen("system", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.MiddleButton && Config.bar.systemMonitor)
            Hypr.exec(Config.bar.systemMonitor);
        else
            // only one shown: the whole pill is that one
            open(!Config.bar.system.memory || (Config.bar.system.cpu && mouse.x < cpuPart.x + cpuPart.width + inner.spacing / 2 + root.padding) ? "cpu" : "memory");
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.gapMd

        Row {
            id: cpuPart

            visible: Config.bar.system.cpu
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.chipGap

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                icon: "developer_board"
                size: root.bar.iconSize - 1
                color: SysStats.cpu > 0.85 ? Colors.error : Colors.surfaceVariantContent
            }
            MText {
                id: cpuText

                anchors.verticalCenter: parent.verticalCenter
                // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
                // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
                property real widest: 0
                width: Math.max(implicitWidth, widest)
                onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
                text: `${Math.round(SysStats.cpu * 100)}%`
                font.pixelSize: root.bar.textSmall
                font.features: ({
                        "tnum": 1
                    })
            }
        }

        Row {
            visible: Config.bar.system.memory
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.chipGap

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                icon: "memory"
                size: root.bar.iconSize - 1
                color: SysStats.memRatio > 0.9 ? Colors.error : Colors.surfaceVariantContent
            }
            MText {
                id: memText

                anchors.verticalCenter: parent.verticalCenter
                // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
                // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
                property real widest: 0
                width: Math.max(implicitWidth, widest)
                onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
                text: SysStats.gib(SysStats.memUsed)
                font.pixelSize: root.bar.textSmall
                font.features: ({
                        "tnum": 1
                    })
            }
        }
    }
}
