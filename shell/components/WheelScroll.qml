import QtQuick
import qs.config
import qs.services
import qs.theme

// Scrolls the Flickable (or ListView) it's declared in, in place of Qt's own wheel scrolling. Qt
// glides a list for a moment after each wheel notch and counts that as moving, and a press on a
// moving list only stops it: the first click after scrolling did nothing. Here a notch moves the
// list with mochi's spring, which doesn't count as moving. A touchpad moves it with the fingers and
// a swipe glides on as Qt's fling, where a tap stopping it is what you'd expect.
//   ListView { id: list; WheelScroll { flickable: list } }
WheelHandler {
    id: root

    required property Flickable flickable
    // where the notches so far are taking it
    property real goal: 0
    // the spring's value, handed on to contentY while it runs
    property real pos: 0
    property bool driving: false
    // the wheel or the fingers moved the list; `atEnd`: to its bottom (Flickable's movement signals
    // don't fire for this)
    signal scrolled(bool atEnd)

    // the touchpad's last moves, for the glide after a swipe
    property var swipe: []

    readonly property real top: flickable.originY - flickable.topMargin
    readonly property real bottom: Math.max(top, flickable.originY + flickable.contentHeight + flickable.bottomMargin - flickable.height)

    function clamp(y: real): real {
        return Math.max(top, Math.min(bottom, y));
    }

    // (every wheel says it's a touchpad's here: a touchpad's events are the ones in pixels)
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    target: null
    onWheel: event => {
        const f = root.flickable;
        const now = Date.now();
        Ui.listScrolled();
        if (event.pixelDelta.y !== 0) {
            root.anim.stop();
            f.contentY = root.clamp(f.contentY - event.pixelDelta.y);
            root.scrolled(f.contentY >= root.bottom - 1);
            root.swipe = root.swipe.filter(s => now - s.t < 100).concat([
                {
                    t: now,
                    d: -event.pixelDelta.y
                }
            ]);
            return;
        }
        if (event.phase === Qt.ScrollEnd) {
            // the fingers left: glide on at the speed they had (px/s; Qt's velocity runs the other way)
            const moves = root.swipe.filter(s => now - s.t < 100);
            root.swipe = [];
            if (moves.length > 1) {
                const v = moves.reduce((a, s) => a + s.d, 0) / Math.max(16, now - moves[0].t) * 1000;
                f.flick(0, -v);
            }
            return;
        }
        // a high-resolution wheel sends a notch in parts
        if (event.angleDelta.y === 0)
            return;
        root.glide((root.driving ? root.goal : f.contentY) - event.angleDelta.y / 120 * Config.animation.scrollStep);
    }

    function glide(y: real): void {
        const f = root.flickable;
        const to = root.clamp(y);
        if (to === f.contentY && !root.driving)
            return;
        root.anim.stop();
        root.goal = to;
        root.pos = f.contentY;
        root.anim.to = to;
        root.anim.distance = Math.abs(to - f.contentY);
        // at the list's end it stops there, rather than swinging past it and back
        root.anim.room = to === root.top || to === root.bottom ? 0.5 : Motion.overshoot;
        root.driving = true;
        root.scrolled(to >= root.bottom - 1);
        root.anim.start();
    }
    onPosChanged: if (driving)
        flickable.contentY = pos

    // (a handler holds no children: these sit in properties)
    readonly property Anim anim: Anim {
        target: root
        property: "pos"
        kind: "fast"
        onStopped: root.driving = false
    }

    // something else moved the list (a page switch, a drag): stop pulling it to the old goal
    readonly property Connections watcher: Connections {
        target: root.flickable

        function onContentYChanged(): void {
            if (root.driving && root.flickable.contentY !== root.pos)
                root.anim.stop();
        }
        function onMovementStarted(): void {
            root.anim.stop();
        }
    }
}
