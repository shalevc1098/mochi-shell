pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components

// CPU / memory / GPU / disk at a glance with live graphs, and a live process list.
// Click the CPU or Memory card to sort by it. Hover a process to end it (or force it).
Popout {
    id: root

    readonly property real pad: Style.gapMd
    property string filter: ""
    readonly property var shownProcs: Procs.list.filter(p => !filter || p.name.toLowerCase().includes(filter.toLowerCase()) || String(p.pid).startsWith(filter))

    name: "system"
    fallbackAlign: "right"
    contentWidth: Config.panels.systemWidth
    contentHeight: Config.panels.systemHeight

    onOpened: {
        Procs.sortBy = Ui.systemSort;
        Procs.active = true;
        SysStats.watchers++;
        search.text = "";
    }
    onClosed: {
        Procs.hold = false;
        Procs.active = false;
        SysStats.watchers = Math.max(0, SysStats.watchers - 1);
    }
    // its monitor went away while it was open: stop polling too
    Component.onDestruction: if (open) {
        Procs.active = false;
        SysStats.watchers = Math.max(0, SysStats.watchers - 1);
    }

    component StatCard: ClippingRectangle {
        id: card

        property string title
        property string icon
        property string value
        property string detail
        property real ratio: 0
        property var history: []
        property bool selectable: false
        property bool chosen: false

        signal picked

        height: 112
        radius: Style.radiusLg
        color: chosen ? Colors.alpha(Colors.primary, 0.14) : Colors.card
        border.width: chosen ? 2 : Colors.lineWidth
        border.color: chosen ? Colors.primary : Colors.line
        contentUnderBorder: true

        // under the text, not behind it: the line ran right through the detail ("of 61.9 GiB")
        Sparkline {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: info.bottom
            anchors.topMargin: 2
            anchors.bottom: parent.bottom
            values: card.history
            color: card.chosen ? Colors.primary : Colors.tertiary
            opacity: 0.9
        }

        Column {
            id: info

            x: Style.gapMd
            y: Style.gapSm + 2
            width: parent.width - Style.gapMd * 2
            spacing: 0

            Row {
                spacing: Style.gapXs

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: card.icon
                    size: 16
                    fill: 1
                    color: card.chosen ? Colors.primary : Colors.surfaceVariantContent
                }
                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.title
                    color: card.chosen ? Colors.primary : Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                    font.weight: Font.DemiBold
                }
            }
            // the detail next to the number, on its baseline: "9.7 GiB  of 61.9 GiB"
            Row {
                width: parent.width
                spacing: Style.gapSm

                MText {
                    id: valueText

                    text: card.value
                    font.pixelSize: Style.text2xl
                    font.weight: Font.DemiBold
                    font.features: ({
                            "tnum": 1
                        })
                }
                MText {
                    anchors.baseline: valueText.baseline
                    width: Math.max(0, parent.width - valueText.width - parent.spacing)
                    text: card.detail
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                    elide: Text.ElideRight
                }
            }
        }

        // usage bar for cards without history
        Rectangle {
            visible: card.history.length === 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Style.gapMd
            height: 6
            radius: 3
            color: Colors.track

            Rectangle {
                width: parent.width * Math.min(1, card.ratio)
                height: parent.height
                radius: 3
                color: card.ratio > 0.9 ? Colors.error : Colors.primary

                Spring on width {
                    kind: "fast"
                }
            }
        }

        MouseArea {
            id: hit

            anchors.fill: parent
            enabled: card.selectable
            cursorShape: card.selectable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: card.picked()
        }
    }

    Item {
        id: header

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        height: 36

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: "System"
            font.pixelSize: Style.textXl
            font.weight: Font.DemiBold
        }

        MButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Config.bar.systemMonitor !== ""
            text: "Open monitor"
            icon: "open_in_new"
            variant: "text"
            buttonHeight: 32
            onClicked: {
                Hypr.exec(Config.bar.systemMonitor);
                Ui.close();
            }
        }
    }

    Grid {
        id: cards

        anchors.top: header.bottom
        anchors.topMargin: Style.gapSm
        x: root.pad
        width: parent.width - root.pad * 2
        columns: 2
        columnSpacing: Style.gapSm
        rowSpacing: Style.gapSm

        readonly property real cell: (width - columnSpacing) / 2

        StatCard {
            width: cards.cell
            title: "CPU"
            icon: "developer_board"
            value: `${Math.round(SysStats.cpu * 100)}%`
            detail: isNaN(SysStats.cpuTemp) ? "click to sort by CPU" : `${Math.round(SysStats.cpuTemp)}°C`
            history: SysStats.cpuHistory
            selectable: true
            chosen: Procs.sortBy === "cpu"
            onPicked: Procs.sortBy = "cpu"
        }

        StatCard {
            width: cards.cell
            title: "Memory"
            icon: "memory"
            value: SysStats.gib(SysStats.memUsed)
            detail: `of ${SysStats.gib(SysStats.memTotal)}${SysStats.swapTotal > 0 ? ` - swap ${SysStats.gib(SysStats.swapUsed)}` : ""}`
            history: SysStats.memHistory
            selectable: true
            chosen: Procs.sortBy === "memory"
            onPicked: Procs.sortBy = "memory"
        }

        StatCard {
            visible: SysStats.hasGpu
            width: cards.cell
            title: SysStats.gpuName || "GPU"
            icon: "videogame_asset"
            value: `${Math.round(SysStats.gpuLoad * 100)}%`
            detail: `${isNaN(SysStats.gpuTemp) ? "" : Math.round(SysStats.gpuTemp) + "°C - "}${(SysStats.gpuMemUsed / 1024).toFixed(1)} / ${(SysStats.gpuMemTotal / 1024).toFixed(0)} GiB`
            ratio: SysStats.gpuLoad
        }

        StatCard {
            width: cards.cell
            title: "Disk"
            icon: "hard_drive"
            value: `${Math.round(SysStats.diskUsed / SysStats.diskTotal * 100)}%`
            detail: `${SysStats.bytes(SysStats.diskUsed)} of ${SysStats.bytes(SysStats.diskTotal)} on /`
            ratio: SysStats.diskUsed / SysStats.diskTotal
        }
    }

    // process list
    Rectangle {
        anchors.top: cards.bottom
        anchors.topMargin: Style.gapSm
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pad
        x: root.pad
        width: parent.width - root.pad * 2
        radius: Style.radiusLg
        color: Colors.card
        border.width: Colors.lineWidth
        border.color: Colors.line

        Item {
            id: listHeader

            x: Style.gapMd
            y: Style.gapSm
            width: parent.width - Style.gapMd * 2
            height: 40

            MText {
                anchors.verticalCenter: parent.verticalCenter
                text: `Processes - by ${Procs.sortBy === "memory" ? "memory" : "CPU"}`
                font.weight: Font.DemiBold
            }

            Rectangle {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 200
                height: 34
                radius: 17
                color: Colors.field
                border.width: search.activeFocus ? 2 : Colors.lineWidth
                border.color: search.activeFocus ? Colors.primary : Colors.line

                Icon {
                    id: glass

                    x: Style.gapSm + 2
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "search"
                    size: 18
                    color: Colors.surfaceVariantContent
                }

                TextInput {
                    id: search

                    anchors.left: glass.right
                    anchors.leftMargin: Style.gapXs
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapMd
                    anchors.verticalCenter: parent.verticalCenter
                    color: Colors.surfaceContent
                    font.family: Style.font
                    font.pixelSize: Style.textSm
                    clip: true
                    onTextChanged: root.filter = text
                    Keys.onEscapePressed: Ui.close()

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: search.text === ""
                        text: "Filter"
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                }
            }
        }

        // column titles
        Item {
            id: columns

            anchors.top: listHeader.bottom
            x: Style.gapMd
            width: parent.width - Style.gapMd * 2
            height: 22

            MText {
                x: 36
                text: "Name"
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
            }
            MText {
                anchors.right: parent.right
                anchors.rightMargin: 170
                text: "PID"
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
            }
            MText {
                anchors.right: parent.right
                anchors.rightMargin: 100
                text: "CPU"
                color: Procs.sortBy === "cpu" ? Colors.primary : Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
                font.weight: Procs.sortBy === "cpu" ? Font.Bold : Font.Normal
            }
            MText {
                anchors.right: parent.right
                anchors.rightMargin: 12
                text: "Memory"
                color: Procs.sortBy === "memory" ? Colors.primary : Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
                font.weight: Procs.sortBy === "memory" ? Font.Bold : Font.Normal
            }
        }

        ListView {
            id: procList

            anchors.top: columns.bottom
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Style.gapSm
            x: Style.gapXs
            width: parent.width - Style.gapXs * 2
            clip: true
            boundsBehavior: Flickable.DragOverBounds
            model: ScriptModel {
                values: root.shownProcs
                objectProp: "pid"
            }

            // rows stay put under the pointer (see Procs.hold)
            WheelScroll {
                flickable: procList
            }

            HoverHandler {
                onHoveredChanged: Procs.hold = hovered
            }

            MText {
                anchors.centerIn: parent
                visible: Procs.list.length === 0
                text: "Reading processes..."
                color: Colors.surfaceVariantContent
            }

            delegate: Rectangle {
                id: proc

                required property var modelData
                readonly property var entry: DesktopEntries.heuristicLookup(modelData.name)

                width: procList.width
                height: 40
                radius: Style.radiusSm
                color: rowHover.hovered ? Colors.alpha(Colors.surfaceContent, 0.07) : "transparent"

                HoverHandler {
                    id: rowHover
                }

                // app icon for desktop apps; a symbol for everything else (theme fallback icons
                // can come out blank on some setups)
                AppIcon {
                    visible: !!proc.entry?.icon
                    x: Style.gapSm
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 22
                    name: proc.entry?.icon ?? ""
                }

                Rectangle {
                    visible: !proc.entry?.icon
                    x: Style.gapSm
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 7
                    color: Colors.soft

                    Icon {
                        anchors.centerIn: parent
                        icon: "terminal"
                        size: 15
                        color: Colors.softContent
                    }
                }

                MText {
                    x: 40
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 40 - 230
                    text: proc.entry?.name && proc.entry.name.toLowerCase() !== proc.modelData.name.toLowerCase() ? `${proc.modelData.name} - ${proc.entry.name}` : proc.modelData.name
                    font.pixelSize: Style.textSm
                }

                // values, swapped for actions while hovered
                Row {
                    visible: !rowHover.hovered
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    MText {
                        width: 66
                        text: proc.modelData.pid
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textXs
                        font.features: ({
                                "tnum": 1
                            })
                    }
                    MText {
                        width: 70
                        horizontalAlignment: Text.AlignRight
                        text: `${proc.modelData.cpu.toFixed(1)}%`
                        color: proc.modelData.cpu > 50 ? Colors.error : Colors.surfaceContent
                        font.pixelSize: Style.textSm
                        font.features: ({
                                "tnum": 1
                            })
                    }
                    MText {
                        width: 88
                        horizontalAlignment: Text.AlignRight
                        text: SysStats.bytes(proc.modelData.mem * 1024)
                        font.pixelSize: Style.textSm
                        font.features: ({
                                "tnum": 1
                            })
                    }
                }

                Row {
                    visible: rowHover.hovered
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapXs
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.gapXs

                    MButton {
                        text: "End"
                        icon: "close"
                        variant: "tonal"
                        buttonHeight: 30
                        onClicked: Procs.kill(proc.modelData.pid, false)
                    }
                    MButton {
                        text: "Force"
                        icon: "dangerous"
                        variant: "outlined"
                        buttonHeight: 30
                        onClicked: Procs.kill(proc.modelData.pid, true)
                    }
                }
            }
        }
    }
}
