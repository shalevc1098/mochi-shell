import QtQuick
import QtQuick.Effects
import qs.config
import qs.theme

// Drop shadow for a rounded shape. Place it right before `target` (same parent).
// When the shape is see-through, the part of the shadow under it is cut away, so you never see a
// dark blotch (darker middle, lighter corners) through the panel. While Hyprland blur is on, the
// shadow stays faint enough that the compositor doesn't blur it into a halo.
Item {
    id: root

    required property Item target
    property real radius: 0
    property real blur: 30
    property real offsetY: 6
    property real spread: 0
    property real strength: 0.32
    property bool cutout: Config.appearance.panelOpacity < 0.999
    // An edge the window cuts the shadow off at (a panel's bar side: panels are clipped there so
    // they come out from under the bar). The shadow fades out over fadeLength before it: cut off,
    // it ended in a hard line a few px above the panel that ran on past its corners.
    property string fadeSide: "" // "top" / "bottom" / "left" / "right"; "" for none
    property real fadeEdge: 0 // where that edge is, in the parent's coordinates
    property real fadeLength: 8
    readonly property bool fades: fadeSide !== ""
    readonly property real pad: blur + Math.abs(offsetY) + spread + 2
    readonly property real alpha: Config.appearance.blur ? Math.min(strength, 0.3) : strength

    x: target.x - pad
    y: target.y - pad
    width: target.width + pad * 2
    height: target.height + pad * 2
    visible: target.visible && target.width > 1 && target.height > 1

    Item {
        anchors.fill: parent
        layer.enabled: root.cutout || root.fades
        layer.effect: MultiEffect {
            maskEnabled: true
            maskInverted: true
            maskSource: hole
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        RectangularShadow {
            x: root.pad
            y: root.pad
            width: root.target.width
            height: root.target.height
            radius: root.radius
            blur: root.blur
            spread: root.spread
            offset.y: root.offsetY
            color: Colors.alpha(Colors.shadow, root.alpha * root.target.opacity)
        }
    }

    // the shape's footprint, used to punch the hole
    Item {
        id: hole

        anchors.fill: parent
        visible: false
        layer.enabled: root.cutout || root.fades

        Rectangle {
            visible: root.cutout
            x: root.pad
            y: root.pad
            width: root.target.width
            height: root.target.height
            radius: root.radius
            color: "black"
        }

        // cut away fully at the edge, nothing at fadeLength from it
        Rectangle {
            id: fade

            readonly property bool across: root.fadeSide === "left" || root.fadeSide === "right"
            readonly property bool far: root.fadeSide === "bottom" || root.fadeSide === "right"
            readonly property real edge: root.fadeEdge - (across ? root.x : root.y)

            visible: root.fades
            x: across ? (far ? edge - root.fadeLength : edge) : 0
            y: across ? 0 : (far ? edge - root.fadeLength : edge)
            width: across ? root.fadeLength : parent.width
            height: across ? parent.height : root.fadeLength
            gradient: Gradient {
                orientation: fade.across ? Gradient.Horizontal : Gradient.Vertical

                GradientStop {
                    position: 0
                    color: fade.far ? "transparent" : "black"
                }
                GradientStop {
                    position: 1
                    color: fade.far ? "black" : "transparent"
                }
            }
        }
    }
}
