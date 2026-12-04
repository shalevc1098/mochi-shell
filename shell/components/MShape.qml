import QtQuick
import QtQuick.Shapes

// Material 3 shapes that rectangles can't make, filling the item: "scallop" (the 12-lobe cookie
// of Google's analog clock), "clover" (four leaves in an X) and "circle". Drawn as a polar curve,
// so it's computed once per size and costs nothing while it sits still.
Shape {
    id: root

    property string shape: "scallop"
    property color color: "white"

    // radius (0..1 of the half size) at angle t, measured clockwise from 3 o'clock
    function radiusAt(t: real): real {
        switch (shape) {
        case "clover":
            {
                // 1 on the diagonals, 0 on the axes; the power widens the leaves and rounds the notches
                const s = (1 - Math.cos(4 * t)) / 2;
                return 0.6 + 0.4 * Math.pow(s, 0.62);
            }
        case "circle":
            return 1;
        default:
            return 0.94 + 0.06 * Math.cos(12 * t);
        }
    }

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        fillColor: root.color
        strokeWidth: -1
        strokeColor: "transparent"

        PathPolyline {
            path: {
                const pts = [];
                const rx = root.width / 2;
                const ry = root.height / 2;
                for (let i = 0; i <= 360; i += 2) {
                    const t = i * Math.PI / 180;
                    const r = root.radiusAt(t);
                    pts.push(Qt.point(rx + rx * r * Math.cos(t), ry + ry * r * Math.sin(t)));
                }
                return pts;
            }
        }
    }
}
