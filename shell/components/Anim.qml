import QtQuick
import qs.theme

// NumberAnimation using the shell's motion tokens.
// kind: spatial (default) | fast | slow | effect | effectFast | effectSlow | exit | close | emphasized | press
NumberAnimation {
    property string kind: "spatial"
    // this run's length in px (`Spring` sets it for a Behavior): a long move's bounce shrinks to
    // swing at most `room` px past its end; 0 leaves the bounce as the curve has it
    property real distance: 0
    property real room: Motion.overshoot

    duration: Motion.duration(kind)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.curveFor(kind, distance, room)
}
