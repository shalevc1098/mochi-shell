import QtQuick
import QtQuick.Shapes
import qs.theme

// Android's media seek bar: the played part is a wave that travels while playing and flattens
// into a line when paused, the rest a thin straight line, the handle a tall narrow pill. Drag or
// click to seek. The wave is drawn once and only slides (a transform), so animating it is cheap.
Item {
    id: root

    property real value: 0 // 0..1
    property bool playing: false
    property bool seekable: true
    property color color: "white"
    property color trackColor: Qt.rgba(1, 1, 1, 0.35)
    readonly property real wavelength: 20
    readonly property real amplitude: 3
    property real phase: 0
    property real wave: playing ? 1 : 0 // 0 = flat line
    readonly property bool dragging: area.pressed
    property real dragValue: 0
    readonly property real shown: dragging ? dragValue : Math.max(0, Math.min(1, value))
    readonly property real handleX: shown * width

    signal seek(real value)

    implicitHeight: 24

    Behavior on wave {
        Anim {
            kind: "spatial"
        }
    }

    NumberAnimation on phase {
        from: 0
        to: root.wavelength
        duration: 1100
        loops: Animation.Infinite
        running: root.playing && root.visible && root.width > 0
    }

    // unplayed rest
    Rectangle {
        x: root.handleX + 6
        width: Math.max(0, root.width - x)
        height: 2
        radius: 1
        anchors.verticalCenter: parent.verticalCenter
        color: root.trackColor
    }

    // played part, paused: a straight line (fades in as the wave flattens; squashing the wave alone
    // would squash its stroke away too)
    Rectangle {
        width: Math.max(0, root.handleX - 6)
        height: 3
        radius: 1.5
        anchors.verticalCenter: parent.verticalCenter
        color: root.color
        opacity: 1 - root.wave
    }

    // played part, playing: a long wave sliding under a window as wide as the progress
    Item {
        width: Math.max(0, root.handleX - 6)
        height: parent.height
        clip: true
        opacity: Math.min(1, root.wave * 1.5)

        Shape {
            x: -root.wavelength + root.phase
            width: root.width + root.wavelength * 2
            height: parent.height
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                origin.y: root.height / 2
                yScale: Math.max(0.001, root.wave)
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: 3
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: {
                        const pts = [];
                        const w = root.width + root.wavelength * 2;
                        const mid = root.height / 2;
                        for (let x = 0; x <= w; x += 2)
                            pts.push(Qt.point(x, mid + root.amplitude * Math.sin(x / root.wavelength * 2 * Math.PI)));
                        return pts;
                    }
                }
            }
        }
    }

    // handle
    Rectangle {
        x: root.handleX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: root.dragging ? 20 : 16
        radius: 2
        color: root.color

        Behavior on height {
            Anim {
                kind: "fast"
            }
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        enabled: root.seekable
        cursorShape: root.seekable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: mouse => root.dragValue = Math.max(0, Math.min(1, mouse.x / width))
        onPositionChanged: mouse => root.dragValue = Math.max(0, Math.min(1, mouse.x / width))
        onReleased: root.seek(root.dragValue)
    }
}
