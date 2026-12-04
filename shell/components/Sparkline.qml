import QtQuick
import QtQuick.Shapes
import qs.theme

// Tiny line graph of values in 0..1 (newest on the right) with a soft fill underneath.
Shape {
    id: root

    property var values: []
    property int capacity: 60
    property color color: Colors.primary
    property real pad: 4 // keep the line off the edges
    property bool autoScale: true
    property real floor: 0.2 // smallest range when auto scaling (so 1% isn't a full-height wiggle)
    readonly property real ceiling: autoScale ? Math.min(1, Math.max(floor, Math.max(...values.slice(-capacity), 0) * 1.25)) : 1

    readonly property var points: {
        const n = Math.max(2, capacity);
        const v = values.slice(-n);
        const pts = [];
        for (let i = 0; i < v.length; i++)
            pts.push(Qt.point(width - pad - (v.length - 1 - i) * (width - pad * 2) / (n - 1), height - pad - Math.max(0, Math.min(1, v[i] / ceiling)) * (height - pad * 2)));
        return pts;
    }

    preferredRendererType: Shape.CurveRenderer
    visible: points.length > 1

    ShapePath {
        strokeWidth: -1
        fillColor: Colors.alpha(root.color, 0.18)

        PathPolyline {
            path: root.points.length > 1 ? [Qt.point(root.points[0].x, root.height), ...root.points, Qt.point(root.points[root.points.length - 1].x, root.height)] : []
        }
    }

    ShapePath {
        strokeColor: root.color
        strokeWidth: 2
        fillColor: "transparent"
        capStyle: ShapePath.RoundCap
        joinStyle: ShapePath.RoundJoin

        PathPolyline {
            path: root.points
        }
    }
}
