import QtQuick
import qs.theme

// NumberAnimation using the shell's motion tokens.
// kind: spatial (default) | fast | slow | effect | effectFast | effectSlow | exit | close | emphasized | press
NumberAnimation {
    property string kind: "spatial"

    duration: Motion.duration(kind)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.curve(kind)
}
