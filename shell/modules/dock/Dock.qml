pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// Dock: pinned + running apps. Icons magnify in a wave under the pointer, bounce while an app
// starts, and show dots for open windows. Auto-hides while windows are open.
Variants {
    // on the monitors that have a bar
    model: Config.dock.enabled ? Quickshell.screens.filter(s => Config.barFor(s.name).enabled) : []

    PanelWindow {
        id: win

        required property ShellScreen modelData
        readonly property var monitor: Hyprland.monitorFor(modelData)
        readonly property real icon: Config.dock.iconSize
        readonly property real pad: Style.space(Config.dock.padding)
        readonly property real body: icon + pad * 2 + 8
        readonly property real headroom: Config.dock.magnify ? icon * 0.6 : 0
        readonly property bool emptyWorkspace: (monitor?.activeWorkspace?.toplevels?.values?.length ?? 0) === 0
        readonly property bool shown: !Config.dock.autoHide || hover.hovered || edgeHover.hovered || emptyWorkspace || holdOpen.running || menu.visible
        readonly property real slotGap: Style.space(Config.dock.gap)
        // where the first icon would sit with nothing magnified (stable reference for the wave)
        readonly property real baseLeft: (width - (apps.length * icon + (apps.length - 1) * slotGap)) / 2
        property real pointerX: -10000

        // pinned first, then running apps that aren't pinned
        readonly property var apps: {
            const byEntry = {};
            const order = [];
            const add = (id, entry) => {
                if (!byEntry[id]) {
                    byEntry[id] = {
                        id,
                        entry,
                        windows: [],
                        pinned: false
                    };
                    order.push(id);
                }
                return byEntry[id];
            };
            for (const id of Config.dock.pinned) {
                const e = DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
                add(e?.id ?? id, e).pinned = true;
            }
            for (const t of Hyprland.toplevels.values) {
                const appId = Apps.appIdOf(t);
                if (!appId)
                    continue;
                const e = Apps.entryFor(appId);
                const id = e?.id ?? appId;
                if (!byEntry[id] && !Config.dock.showRunning)
                    continue;
                add(id, e).windows.push(t);
            }
            return order.map(id => byEntry[id]);
        }

        screen: modelData
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        implicitHeight: body + Style.space(Config.dock.margin) * 2 + headroom
        exclusiveZone: Config.dock.autoHide ? 0 : body + Style.space(Config.dock.margin) * 2
        exclusionMode: Config.dock.autoHide ? ExclusionMode.Ignore : ExclusionMode.Normal
        color: "transparent"
        visible: apps.length > 0
        // the edge strip always takes the pointer, so the dock doesn't drop away while you're
        // between it and the screen edge
        mask: Region {
            item: win.shown ? dock : edge

            Region {
                item: edge
            }
        }
        WlrLayershell.namespace: "mochi-dock"
        WlrLayershell.layer: WlrLayer.Top

        DockMenu {
            id: menu
        }

        Timer {
            id: holdOpen

            interval: 600
        }

        // invisible strip at the screen edge that reveals the dock (it had no hover handler, so
        // touching the edge did nothing); while shown it also covers the gap under the dock
        Item {
            id: edge

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: dock.width
            height: win.shown ? Style.space(Config.dock.margin) + 3 : 3

            HoverHandler {
                id: edgeHover

                onHoveredChanged: if (!hovered)
                    holdOpen.restart()
            }
        }

        Shadow {
            target: dock
            radius: dock.radius
            blur: 24
            offsetY: 4
            strength: 0.35
            transform: dockShift
            visible: Config.appearance.shadows && dock.opacity > 0.01
        }

        Rectangle {
            id: dock

            property real mouseX: -1000

            anchors.bottom: parent.bottom
            anchors.bottomMargin: Style.space(Config.dock.margin)
            anchors.horizontalCenter: parent.horizontalCenter
            width: row.width + win.pad * 2
            height: win.body
            radius: Math.min(height / 2, Style.radiusXl)
            color: Colors.alpha(Colors.panel, Config.appearance.panelOpacity)
            opacity: win.shown ? 1 : 0
            transform: Translate {
                id: dockShift

                y: win.shown ? 0 : win.body + Style.space(Config.dock.margin) * 2

                Spring on y {
                    kind: win.shown ? "spatial" : "exit"
                }
            }

            Behavior on opacity {
                Anim {
                    kind: "effect"
                }
            }
            // (no spring of its own on the width: the icons already spring as they magnify, and the
            // dock lagging behind them let the icons spill out past its right edge, so it seemed
            // to grow only to the right)

            HoverHandler {
                id: hover

                onPointChanged: win.pointerX = dock.mapToItem(null, point.position.x, 0).x
                onHoveredChanged: {
                    if (!hovered) {
                        win.pointerX = -10000;
                        holdOpen.restart();
                    }
                }
            }

            Row {
                id: row

                x: win.pad
                anchors.bottom: parent.bottom
                anchors.bottomMargin: win.pad
                spacing: win.slotGap

                Repeater {
                    // by app, or every window that opened or closed made all the icons again
                    model: ScriptModel {
                        values: win.apps
                        objectProp: "id"
                    }

                    Item {
                        id: app

                        required property var modelData
                        required property int index
                        readonly property bool running: modelData.windows.length > 0
                        readonly property bool focused: modelData.windows.some(w => w === Hyprland.activeToplevel)
                        readonly property real baseCenter: win.baseLeft + index * (win.icon + win.slotGap) + win.icon / 2
                        readonly property real mag: Config.dock.magnify ? Math.max(0, 1 - Math.abs(win.pointerX - baseCenter) / (win.icon * 2.2)) : 0
                        property bool launching: false

                        width: win.icon * (1 + 0.45 * mag)
                        height: win.icon

                        Spring on width {
                            kind: "fast"
                        }

                        onRunningChanged: if (running)
                            launching = false

                        // decoded once at the largest size and scaled, so magnifying never reloads it
                        AppIcon {
                            id: glyph

                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 6
                            implicitSize: (win.icon - 8) * 1.45
                            name: app.modelData.entry?.icon || Apps.iconFor(app.modelData.id)
                            transformOrigin: Item.Bottom
                            scale: (1 + 0.45 * app.mag) / 1.45 * (area.pressed ? 0.85 : 1)
                            transform: Translate {
                                id: hop
                            }

                            Behavior on scale {
                                Anim {
                                    kind: "press"
                                }
                            }
                        }

                        // launch bounce
                        SequentialAnimation {
                            running: app.launching
                            loops: 4
                            onStopped: {
                                hop.y = 0;
                                app.launching = false; // (nothing opened: the next try bounces too)
                            }

                            Anim {
                                target: hop
                                property: "y"
                                to: -win.icon * 0.35 * Motion.sway
                                duration: Motion.d(220)
                                kind: "emphasized"
                            }
                            Anim {
                                target: hop
                                property: "y"
                                to: 0
                                kind: "fast"
                            }
                        }

                        // window indicators
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            spacing: 3

                            Repeater {
                                model: Math.min(3, app.modelData.windows.length)

                                Rectangle {
                                    width: app.focused ? Config.dock.focusedDotWidth : Config.dock.dotWidth
                                    height: 4
                                    radius: 2
                                    color: app.focused ? Colors.primary : Colors.surfaceVariantContent

                                    Spring on width {
                                        kind: "fast"
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: area

                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                const a = app.modelData;
                                if (mouse.button === Qt.RightButton) {
                                    menu.openFor(app, a);
                                } else if (mouse.button === Qt.MiddleButton || !app.running) {
                                    if (a.entry) {
                                        Apps.launch(a.entry);
                                        app.launching = !app.running;
                                    }
                                } else {
                                    // focus it, or cycle through its windows if it's already focused
                                    const ws = a.windows;
                                    const at = ws.indexOf(Hyprland.activeToplevel);
                                    ws[(at + 1) % ws.length].wayland?.activate();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
