pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.services
import qs.theme
import qs.components

// Running apps. Click focuses an app (click again to cycle through its windows), middle click
// closes the window, right click opens a new window of the app. Dots under an icon count its
// windows; the focused one is a wider pill.
Item {
    id: root

    required property var bar
    property string widgetId: "" // set by the bar: its own settings (bar.widgets)

    readonly property var monitor: Hyprland.monitorFor(bar.screen)
    readonly property string scope: Config.bar.taskbar.scope
    readonly property string activeAddress: Hypr.addressOf(Hyprland.activeToplevel)
    readonly property var windows: Hyprland.toplevels.values.filter(t => {
        const ws = t.workspace;
        if (!ws || ws.id < 0) // special workspaces (scratchpads) stay hidden
            return false;
        if (scope === "all")
            return true;
        if (scope === "workspace")
            return ws === root.monitor?.activeWorkspace;
        return ws.monitor === root.monitor;
    })
    readonly property var groups: {
        const out = [];
        const byKey = {};
        for (const t of windows) {
            const appId = Apps.appIdOf(t) || "unknown";
            const key = Config.bar.taskbar.group ? appId : Hypr.addressOf(t);
            if (!byKey[key]) {
                byKey[key] = {
                    key,
                    appId,
                    windows: []
                };
                out.push(byKey[key]);
            }
            byKey[key].windows.push(t);
        }
        return out;
    }

    // a column down a side bar
    readonly property bool vertical: bar.vertical
    implicitWidth: groups.length === 0 ? 0 : vertical ? bar.chipHeight : row.implicitWidth
    implicitHeight: groups.length === 0 ? 0 : vertical ? row.implicitHeight : bar.chipHeight

    Grid {
        id: row

        // one column down a side bar, else one long row (only the column count changes:
        // switching rows and columns together passed through a 1 x 1 grid)
        columns: root.vertical ? 1 : 1000
        spacing: root.bar.gapFor(root.widgetId, Config.bar.taskbarGap, 0)

        Repeater {
            model: ScriptModel {
                values: root.groups
                objectProp: "key"
            }

            Chip {
                id: app

                required property var modelData
                readonly property var wins: modelData.windows
                readonly property int focusedIndex: wins.findIndex(t => Hypr.addressOf(t) === root.activeAddress)

                bar: root.bar
                padding: root.bar.padFor(root.widgetId, Config.bar.iconPadding, 0)
                active: focusedIndex >= 0
                onClicked: mouse => {
                    if (mouse.button === Qt.MiddleButton) {
                        Hypr.closeWindow(wins[Math.max(0, focusedIndex)], true);
                    } else if (mouse.button === Qt.RightButton) {
                        const entry = DesktopEntries.heuristicLookup(modelData.appId);
                        if (entry)
                            Apps.launch(entry);
                    } else {
                        // focused already: cycle to the app's next window
                        Apps.focusWindow(wins[(focusedIndex + 1) % wins.length]);
                    }
                }

                Item {
                    width: root.vertical ? root.bar.chipHeight : root.bar.iconFor(root.widgetId) + 4
                    height: root.vertical ? root.bar.iconFor(root.widgetId) + 8 : root.bar.chipHeight

                    AppIcon {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -1
                        implicitSize: root.bar.iconFor(root.widgetId) + 2
                        name: Apps.iconFor(app.modelData.appId)
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        spacing: 2

                        Repeater {
                            model: Math.min(3, app.wins.length)

                            Rectangle {
                                required property int index

                                width: index === app.focusedIndex || (app.focusedIndex > 2 && index === 2) ? 8 : 3
                                height: 3
                                radius: 1.5
                                color: app.focusedIndex >= 0 ? Colors.primary : Colors.surfaceVariantContent

                                Behavior on width {
                                    Anim {
                                        kind: "fast"
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
