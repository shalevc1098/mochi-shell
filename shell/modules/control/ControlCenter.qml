pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.UPower
import qs.config
import qs.services
import qs.theme
import qs.components

// Quick settings: volume, toggles (with expandable detail pages) and media. Notifications have
// their own panel (the bell).
Popout {
    id: root

    readonly property real pad: Style.gapMd
    property string uptime: ""

    fallbackAlign: "right"
    name: "control"
    contentWidth: Config.panels.controlWidth
    contentHeight: column.implicitHeight + pad * 2

    onOpened: uptimeFile.reload()
    // back to the main page once it's gone (unless it's open on another monitor meanwhile)
    onHidden: if (Ui.panel !== "control")
        Ui.controlPage = ""

    Behavior on contentHeight {
        Anim {
            kind: "fast"
        }
    }

    FileView {
        id: uptimeFile

        path: "/proc/uptime"
        onLoaded: {
            const s = parseFloat(text().split(" ")[0]);
            const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
            root.uptime = `up ${d ? d + "d " : ""}${h ? h + "h " : ""}${m}m`;
        }
    }

    Flickable {
        id: flick

        // to the bottom edge, the room below the content scrolling with it (see Keybinds)
        anchors.fill: parent
        anchors.leftMargin: root.pad
        anchors.rightMargin: root.pad
        anchors.topMargin: root.pad
        contentHeight: column.implicitHeight + root.pad
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        Column {
            id: column

            width: flick.width
            spacing: Style.gapMd

            // header
            Item {
                width: parent.width
                height: 48

                Avatar {
                    id: avatar

                    size: 44
                    anchors.verticalCenter: parent.verticalCenter
                }

                Column {
                    anchors.left: avatar.right
                    anchors.leftMargin: Style.gapMd
                    anchors.right: headerActions.left
                    anchors.verticalCenter: parent.verticalCenter

                    MText {
                        width: parent.width
                        text: `Hi, ${Quickshell.env("USER")}`
                        font.pixelSize: Style.textLg
                        font.weight: Font.DemiBold
                    }

                    MText {
                        width: parent.width
                        text: root.uptime
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm
                    }
                }

                Row {
                    id: headerActions

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.gapXs

                    IconButton {
                        icon: "settings"
                        variant: "tonal"
                        onClicked: Ui.open("settings", Ui.screen, undefined)
                    }
                    IconButton {
                        icon: "lock"
                        variant: "tonal"
                        onClicked: Session.lock()
                    }
                    IconButton {
                        icon: "power_settings_new"
                        variant: "tonal"
                        onClicked: Ui.open("session", Ui.screen, undefined)
                    }
                }
            }

            // quick actions
            Grid {
                id: quick

                readonly property var items: [
                    {
                        icon: "screenshot_region",
                        label: "Area",
                        run: () => Tools.screenshotArea()
                    },
                    {
                        icon: "screenshot_monitor",
                        label: "Screen",
                        run: () => Tools.screenshotScreen()
                    },
                    {
                        icon: "draw",
                        label: "Annotate",
                        run: () => Tools.screenshotEdit()
                    },
                    {
                        icon: "colorize",
                        label: "Pick color",
                        run: () => Tools.pickColor()
                    },
                    {
                        icon: "document_scanner",
                        label: "Text",
                        run: () => Snip.start("text")
                    },
                    {
                        icon: Tools.recording ? "stop_circle" : "screen_record",
                        label: Tools.recording ? "Stop" : "Record",
                        run: () => Tools.toggleRecording(""),
                        alt: () => Tools.toggleRecording(Config.tools.recordMode === "area" ? "screen" : "area"),
                        enabled: Tools.canRecord,
                        on: Tools.recording
                    },
                    {
                        icon: "wallpaper",
                        label: "Wallpaper",
                        run: () => Ui.open("wallpaper", Ui.screen, undefined)
                    }
                ]

                width: parent.width
                columns: quick.items.length
                columnSpacing: Style.gapXs

                Repeater {
                    model: quick.items

                    Column {
                        id: qa

                        required property var modelData

                        width: (quick.width - quick.columnSpacing * (quick.columns - 1)) / quick.columns
                        spacing: 4
                        opacity: modelData.enabled === false ? 0.4 : 1

                        IconButton {
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width
                            height: 44
                            icon: qa.modelData.icon
                            iconSize: 22
                            variant: "tonal"
                            toggled: qa.modelData.on === true
                            enabled: qa.modelData.enabled !== false
                            opacity: 1 // the whole column (label too) dims instead
                            radius: toggled ? Style.radiusSm : height / 2
                            onClicked: qa.modelData.run()
                            onRightClicked: (qa.modelData.alt ?? qa.modelData.run)()
                        }

                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: qa.modelData.label
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }
                }
            }

            // volume / microphone
            Column {
                width: parent.width
                spacing: Style.gapSm

                Row {
                    width: parent.width
                    spacing: Style.gapSm

                    MSlider {
                        width: parent.width - 40 - Style.gapSm
                        icon: Audio.icon
                        value: Audio.muted ? 0 : Audio.volume
                        to: Config.audio.maxVolume
                        onMoved: v => Audio.setVolume(v)
                        onIconClicked: Audio.toggleMute()
                    }

                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        icon: "speaker_group"
                        toggled: Ui.controlPage === "output"
                        onClicked: Ui.controlPage = Ui.controlPage === "output" ? "" : "output"
                    }
                }

                Row {
                    width: parent.width
                    spacing: Style.gapSm

                    MSlider {
                        width: parent.width - 40 - Style.gapSm
                        icon: Audio.micIcon
                        value: Audio.micMuted ? 0 : Audio.micVolume
                        onMoved: v => Audio.setMicVolume(v)
                        onIconClicked: Audio.toggleMicMute()
                    }

                    IconButton {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 40
                        icon: "settings_voice"
                        toggled: Ui.controlPage === "input"
                        onClicked: Ui.controlPage = Ui.controlPage === "input" ? "" : "input"
                    }
                }

                // monitor brightness (DDC)
                // rows keyed by monitor name: every move replaces Brightness.monitors, and a plain
                // array model rebuilt the slider under the pointer (a drag stopped after one step)
                Repeater {
                    model: ScriptModel {
                        values: Config.brightness.enabled ? (Config.brightness.linked ? Brightness.monitors.slice(0, 1) : Brightness.monitors).map(m => m.name) : []
                    }

                    Row {
                        id: bright

                        required property string modelData
                        readonly property var mon: Brightness.monitors.find(m => m.name === modelData) ?? null

                        width: parent.width
                        spacing: Style.gapSm

                        MSlider {
                            width: parent.width - 40 - Style.gapSm
                            icon: "brightness_6"
                            value: bright.mon?.value ?? 0
                            onMoved: v => Brightness.set(bright.modelData, v)
                        }

                        MText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 40
                            horizontalAlignment: Text.AlignHCenter
                            text: Config.brightness.linked ? "All" : bright.modelData
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }
                }
            }

            // toggles
            Grid {
                id: tiles

                readonly property real cell: (width - columnSpacing) / 2

                width: parent.width
                columns: 2
                columnSpacing: Style.gapSm
                rowSpacing: Style.gapSm

                Tile {
                    visible: Net.wifi !== null
                    width: tiles.cell
                    icon: Net.activeWifi ? Net.wifiIcon(Net.activeWifi.signalStrength) : Net.wifiEnabled ? "wifi" : "wifi_off"
                    label: "Wi-Fi"
                    sublabel: Net.activeWifi?.name ?? (!Net.wifiEnabled ? "Off" : Net.wired ? "Using Ethernet" : "Not connected")
                    active: Net.wifiEnabled
                    hasMenu: true
                    onClicked: Net.toggleWifi()
                    onMenuClicked: Ui.controlPage = Ui.controlPage === "wifi" ? "" : "wifi"
                }

                Tile {
                    visible: Net.wifi === null
                    width: tiles.cell
                    icon: Net.icon
                    label: "Network"
                    sublabel: Net.label
                    active: Net.online
                }

                Tile {
                    visible: Vpn.available
                    width: tiles.cell
                    icon: Vpn.connected ? "vpn_lock" : "vpn_key"
                    label: "VPN"
                    sublabel: Vpn.label
                    active: Vpn.connected
                    hasMenu: true
                    onClicked: Vpn.toggle()
                    onMenuClicked: Ui.controlPage = Ui.controlPage === "vpn" ? "" : "vpn"
                }

                Tile {
                    visible: Bt.available
                    width: tiles.cell
                    icon: Bt.icon
                    label: "Bluetooth"
                    sublabel: Bt.label
                    active: Bt.enabled
                    hasMenu: true
                    onClicked: Bt.toggle()
                    onMenuClicked: Ui.controlPage = Ui.controlPage === "bluetooth" ? "" : "bluetooth"
                }

                Tile {
                    width: tiles.cell
                    icon: Notifs.dnd ? "do_not_disturb_on" : "notifications"
                    label: "Do not disturb"
                    sublabel: Config.notifications.dnd ? "On" : Rules.dnd ? "On by a rule" : "Off"
                    active: Notifs.dnd
                    onClicked: Notifs.toggleDnd()
                }

                Tile {
                    width: tiles.cell
                    icon: "coffee"
                    label: "Keep awake"
                    sublabel: Ui.keepAwake ? "Screen stays on" : "Off"
                    active: Ui.keepAwake
                    onClicked: Ui.keepAwake = !Ui.keepAwake
                }

                Tile {
                    visible: Tools.canNightLight
                    width: tiles.cell
                    icon: "nightlight"
                    label: "Night light"
                    sublabel: Tools.nightLight ? `${Config.nightLight.temperature}K` : "Off"
                    active: Tools.nightLight
                    onClicked: Tools.toggleNightLight()
                }

                Tile {
                    width: tiles.cell
                    icon: Colors.dark ? "dark_mode" : "light_mode"
                    label: "Dark theme"
                    sublabel: Colors.dark ? "On" : "Off"
                    active: Colors.dark
                    onClicked: Config.theme.mode = Colors.dark ? "light" : "dark"
                }

                Tile {
                    readonly property int profile: PowerProfiles.profile

                    width: tiles.cell
                    icon: profile === PowerProfile.PowerSaver ? "eco" : profile === PowerProfile.Performance ? "bolt" : "balance"
                    label: "Power mode"
                    sublabel: profile === PowerProfile.PowerSaver ? "Power saver" : profile === PowerProfile.Performance ? "Performance" : "Balanced"
                    active: profile !== PowerProfile.Balanced
                    onClicked: {
                        const order = [PowerProfile.PowerSaver, PowerProfile.Balanced];
                        if (PowerProfiles.hasPerformanceProfile)
                            order.push(PowerProfile.Performance);
                        PowerProfiles.profile = order[(order.indexOf(profile) + 1) % order.length];
                    }
                }
            }

            // expandable detail page
            Item {
                width: parent.width
                height: page.item && Ui.controlPage !== "" ? page.item.implicitHeight : 0
                clip: true
                visible: height > 0.5

                Behavior on height {
                    Anim {
                        kind: "fast"
                    }
                }

                Loader {
                    id: page

                    width: parent.width
                    active: Ui.controlPage !== ""
                    sourceComponent: {
                        switch (Ui.controlPage) {
                        case "wifi":
                            return wifiPage;
                        case "bluetooth":
                            return btPage;
                        case "vpn":
                            return vpnPage;
                        case "output":
                        case "input":
                            return audioPage;
                        default:
                            return null;
                        }
                    }
                }
            }

            MediaCard {
                width: parent.width
                visible: Players.active !== null
                artSize: 96
            }
        }
    }

    Component {
        id: wifiPage

        WifiPage {}
    }
    Component {
        id: btPage

        BluetoothPage {}
    }
    Component {
        id: vpnPage

        VpnPage {}
    }
    Component {
        id: audioPage

        AudioPage {
            inputs: Ui.controlPage === "input"
        }
    }
}
