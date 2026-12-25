pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.services
import qs.theme
import qs.components

// CPU, memory and GPU (or disk) as rings.
WCard {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }

    color: root.look.card

    readonly property var labels: ["CPU", "Memory", SysStats.hasGpu ? "GPU" : "Disk"]

    function read(): var {
        const temp = t => isNaN(t) ? "" : `${Math.round(t)}°C`;
        return [
            {
                level: SysStats.cpu,
                detail: temp(SysStats.cpuTemp)
            },
            {
                level: SysStats.memRatio,
                detail: SysStats.gib(SysStats.memUsed)
            },
            SysStats.hasGpu ? {
                level: SysStats.gpuLoad,
                detail: temp(SysStats.gpuTemp)
            } : {
                level: SysStats.diskUsed / Math.max(1, SysStats.diskTotal),
                detail: ""
            }
        ].map(r => ({
                    level: Math.max(0, Math.min(1, r.level || 0)),
                    detail: r.detail
                }));
    }

    // The stats arrive at their own times; the rings read them together every 2 s and redraw
    // only when something visibly changed: one frame per update, no glide (an eased glide costs
    // a burst of frames every couple of seconds, which keeps the GPU clocking up).
    property var shown: [
        {
            level: 0,
            detail: ""
        },
        {
            level: 0,
            detail: ""
        },
        {
            level: 0,
            detail: ""
        }
    ]

    function sample(): void {
        const next = read();
        if (next.some((r, i) => Math.abs(r.level - shown[i].level) >= 0.005 || r.detail !== shown[i].detail))
            shown = next;
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.sample()
    }

    Component.onCompleted: SysStats.watchers++
    Component.onDestruction: SysStats.watchers = Math.max(0, SysStats.watchers - 1)

    Row {
        spacing: Style.gapXl

        Repeater {
            model: root.labels

            Column {
                id: ring

                required property string modelData
                required property int index
                readonly property real size: 96
                readonly property real level: root.shown[index]?.level ?? 0

                spacing: 6

                Item {
                    width: ring.size
                    height: ring.size

                    Shape {
                        anchors.fill: parent
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: Colors.alpha(Colors.outlineVariant, 0.8)
                            strokeWidth: 10
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathAngleArc {
                                centerX: ring.size / 2
                                centerY: ring.size / 2
                                radiusX: ring.size / 2 - 6
                                radiusY: ring.size / 2 - 6
                                startAngle: 135
                                sweepAngle: 270
                            }
                        }

                        ShapePath {
                            strokeColor: ring.level > 0.9 ? Colors.error : root.look.accent
                            strokeWidth: 10
                            fillColor: "transparent"
                            capStyle: ShapePath.RoundCap

                            PathAngleArc {
                                centerX: ring.size / 2
                                centerY: ring.size / 2
                                radiusX: ring.size / 2 - 6
                                radiusY: ring.size / 2 - 6
                                startAngle: 135
                                sweepAngle: Math.max(0.5, 270 * ring.level)
                            }
                        }
                    }

                    MText {
                        anchors.centerIn: parent
                        text: `${Math.round(ring.level * 100)}%`
                        font.pixelSize: 22
                        font.weight: Font.DemiBold
                        font.features: ({
                                "tnum": 1
                            })
                    }
                }

                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: ring.modelData
                    font.weight: Font.Medium
                }
                MText {
                    // a set width: a Column leaves out an empty text, and the card grew (and moved
                    // up) when the first readings came
                    width: ring.size
                    horizontalAlignment: Text.AlignHCenter
                    text: root.shown[ring.index]?.detail ?? ""
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
            }
        }
    }
}
