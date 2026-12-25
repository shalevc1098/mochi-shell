import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme

// A panel that grows out of whatever opened it (a bar chip, or the bar edge when opened by a
// keybind), overshoots a little like a droplet, and shrinks back into its origin on close.
// Content keeps its final size and is revealed by the growing frame, so text never stretches.
// The overlay it lives in starts right where the bar ends, so the chip sits just outside it.
Item {
    id: root

    required property string name
    required property string screenName
    required property real barSpace
    required property bool barTop

    property real contentWidth: 360
    property real contentHeight: 300
    property string align: "anchor" // anchor | left | right | center (under the bar) | middle (of the screen)
    property string fallbackAlign: "center" // used by "anchor" panels opened without a chip (keybind / IPC)
    readonly property string place: align === "anchor" && !hasOrigin ? fallbackAlign : align
    property bool scrim: false // dims the whole screen (drawn by the overlay window in Shell)
    property real gap: Style.space(Config.panels.gap)
    property real edge: Style.space(Config.panels.edge)
    property color color: Colors.alpha(Colors.panel, Config.appearance.panelOpacity)
    // a panel's own background (the media panel's blurred cover), drawn inside the frame: it
    // follows the frame as it grows and bounces. In the content it covered only the content's
    // box, and the frame's plain color showed around it while the panel bounced open.
    property Item backdrop: null
    // (into the clip's contentItem: a child of the ClippingRectangle itself isn't clipped)
    onBackdropChanged: if (backdrop)
        backdrop.parent = backdropClip.contentItem
    property real radius: Config.panels.radius * Style.roundScale
    default property alias content: body.data

    readonly property bool open: Ui.panel === name && Ui.screen === screenName
    property real progress: 0
    readonly property real settled: Math.min(1, progress)
    readonly property bool active: progress > 0.001 || open
    // open and done growing: a panel's own motions (a page sliding in, a highlight moving) wait
    // for this, since on top of the growing frame they looked like the content jittered
    readonly property bool ready: open && !waitingForFrame && !anim.running

    // On screen, as Ui.activePanels counts it. Remembered, since a panel made already open gets
    // here twice (the change handler runs while it's made, then onCompleted): counted twice, it
    // never got back to 0, and locking and screenshots waited 1.5 s for it from then on.
    property bool countedOnScreen: false
    function countOnScreen(on: bool): void {
        if (on === countedOnScreen)
            return;
        countedOnScreen = on;
        Ui.activePanels = Math.max(0, Ui.activePanels + (on ? 1 : -1));
    }
    onActiveChanged: {
        countOnScreen(active);
        if (!active)
            hidden();
    }
    Component.onDestruction: countOnScreen(false)

    // Captured when opening so a closing panel doesn't jump if another one opens meanwhile.
    property rect origin: Qt.rect(0, 0, 0, 0)
    property bool hasOrigin: false

    // the screen edge the bar is on (from the overlay this panel is in): top | bottom | left |
    // right. Beside a bar down the side, a panel opens next to it, level with its chip.
    readonly property string barSide: parent?.barSide ?? (barTop ? "top" : "bottom")
    readonly property bool sideBar: barSide === "left" || barSide === "right"

    // final geometry
    readonly property real fw: Math.min(contentWidth, sideBar && place !== "middle" ? width - gap - edge : width - edge * 2)
    readonly property real fh: Math.min(contentHeight, place === "middle" || sideBar ? height - edge * 2 : height - gap - edge)
    readonly property real fx: {
        if (sideBar && (place === "anchor" || place === "center"))
            return barSide === "left" ? gap : width - fw - gap;
        switch (place) {
        case "left":
            return edge;
        case "right":
            return width - fw - edge;
        case "center":
        case "middle":
            return (width - fw) / 2;
        default:
            return Style.clamp(origin.x + origin.width / 2 - fw / 2, edge, width - fw - edge);
        }
    }
    readonly property real fy: {
        if (place === "middle")
            return (height - fh) / 2;
        if (!sideBar)
            return barTop ? gap : height - gap - fh;
        if (place === "anchor")
            return Style.clamp(origin.y + origin.height / 2 - fh / 2, edge, height - fh - edge);
        return place === "center" ? (height - fh) / 2 : edge;
    }

    // the final geometry in whole pixels (where the frame and the content come to rest)
    readonly property real restX: Math.round(fx)
    readonly property real restY: Math.round(fy)
    readonly property real restW: Math.round(fw)
    readonly property real restH: Math.round(fh)

    // start geometry
    readonly property bool fromChip: hasOrigin && place !== "middle"
    // chip position in overlay coordinates (the bar window is directly above / below us, or
    // beside us for a bar down the side)
    readonly property real originX: barSide === "left" ? origin.x - barSpace : barSide === "right" ? width + origin.x : origin.x
    readonly property real originY: sideBar ? origin.y : barTop ? origin.y - barSpace : height + origin.y
    // (from the whole-pixel rest geometry: from the fractional one, a centered panel's middle
    // started up to a pixel off where it ends, and the content nudged into place at the end)
    readonly property real sx: fromChip ? originX : sideBar && place !== "middle" ? (barSide === "left" ? restX - gap : restX + restW + gap) : restX + restW * 0.18
    readonly property real sy: fromChip ? originY : place === "middle" ? restY + restH * 0.15 : sideBar ? restY + restH * 0.18 : barTop ? restY - gap : restY + restH + gap
    readonly property real sw: fromChip ? origin.width : sideBar && place !== "middle" ? 0 : restW * 0.64
    readonly property real sh: fromChip ? origin.height : place === "middle" ? restH * 0.7 : sideBar ? restH * 0.64 : 0

    signal opened
    signal closed // closing starts (the panel is still on screen, animating away)
    // fully gone: reset what it shows here (a page, an editor), not on `closed`, or the panel
    // switches to its main page while it shrinks away
    signal hidden

    Component.onCompleted: {
        if (!Ui.known[name]) {
            const k = Object.assign({}, Ui.known);
            k[name] = true;
            Ui.known = k;
        }
        // made when it was asked for (a PanelSlot), so already open: no change to react to.
        // It counts as on screen from here, and opens once everything in it is made (its own
        // onOpened reaches into its content).
        countOnScreen(active);
        if (open)
            Qt.callLater(root.openMade);
    }
    function openMade(): void {
        if (open && progress === 0 && !anim.running && !waitingForFrame)
            follow();
    }

    function lerp(a: real, b: real, t: real): real {
        return a + (b - a) * t;
    }
    // where an edge is now, from where it starts to where it rests (exactly there when open)
    function travel(from: real, to: real): real {
        return progress === 1 ? to : lerp(from, to, shaped);
    }
    // A long way to grow bounces no farther than a short one (see Motion.curveFor): past
    // `Motion.overshoot` px at the edge that travels farthest, the overshoot is scaled down. From
    // the geometry as it is now, not at the start: a panel's content can still be sizing itself
    // while it grows (the control center's first opening started out 44 px tall).
    readonly property real farthest: Math.max(Math.abs(restX - sx), Math.abs(restY - sy), Math.abs(restX + restW - sx - sw), Math.abs(restY + restH - sy - sh))
    // (scaled by the opening curve's peak, not the running one's: closed mid-bounce, the closing
    // curve has none, and the panel jumped out to its full bounce before shrinking)
    readonly property real shaped: progress <= 1 ? progress : 1 + (progress - 1) * Math.min(1, Motion.overshoot / Math.max(0.001, Motion.peak("spatial") * farthest))

    // snap to physical pixels: a panel resting on a half pixel (centering at 1.5x scaling) gets
    // resampled and everything in it looks soft
    readonly property real dpr: Window.window?.devicePixelRatio ?? 1
    function snap(v: real): real {
        return Math.round(v * dpr) / dpr;
    }

    anchors.fill: parent
    visible: active

    onOpenChanged: follow()
    function follow(): void {
        anim.stop();
        if (open) {
            hasOrigin = Ui.hasAnchor;
            origin = Ui.anchor;
            anim.kind = "spatial";
            anim.to = 1;
            waitingForFrame = true;
            frameFallback.restart();
            Window.window?.update();
        } else {
            waitingForFrame = false;
            anim.kind = "close";
            anim.to = 0;
            anim.start();
        }
        open ? opened() : closed();
    }

    // asked for again from another chip while open (a tray menu switching apps): move there and
    // start over (the menu's submenu stack belongs to the other app)
    Connections {
        target: Ui

        function onRetarget(): void {
            if (!root.open)
                return;
            root.hasOrigin = Ui.hasAnchor;
            root.origin = Ui.anchor;
            root.opened();
        }
    }

    // The overlay window is set up when a panel opens, and its first frame takes a moment: grow
    // only once it's on screen, or the start of the animation plays while nothing shows yet and
    // the panel pops in half grown.
    property bool waitingForFrame: false
    // The content's first draw is slow (images, previews and the rounded clip go to the GPU):
    // done mid-animation it froze the panel for ~50 ms. So while opening it's drawn from the
    // first frame at an invisible opacity, before the growing starts.
    readonly property real warm: open ? 0.004 : 0
    // Content still coming in (the wallpaper picker's pictures, read when it's made) holds the
    // growing until it's there, so it reaches the GPU in those invisible frames too: arriving just
    // after the start, it dropped a 45 ms frame. The fallback still starts it in time.
    property bool preparing: false
    // and one more frame once it's in: the next one to come may have been drawn without it
    property int settleFrames: 0
    onPreparingChanged: if (!preparing && waitingForFrame) {
        settleFrames = 1;
        Window.window?.update();
    }

    function go(force: bool): void {
        if (!waitingForFrame || (preparing && !force))
            return;
        // the animation first: the other way round, `ready` was true for a moment in between
        // (the wallpaper picker's spare cards took it for open and loaded mid-grow)
        frameFallback.stop();
        anim.start();
        waitingForFrame = false;
    }

    Connections {
        target: root.Window.window
        enabled: root.waitingForFrame

        function onFrameSwapped(): void {
            if (root.settleFrames > 0 && !root.preparing) {
                root.settleFrames--;
                root.Window.window?.update();
                return;
            }
            root.go(false);
        }
    }

    Timer {
        id: frameFallback

        interval: 250
        onTriggered: root.go(true)
    }

    Anim {
        id: anim

        target: root
        property: "progress"
    }

    // panels that dim the screen don't need a shadow (and together they'd cross Hyprland's
    // blur threshold, giving a blurred ring around the panel)
    Shadow {
        target: frame
        visible: Config.appearance.shadows && !root.scrim && frame.width > 1 && frame.height > 1
        radius: frame.radius
        blur: 30
        offsetY: 6
        strength: 0.32
        // this area ends at the bar's edge (Shell.qml clips it there). The fade runs on down
        // the panel's sides: faded only up to the panel, their shadow stayed full strength to
        // the top and stuck out at the corners like dark tabs.
        fadeSide: root.place === "middle" ? "" : root.barSide
        fadeEdge: root.barSide === "bottom" ? root.height : root.barSide === "right" ? root.width : 0
        fadeLength: root.gap + blur
    }

    // The panel's surface: background and outline only. The content is drawn separately (below)
    // so it never goes through a texture the size of this frame.
    Rectangle {
        id: frame

        // Each edge on its own path, at sub-pixel positions (the rounded rectangle is antialiased),
        // landing on whole pixels at rest. Rounded to whole pixels, the end of the bounce (about a
        // pixel back) could only happen as one step: the panel sat still at the peak, then
        // snapped back. (And rounding the position and size separately let one tick over before
        // the other: the whole panel jumped a pixel up and back down.)
        x: root.travel(root.sx, root.restX)
        y: root.travel(root.sy, root.restY)
        width: Math.max(0, root.travel(root.sx + root.sw, root.restX + root.restW) - x)
        height: Math.max(0, root.travel(root.sy + root.sh, root.restY + root.restH) - y)
        radius: Math.min(root.lerp(root.sh / 2, root.radius, root.settled), width / 2, height / 2)
        // nothing under a backdrop once it shows: both soften the same rounded edge, and this
        // color came through in the edge's last pixel as a thin rim
        color: root.backdrop && root.backdrop.opacity >= 1 ? "transparent" : root.color
        // no outline around a backdrop: in the theme's line color it showed as a rim around the
        // cover, with the cover stopping just inside it
        border.width: root.backdrop ? 0 : Colors.lineWidth
        border.color: Colors.alpha(Colors.line, Config.appearance.panelOpacity)
        // closing, it fades over the last third of the shrink, together with the content
        opacity: Math.max(root.warm, Math.min(1, root.progress * (root.open ? 4 : 3)))

        ClippingRectangle {
            id: backdropClip

            anchors.fill: parent
            anchors.margins: frame.border.width
            radius: Math.max(0, frame.radius - frame.border.width)
            color: "transparent"
            visible: root.backdrop !== null
        }

        // swallow input so it doesn't reach the click-outside catcher behind the panel
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onWheel: wheel => wheel.accepted = true
        }
    }

    // The content's box: the frame's inside, clipped square (a scissor, no texture).
    Item {
        id: plain

        readonly property real inset: frame.border.width

        x: frame.x + inset
        y: frame.y + inset
        width: Math.max(0, frame.width - inset * 2)
        height: Math.max(0, frame.height - inset * 2)
        clip: true
        opacity: frame.opacity
    }

    // While the frame grows and bounces, its rounded corners pass over the content: the content is
    // drawn once at its final size and a rounded mask the frame's shape is moved over it. (Drawing
    // it through a clipping texture the size of the frame resampled it on every frame: small icons
    // like the calendar's rain clouds wobbled by a pixel the whole time a panel opened.)
    Item {
        id: cornerMask

        width: body.width
        height: body.height
        visible: false
        layer.enabled: root.active

        Rectangle {
            x: -body.x
            y: -body.y
            width: plain.width
            height: plain.height
            radius: Math.max(0, frame.radius - plain.inset)
        }
    }

    // The content travels with the frame: it stays centered on the frame's middle as that moves
    // from the chip to its place (and bounces). It's moved as one finished picture at sub-pixel
    // positions: moved in whole pixels, a slow part of the motion (the end of the bounce) went in
    // visible 1 px steps, back and forth, and icons and text looked like they jittered.
    function ride(start: real, startSize: real, end: real, endSize: real): real {
        const v = lerp(start + startSize / 2, end + endSize / 2, shaped) - (end + endSize / 2);
        return Math.abs(v) < 0.01 ? 0 : v; // exactly in place at rest: whole pixels, crisp
    }
    readonly property real rideX: ride(sx, sw, restX, restW)
    readonly property real rideY: ride(sy, sh, restY, restH)

    Item {
        id: body

        parent: plain
        x: root.restX + root.rideX - frame.x - plain.inset
        y: root.restY + root.rideY - frame.y - plain.inset
        width: root.restW
        height: root.restH
        // always drawn through the layer while shown: switching to direct drawing once the panel
        // settled moved the icons by a pixel at the very end
        layer.enabled: root.active
        layer.smooth: true // in between pixels while moving
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cornerMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
        // there almost from the start of opening (an empty frame first looked like a glitch), and
        // closing it fades out with the frame, just ahead of it (gone earlier, an empty frame was
        // left shrinking for a moment)
        opacity: Math.max(root.warm, Style.clamp((root.progress - 0.05) / 0.35, 0, 1))
    }
}
