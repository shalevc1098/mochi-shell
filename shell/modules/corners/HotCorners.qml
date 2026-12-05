pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services

// Hot corners (hotCorners.*): resting the pointer in a screen corner for a moment runs that
// corner's action. Each is a tiny window on the overlay layer, only where an action is set;
// corners where two monitors meet are skipped (the pointer just crosses them), and so are
// monitors showing a fullscreen window (games), unless the settings say otherwise.
Variants {
    model: Config.hotCorners.enabled ? Quickshell.screens : []

    Scope {
        id: scope

        required property ShellScreen modelData
        readonly property bool fullscreen: Hyprland.monitorFor(modelData)?.activeWorkspace?.hasFullscreen ?? false

        // whether another monitor touches this corner (then it isn't a real corner)
        function shared(top: bool, left: bool): bool {
            const s = modelData;
            const x = left ? s.x : s.x + s.width;
            const y = top ? s.y : s.y + s.height;
            return Quickshell.screens.some(o => o !== s && x >= o.x && x <= o.x + o.width && y >= o.y && y <= o.y + o.height);
        }

        Variants {
            model: [
                {
                    key: "topLeft",
                    top: true,
                    left: true
                },
                {
                    key: "topRight",
                    top: true,
                    left: false
                },
                {
                    key: "bottomLeft",
                    top: false,
                    left: true
                },
                {
                    key: "bottomRight",
                    top: false,
                    left: false
                }
            ].filter(c => (Config.hotCorners[c.key] ?? "none") !== "none" && !(Config.hotCorners.outerOnly && scope.shared(c.top, c.left)))

            PanelWindow {
                id: corner

                required property var modelData
                readonly property string action: Config.hotCorners[modelData.key] ?? "none"

                screen: scope.modelData
                visible: !(Config.hotCorners.ignoreFullscreen && scope.fullscreen)
                anchors.top: modelData.top
                anchors.bottom: !modelData.top
                anchors.left: modelData.left
                anchors.right: !modelData.left
                implicitWidth: Math.max(1, Config.hotCorners.size)
                implicitHeight: Math.max(1, Config.hotCorners.size)
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "mochi-hotcorner"

                MouseArea {
                    id: hit

                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: wait.restart()
                    onExited: wait.stop()
                }

                Timer {
                    id: wait

                    interval: Math.max(0, Config.hotCorners.delay)
                    onTriggered: if (hit.containsMouse)
                        Actions.run(corner.action, {
                            screen: scope.modelData.name
                        })
                }
            }
        }
    }
}
