import QtQuick
import QtQuick.Shapes

// Material 3 shapes that rectangles can't make, filling the item: "scallop" (the 12-lobe cookie
// of Google's analog clock), "cookie4" (the four-lobed one of its clover clock), "clover" (four
// leaves in an X) and "circle". Drawn as a polar curve, so it's computed once per size and costs
// nothing while it sits still.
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
        case "cookie4":
            // Google Clock's clover widget: lobes on the diagonals reaching the box's edges, shallow
            // dips on the axes (fitted to its dial to within 0.1% of the radius)
            return 1.055 - 0.1618 * Math.cos(4 * t) - 0.0182 * Math.cos(8 * t) + 0.0029 * Math.cos(12 * t) + 0.0036 * Math.cos(16 * t) + 0.0014 * Math.cos(20 * t);
        case "circle":
            return 1;
        default:
            // Google Clock's scallop widget: lobes 6.3% deep with slightly narrower valleys than a
            // plain wave (fitted to its dial to within 0.2% of the radius)
            return 0.9388 + 0.0598 * Math.pow((Math.cos(12 * t) + 1) / 2, 1.12);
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
