pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Workspace strip with up to `bar.workspaces.max` slots. Scrolling never stops at the last
// slot: the strip slides along like a carousel so the active workspace stays on the last slot.
// Occupied neighbours melt into one capsule, and the active pill stretches toward its target
// (leading edge races ahead, trailing edge catches up). Workspaces that live on another monitor
// look faint and are skipped by the wheel, so it never throws you onto the other screen.
// Styles: numbers | dots | pills
Item {
    id: root

    required property var bar

    // (from Wm: Hyprland, Niri or Sway)
    readonly property string output: bar.screen?.name ?? ""
    readonly property int activeId: Math.max(1, Wm.activeOn(output))
    property string widgetId: "" // set by the bar: this strip's own settings (bar.widgets)
    readonly property string style: bar.opt(widgetId, "style", Config.bar.workspaces.style)
    readonly property int maxSlots: Math.max(1, Config.bar.workspaces.max)
    // a slot is as wide as the bar's modules are tall unless set (Fine-tune)
    readonly property real slot: Config.bar.workspaces.slotWidth > 0 ? Config.bar.workspaces.slotWidth : bar.chipHeight
    readonly property real slotH: bar.chipHeight
    readonly property real inset: Config.bar.workspaces.inset

    // numbers that are only on other screens (Niri numbers each screen's own, so none there)
    readonly property var away: {
        const here = {}, there = {};
        for (const ws of Wm.workspaces) {
            if (ws.output === output)
                here[ws.id] = true;
            else if (ws.output)
                there[ws.id] = true;
        }
        const a = {};
        for (const id in there)
            if (!here[id])
                a[id] = true;
        return a;
    }
    readonly property var occupied: {
        const o = {};
        for (const ws of Wm.workspaces)
            if (ws.windows > 0 && ws.output === output)
                o[ws.id] = true;
        return o;
    }
    // at least `shown` slots, more if this monitor has higher workspaces, never more than max
    readonly property int count: {
        let n = Math.max(1, Config.bar.workspaces.shown, activeId);
        for (const ws of Wm.workspaces)
            if (ws.id > 0 && ws.output === output)
                n = Math.max(n, ws.id);
        return Math.min(n, maxSlots);
    }

    property int start: 1 // first workspace id on the strip
    property int activeIndex: 0
    // The active pill shoots over like a beam and lands as one. Both ends ride the same slow
    // spring (past the slot and back), the front end running ahead of it and the back end behind
    // while travelling; they meet exactly at the bounce's peak. So the round pill swings past the
    // number once, as a whole, and settles on it. (Two separate springs pushed it sideways again
    // after it had settled: a wiggle.)
    property real fromL: 0
    property real fromR: 0
    property real toL: 0
    property real toR: 0
    property bool goingRight: true
    property real phase: 1 // 0 -> 1 linearly over the move
    readonly property real edgeL: fromL + (toL - fromL) * bounced(goingRight ? trailAt(phase) : leadAt(phase))
    readonly property real edgeR: fromR + (toR - fromR) * bounced(goingRight ? leadAt(phase) : trailAt(phase))
    // It swings past the slot by at most this much, wherever it lands: the spring's overshoot
    // grows with the distance, so a jump across three slots swung clean past its number (and
    // past the strip's end into the gap beside it). A long jump gets a smaller bounce of the same
    // shape instead (held flat at the target, it didn't bounce at all).
    readonly property real room: Config.bar.workspaces.overshoot
    property real bounceScale: 1
    function bounced(y: real): real {
        return y > 1 ? 1 + (y - 1) * bounceScale : y;
    }

    // the spring curve's value at time x (0..1): solve the bezier's x, return its y
    function springAt(x: real): real {
        const c = Motion.springFast;
        let lo = 0, hi = 1;
        for (let i = 0; i < 24; i++) {
            const t = (lo + hi) / 2, u = 1 - t;
            if (3 * u * u * t * c[0] + 3 * u * t * t * c[2] + t * t * t < x)
                lo = t;
            else
                hi = t;
        }
        const t = (lo + hi) / 2, u = 1 - t;
        return 3 * u * u * t * c[1] + 3 * u * t * t * c[3] + t * t * t;
    }
    // when the spring peaks (1 without bounce)
    readonly property real springPeak: {
        let best = -1, at = 1;
        for (let i = 1; i <= 100; i++) {
            const y = springAt(i / 100);
            if (y > best + 1e-6) {
                best = y;
                at = i / 100;
            }
        }
        return at;
    }
    // Before the peak each end runs the spring at its own pace (time warped), timed like the pill's
    // first version: the front end halfway at ~48 ms and at the slot by ~90 ms, the back end
    // halfway at ~115 ms and there by ~200 ms. From the peak on both are exactly on the spring.
    function warp(x: real, b: real, c: real): real {
        return x >= springPeak ? x : springPeak * (1 - Math.pow(1 - Math.pow(x / springPeak, c), b));
    }
    function leadAt(x: real): real {
        return springAt(warp(x, 3.0, 1.2));
    }
    function trailAt(x: real): real {
        return springAt(warp(x, 0.7, 1.0));
    }
    property real shift: 0 // carousel slide offset
    property int pressedId: 0 // workspace whose mark is held down

    // the strip grows and shrinks a slot at a time as workspaces come and go (Hyprland drops an
    // empty one as you leave it); sliding its end keeps the active pill travelling instead of
    // snapping along with the strip's end
    property real stripWidth: count * slot

    Behavior on stripWidth {
        Anim {
            kind: "fast"
        }
    }

    readonly property bool vertical: bar.vertical
    implicitWidth: vertical ? bar.chipHeight : stripWidth
    // slots drawn: the ones a shrinking strip hasn't slid past yet stay until it has
    readonly property int slots: Math.max(count, Math.ceil(stripWidth / Math.max(1, slot) - 0.01))
    implicitHeight: vertical ? stripWidth : bar.chipHeight

    function elsewhere(id: int): bool {
        return away[id] === true;
    }

    // Keep the active workspace on the strip, moving the window as little as possible.
    function follow(animate: bool): void {
        let s = start;
        if (activeId < s)
            s = activeId;
        else if (activeId > s + count - 1)
            s = activeId - count + 1;
        s = Math.max(1, Math.min(s, Math.max(1, activeId)));
        if (s !== start) {
            if (animate) {
                slide.stop();
                slide.from = (s - start) * slot;
                slide.start();
            }
            start = s;
        }
        const idx = activeId - start;
        if (idx === activeIndex && animate)
            return;
        const right = idx > activeIndex;
        activeIndex = idx;
        // from wherever it is now (mid-flight too)
        const l = edgeL, r = edgeR;
        move.stop();
        if (!animate) {
            fromL = toL = idx * slot;
            fromR = toR = (idx + 1) * slot;
            phase = 1;
            return;
        }
        fromL = l;
        fromR = r;
        toL = idx * slot;
        toR = (idx + 1) * slot;
        goingRight = right;
        const over = (springAt(springPeak) - 1) * Math.max(Math.abs(toL - l), Math.abs(toR - r));
        bounceScale = over > room ? room / over : 1;
        phase = 0;
        move.start();
    }

    // Wheel: next / previous workspace without an upper limit, skipping other monitors'.
    function scroll(dir: int): void {
        for (let id = activeId + dir; id >= 1 && id < activeId + 100; id += dir) {
            if (!elsewhere(id)) {
                Wm.focusWorkspace(id, root.output);
                return;
            }
        }
    }

    onActiveIdChanged: follow(true)
    onCountChanged: follow(true)
    onSlotChanged: follow(false)
    Component.onCompleted: follow(false)

    NumberAnimation {
        id: move

        target: root
        property: "phase"
        from: 0
        to: 1
        duration: Motion.slow
    }

    Anim {
        id: slide

        target: root
        property: "shift"
        to: 0
        kind: "fast"
    }

    // occupied capsules (slide with the carousel; cut off at the strip's ends)
    // the strip itself; down a side bar it's turned upright (the numbers turn back, so they read
    // the right way up)
    Item {
        id: strip

        width: root.stripWidth
        height: root.bar.chipHeight
        transformOrigin: Item.TopLeft
        rotation: root.vertical ? 90 : 0
        x: root.vertical ? height : 0

        Item {
            width: parent.width
            height: parent.height
            clip: true

            Item {
                x: root.shift
                width: parent.width
                height: parent.height

                Repeater {
                    model: root.slots

                    Rectangle {
                        id: cap

                        required property int index
                        readonly property int wsId: root.start + index
                        readonly property bool occ: root.occupied[wsId] === true
                        readonly property bool joinL: occ && index > 0 && root.occupied[wsId - 1] === true
                        readonly property bool joinR: occ && index < root.count - 1 && root.occupied[wsId + 1] === true
                        readonly property real r: height / 2

                        x: index * root.slot + (joinL ? 0 : root.inset)
                        y: root.inset
                        width: root.slot - (joinL ? 0 : root.inset) - (joinR ? 0 : root.inset)
                        height: root.slotH - root.inset * 2
                        color: Colors.field
                        opacity: occ ? 1 : 0
                        scale: occ ? 1 : 0.4
                        topLeftRadius: joinL ? 0 : r
                        bottomLeftRadius: joinL ? 0 : r
                        topRightRadius: joinR ? 0 : r
                        bottomRightRadius: joinR ? 0 : r

                        Behavior on opacity {
                            Anim {
                                kind: "effect"
                            }
                        }
                        Behavior on scale {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on x {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on width {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on topLeftRadius {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on bottomLeftRadius {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on topRightRadius {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on bottomRightRadius {
                            Anim {
                                kind: "fast"
                            }
                        }
                    }
                }
            }
        }

        // labels / marks + click targets (cut off at the strip's ends too)
        Item {
            width: parent.width
            height: parent.height
            clip: true

            Item {
                x: root.shift
                width: parent.width
                height: parent.height

                Repeater {
                    model: root.slots

                    Item {
                        id: cell

                        required property int index
                        readonly property int wsId: root.start + index
                        readonly property bool isActive: wsId === root.activeId
                        readonly property bool occ: root.occupied[wsId] === true
                        readonly property bool away: root.elsewhere(wsId)
                        readonly property real press: hit.pressed ? 0.75 : 1

                        x: index * root.slot
                        width: root.slot
                        height: root.slotH

                        // numbers
                        MText {
                            visible: root.style === "numbers"
                            anchors.centerIn: parent
                            optical: true
                            text: cell.wsId
                        rotation: root.vertical ? -90 : 0
                            font.pixelSize: cell.wsId > 99 ? Math.round(root.bar.textFor(root.widgetId, root.bar.textSmall) * 0.85) : root.bar.textFor(root.widgetId, root.bar.textSmall)
                            font.weight: cell.isActive ? Font.Bold : Font.DemiBold
                            color: cell.occ ? Colors.surfaceContent : Colors.surfaceVariantContent
                            // pressed: dims for a moment (a scaled number would blur)
                            opacity: (cell.occ ? 1 : cell.away ? 0.35 : 0.6) * (cell.press < 1 ? 0.55 : 1)

                            Behavior on opacity {
                                Anim {
                                    kind: "effectFast"
                                }
                            }
                        }

                        // dots: fixed-size and scaled around the center so they never shift a sub-pixel
                        Rectangle {
                            visible: root.style === "dots"
                            x: (cell.width - width) / 2
                            y: (cell.height - height) / 2
                            width: Config.bar.workspaces.dotSize
                            height: width
                            radius: width / 2
                            scale: (cell.isActive ? 7 : cell.occ ? 6 : cell.away ? 7 : 5) / 8 * cell.press
                            color: cell.occ ? Colors.surfaceVariantContent : cell.away ? "transparent" : Colors.outline
                            border.width: cell.away ? 1.7 : 0
                            border.color: Colors.outline
                            opacity: cell.occ ? 1 : 0.55

                            Behavior on scale {
                                Anim {
                                    kind: "press"
                                }
                            }
                            Behavior on color {
                                CAnim {}
                            }
                        }

                        // pills: short bars; the active one is the big primary pill drawn above
                        Rectangle {
                            visible: root.style === "pills" && !cell.isActive
                            x: (cell.width - width) / 2
                            y: (cell.height - height) / 2
                            width: Config.bar.workspaces.pillWidth
                            height: Config.bar.workspaces.pillHeight
                            radius: height / 2
                            scale: cell.press
                            color: cell.occ ? Colors.surfaceVariantContent : cell.away ? "transparent" : Colors.outline
                            border.width: cell.away ? 1.5 : 0
                            border.color: Colors.outline
                            opacity: cell.occ ? 1 : 0.55

                            Behavior on scale {
                                Anim {
                                    kind: "press"
                                }
                            }
                        }

                        MouseArea {
                            id: hit

                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Wm.focusWorkspace(cell.wsId, root.output)
                            onPressedChanged: root.pressedId = pressed ? cell.wsId : 0
                        }
                    }
                }
            }
        }

        // active pill (stays put while the carousel slides under it). It may swing `room` past the
        // strip's ends; any further it squashes against that instead of overlapping its neighbours.
        Rectangle {
            id: pill

            property real h: root.style === "pills" ? Config.bar.workspaces.activeHeight : root.slotH - root.inset * 2
            readonly property real startX: Math.max(root.inset - root.room, root.edgeL + root.inset)
            readonly property real endX: Math.min(strip.width - root.inset + root.room, root.edgeR - root.inset)

            x: Math.min(startX, strip.width - root.inset + root.room - h)
            y: (strip.height - h) / 2
            width: Math.max(h, endX - x)
            height: h
            radius: h / 2
            color: Colors.primary

            Behavior on h {
                Anim {
                    kind: "fast"
                }
            }
        }

        // the marks again in the on-pill color, clipped to the pill: wherever the pill is (even halfway
        // across a number while it travels) the part under it is dark and the rest stays as it is
        Item {
            x: pill.x
            y: pill.y
            width: pill.width
            height: pill.height
            clip: true
            visible: root.style !== "pills"

            Item {
                x: root.shift - pill.x
                y: -pill.y
                width: strip.width
                height: strip.height

                Repeater {
                    model: root.slots

                    Item {
                        id: inkCell

                        required property int index
                        readonly property int wsId: root.start + index
                        readonly property bool isActive: wsId === root.activeId
                        readonly property bool occ: root.occupied[wsId] === true
                        readonly property bool away: root.elsewhere(wsId)
                        readonly property real press: root.pressedId === wsId ? 0.75 : 1

                        x: index * root.slot
                        width: root.slot
                        height: root.slotH

                        MText {
                            visible: root.style === "numbers"
                            anchors.centerIn: parent
                            optical: true
                            text: inkCell.wsId
                        rotation: root.vertical ? -90 : 0
                            font.pixelSize: inkCell.wsId > 99 ? Math.round(root.bar.textFor(root.widgetId, root.bar.textSmall) * 0.85) : root.bar.textFor(root.widgetId, root.bar.textSmall)
                            font.weight: inkCell.isActive ? Font.Bold : Font.DemiBold
                            color: Colors.primaryContent
                            opacity: inkCell.press < 1 ? 0.55 : 1

                            Behavior on opacity {
                                Anim {
                                    kind: "effectFast"
                                }
                            }
                        }

                        Rectangle {
                            visible: root.style === "dots"
                            x: (inkCell.width - width) / 2
                            y: (inkCell.height - height) / 2
                            width: Config.bar.workspaces.dotSize
                            height: width
                            radius: width / 2
                            scale: (inkCell.isActive ? 7 : inkCell.occ ? 6 : inkCell.away ? 7 : 5) / 8 * inkCell.press
                            color: Colors.primaryContent

                            Behavior on scale {
                                Anim {
                                    kind: "press"
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        onTapped: root.bar.toggle("overview", root)
    }

    WheelSteps {
        id: wheelSteps
    }

    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        // one workspace per step (a touchpad swipe used to race through all of them)
        onWheel: event => {
            const n = wheelSteps.take(event);
            if (n !== 0)
                root.scroll(n > 0 ? -1 : 1);
        }
    }
}
