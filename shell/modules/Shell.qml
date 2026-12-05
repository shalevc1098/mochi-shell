pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.modules.bar
import qs.modules.launcher
import qs.modules.control
import qs.modules.calendar
import qs.modules.media
import qs.modules.tray
import qs.modules.session
import qs.modules.settings
import qs.modules.welcome
import qs.modules.wallpaper
import qs.modules.keybinds
import qs.modules.overview
import qs.modules.system
import qs.modules.keyboard
import qs.modules.notifications
import qs.modules.polkit
import qs.modules.clock
import qs.modules.notes
import qs.modules.ai
import qs.modules.snip
import qs.modules.switcher
import qs.modules.screentime


// Per monitor: a small bar window that reserves its space, and an overlay covering the rest of
// the screen that only exists while one of its panels is open (so an idle desktop never
// redraws a 4K surface).
// Every monitor gets the overlay: panels opened on one without a bar (bar.screens) still show.
Variants {
    model: Quickshell.screens

    Scope {
        id: scope

        required property ShellScreen modelData
        // this monitor's bar (bar.monitors over the shared settings)
        readonly property var barCfg: Config.barFor(modelData?.name ?? "")
        readonly property bool hasBar: barCfg.enabled && !Rules.hideBar
        // the screen edge the bar runs along: top | bottom | left | right
        readonly property string barSide: ["bottom", "left", "right"].includes(barCfg.position) ? barCfg.position : "top"
        readonly property bool barTop: barSide === "top"
        readonly property bool barVertical: barSide === "left" || barSide === "right"
        readonly property real zone: hasBar ? barCfg.height + (barCfg.style === "solid" ? 0 : barCfg.margin) : 0

        // The window is taller than the space it reserves, leaving room for the bar's shadow.
        // Only the bar itself takes input; the shadow area is click-through.
        LazyLoader {
            active: scope.hasBar

            PanelWindow {
                id: barWindow

                readonly property real shadowRoom: Config.bar.shadow.enabled ? Math.ceil(Config.bar.shadow.blur + Math.max(0, Config.bar.shadow.offsetY) + Config.bar.shadow.spread) : 0

                screen: scope.modelData
                anchors.top: scope.barSide !== "bottom"
                anchors.bottom: scope.barSide !== "top"
                anchors.left: scope.barSide !== "right"
                anchors.right: scope.barSide !== "left"
                implicitHeight: scope.barVertical ? 1 : scope.zone + shadowRoom
                implicitWidth: scope.barVertical ? scope.zone + shadowRoom : 1
                exclusiveZone: scope.zone
                color: "transparent"
                visible: Hypr.rulesReady
                mask: Region {
                    item: bar
                }
                WlrLayershell.namespace: "mochi-bar"
                WlrLayershell.layer: WlrLayer.Top

                Bar {
                    id: bar

                    screen: scope.modelData
                }

                IdleInhibitor {
                    enabled: Ui.keepAwake || Rules.keepAwake
                    window: barWindow
                }
            }
        }

        PanelWindow {
            id: overlay

            readonly property bool here: Ui.panel !== "" && Ui.screen === scope.modelData?.name
            // every panel in here, so the window stays up while any of them animates closed (a
            // hand-kept list missed new panels, which then vanished instead of closing)
            readonly property bool anyActive: {
                for (let i = 0; i < root.children.length; i++)
                    if (root.children[i].active === true)
                        return true;
                return false;
            }

            // how much a panel that dims the screen has dimmed it (the most, if two overlap
            // while one closes), and whether one is up
            readonly property real dim: {
                let v = 0;
                for (let i = 0; i < root.children.length; i++) {
                    const c = root.children[i];
                    if (c.scrim === true && c.active === true)
                        v = Math.max(v, c.settled);
                }
                return v;
            }
            readonly property bool modal: {
                for (let i = 0; i < root.children.length; i++)
                    if (root.children[i].scrim === true && root.children[i].open === true)
                        return true;
                return false;
            }
            // the space bars and docks keep for themselves ([left, top, right, bottom]); panels
            // stay out of it, but the dim covers the whole screen, bars included
            readonly property var reserved: Hyprland.monitorFor(scope.modelData)?.lastIpcObject?.reserved ?? ({
                        top: [0, scope.zone, 0, 0],
                        bottom: [0, 0, 0, scope.zone],
                        left: [scope.zone, 0, 0, 0],
                        right: [0, 0, scope.zone, 0]
                    })[scope.barSide]
            readonly property real dpr: scope.modelData?.devicePixelRatio || 1
            // whole physical pixels, or every panel would sit on a half pixel and look soft
            function snap(v: real): real {
                return Math.round(v * dpr) / dpr;
            }

            // Hyprland doesn't announce reserved-space changes (a bar resized): re-read on open
            onHereChanged: if (here)
                Hyprland.refreshMonitors()

            screen: scope.modelData
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            visible: here || anyActive
            // a dimming panel takes the whole screen; the others leave the bars usable (click
            // another chip to switch panels)
            // the on-screen keyboard's strip stays out of it, so typing into a panel works and
            // tapping a key doesn't count as a click outside the panel
            readonly property real oskSpace: Osk.open && Osk.screen === (scope.modelData?.name ?? "") ? Osk.space : 0
            mask: Region {
                item: overlay.modal ? everything : root

                Region {
                    y: overlay.height - overlay.oskSpace
                    width: overlay.width
                    height: overlay.oskSpace
                    intersection: Intersection.Subtract
                }
            }
            WlrLayershell.namespace: "mochi-panels"
            WlrLayershell.layer: WlrLayer.Overlay
            // OnDemand, not Exclusive: Hyprland still focuses it when it opens, but a workspace
            // switched while it was open (keybind, bar) stays switched. With Exclusive, closing
            // the panel refocused the old window and pulled you back to its workspace.
            WlrLayershell.keyboardFocus: here ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            Rectangle {
                anchors.fill: parent
                anchors.bottomMargin: overlay.oskSpace
                visible: overlay.dim > 0.001
                color: Colors.scrim
                opacity: 0.38 * overlay.dim
            }

            // click anywhere outside a panel to close it
            MouseArea {
                id: everything

                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: Ui.close()
            }

            FocusScope {
                id: root

                // where the bar is, for the panels in here (Popout reads it)
                readonly property string barSide: scope.barSide

                // sized from the monitor, not the window: a hidden window reports 0x0, and panels
                // laid out from that re-laid out (and re-animated) everything on every open
                x: overlay.snap(overlay.reserved[0])
                y: overlay.snap(overlay.reserved[1])
                width: (scope.modelData?.width ?? 0) - x - overlay.snap(overlay.reserved[2])
                height: (scope.modelData?.height ?? 0) - y - overlay.snap(overlay.reserved[3])
                // panels grow out of their chip, starting inside the bar: they come out from
                // under it rather than being drawn over its icons
                clip: true
                focus: true
                Keys.onEscapePressed: Ui.close()

                // A panel opening or closing takes the keyboard back from whatever had it: a text
                // field left focused in a closed panel kept getting the keys typed in the next
                // panel and saved them (the Settings avatar path grew "xyz"). Ui.changing comes
                // right before the switch, so the new panel focuses its own field after this.
                // (a neutral item, not the scope itself: a FocusScope hands focus straight back to
                // the child it remembers, which was that same text field)
                Item {
                    id: keyHome
                }

                Connections {
                    target: Ui

                    function onChanging(): void {
                        keyHome.forceActiveFocus();
                    }
                }

                ScreenTimePanel {
                    id: screenTimePanel

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Switcher {
                    id: switcher

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Launcher {
                    id: launcher

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                ControlCenter {
                    id: control

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Calendar {
                    id: calendar

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                MediaPanel {
                    id: media

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                TrayMenu {
                    id: tray

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                SessionMenu {
                    id: session

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Settings {
                    id: settings

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                WallpaperPicker {
                    id: wallpaper

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Keybinds {
                    id: keybinds

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Welcome {
                    id: welcome

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                Overview {
                    id: overview

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                SystemMonitor {
                    id: system

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                LayoutPicker {
                    id: layouts

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                NotificationCenter {
                    id: notifications

                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                NotesPanel {
                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                AiPanel {
                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                ClockPanel {
                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                PolkitDialog {
                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }
                SnipPanel {
                    screenName: scope.modelData?.name ?? ""
                    barSpace: scope.zone
                    barTop: scope.barTop
                }

            }
        }
    }
}
