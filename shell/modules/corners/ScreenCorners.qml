pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config

// Rounded screen corners: four tiny click-through windows per monitor. They sit on the overlay
// layer, so they hide while the monitor shows a fullscreen window.
Variants {
    model: Config.appearance.screenCorners > 0 ? Quickshell.screens : []

    Scope {
        id: scope

        required property ShellScreen modelData
        readonly property int r: Config.appearance.screenCorners
        readonly property bool fullscreen: Hyprland.monitorFor(modelData)?.activeWorkspace?.hasFullscreen ?? false

        Variants {
            model: [
                {
                    top: true,
                    left: true,
                    rot: 0
                },
                {
                    top: true,
                    left: false,
                    rot: 90
                },
                {
                    top: false,
                    left: false,
                    rot: 180
                },
                {
                    top: false,
                    left: true,
                    rot: 270
                }
            ]

            PanelWindow {
                required property var modelData

                screen: scope.modelData
                visible: !scope.fullscreen
                anchors.top: modelData.top
                anchors.bottom: !modelData.top
                anchors.left: modelData.left
                anchors.right: !modelData.left
                implicitWidth: scope.r
                implicitHeight: scope.r
                exclusionMode: ExclusionMode.Ignore
                color: "transparent"
                mask: Region {}
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.namespace: "mochi-corner"

                Shape {
                    anchors.fill: parent
                    rotation: modelData.rot
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: "black"
                        strokeWidth: -1
                        startX: 0
                        startY: 0

                        PathLine {
                            x: scope.r
                            y: 0
                        }
                        PathArc {
                            x: 0
                            y: scope.r
                            radiusX: scope.r
                            radiusY: scope.r
                            direction: PathArc.Counterclockwise
                        }
                        PathLine {
                            x: 0
                            y: 0
                        }
                    }
                }
            }
        }
    }
}
