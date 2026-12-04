import QtQuick
import qs.theme

// Hover / press overlay for anything clickable. Fills its parent.
MouseArea {
    id: root

    property color color: Colors.surfaceContent
    property real radius: parent && parent.radius !== undefined ? parent.radius : 0
    property real hoverOpacity: 0.08
    property real pressOpacity: 0.14

    anchors.fill: parent
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

    // pressed and still over it: sliding off while holding cancels the press visually (like
    // Android), instead of leaving a pressed shade with no hover around it
    readonly property bool held: pressed && containsMouse

    // follow the parent's corners exactly (including per-corner radii, e.g. segmented buttons)
    readonly property bool cornered: !!parent && parent.topLeftRadius !== undefined

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        topLeftRadius: root.cornered ? root.parent.topLeftRadius : root.radius
        topRightRadius: root.cornered ? root.parent.topRightRadius : root.radius
        bottomLeftRadius: root.cornered ? root.parent.bottomLeftRadius : root.radius
        bottomRightRadius: root.cornered ? root.parent.bottomRightRadius : root.radius
        color: root.color
        opacity: !root.enabled ? 0 : root.held ? root.pressOpacity : root.containsMouse ? root.hoverOpacity : 0

        Behavior on opacity {
            Anim {
                kind: "effectFast"
            }
        }
    }
}
