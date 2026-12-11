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
    // a low, slow wave with a thin line, like Android's (a 3 px wave every 1.1 s read as jittery)
    readonly property real wavelength: 20
    readonly property real amplitude: 1.6
    readonly property real stroke: 2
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
        duration: 3500
        loops: Animation.Infinite
        running: root.playing && root.visible && root.width > 0
    }

    // unplayed rest; it and the played part run into the handle, which sits on top
    Rectangle {
        x: root.handleX
        width: Math.max(0, root.width - x)
        height: 2
        radius: 1
        anchors.verticalCenter: parent.verticalCenter
        color: root.trackColor
    }

    // played part, paused: a straight line (fades in as the wave flattens; squashing the wave alone
    // would squash its stroke away too)
    Rectangle {
        width: root.handleX
        height: root.stroke
        radius: root.stroke / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.color
        opacity: 1 - root.wave
    }

    // played part, playing: a long wave sliding back toward the start under a window as wide as
    // the progress. The window starts half a line in and a round end bobs along with the wave there
    // (the window's edge alone cut the wave off flat, which read as broken)
    Item {
        x: root.stroke / 2
        width: Math.max(0, root.handleX - x)
        height: parent.height
        clip: true
        opacity: Math.min(1, root.wave * 1.5)

        Shape {
            x: -root.phase - parent.x
            width: root.width + root.wavelength * 2
            height: parent.height
            preferredRendererType: Shape.CurveRenderer
            transform: Scale {
                origin.y: root.height / 2
                yScale: Math.max(0.001, root.wave)
            }

            ShapePath {
                strokeColor: root.color
                strokeWidth: root.stroke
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

    Rectangle {
        width: root.stroke
        height: root.stroke
        radius: root.stroke / 2
        visible: root.handleX > root.stroke
        // the wave's height at its start: the Shape above sits at -phase, scaled by `wave`
        y: root.height / 2 + root.wave * root.amplitude * Math.sin((root.stroke / 2 + root.phase) / root.wavelength * 2 * Math.PI) - root.stroke / 2
        color: root.color
        opacity: Math.min(1, root.wave * 1.5)
    }

    // handle
    Rectangle {
        x: root.handleX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 3.5
        height: root.dragging ? 20 : 16
        radius: width / 2
        color: root.color

        Spring on height {
            kind: "fast"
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
