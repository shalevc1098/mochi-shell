pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// One widget in the arranging overlay. Its center sits at (x, y) as fractions of the desktop
// area, so layouts survive resolution changes. Drag to move (snaps to the other widgets' edges and
// centers, the screen's center lines, else the grid), scroll to resize, buttons to remove or
// switch a clock's style.
Item {
    id: frame

    required property var modelData
    required property Item area
    readonly property var widget: modelData
    readonly property bool editing: Desktop.editing
    readonly property real sc: Math.max(0.3, Math.min(4, widget.scale ?? 1))
    // text-only widgets get a soft shadow so they read on any wallpaper
    readonly property bool frameless: Desktop.frameless(widget)

    property real dragX: 0
    property real dragY: 0
    property bool dragging: false
    readonly property real cx: dragging ? dragX : widget.x * area.width
    readonly property real cy: dragging ? dragY : widget.y * area.height

    // Lines to line up with on one axis: the screen's center and every other widget's two edges
    // and center (as drawn, so scaled).
    function lines(horizontal: bool): var {
        const out = [horizontal ? area.width / 2 : area.height / 2];
        for (const f of parent.children) {
            if (f === frame || f.widget === undefined || !f.visible)
                continue;
            const c = horizontal ? f.cx : f.cy;
            const half = (horizontal ? f.width : f.height) * f.sc / 2;
            out.push(c - half, c, c + half);
        }
        return out;
    }

    // Snap a center coordinate: if this widget's edge or center comes near one of `lines`, line it
    // up (returns the line, for the guide); otherwise round to the grid (guide -1).
    function snap(v: real, half: real, lines: var): var {
        let best = null;
        for (const line of lines)
            for (const off of [-half, 0, half]) {
                const d = Math.abs(v + off - line);
                if (d < 12 && (!best || d < best.d))
                    best = {
                        d,
                        v: line - off,
                        line
                    };
            }
        if (best)
            return [best.v, best.line];
        const g = Math.max(1, Config.desktop.grid);
        return [Math.round(v / g) * g, -1];
    }

    width: body.implicitWidth
    height: body.implicitHeight
    x: cx - width / 2
    y: cy - height / 2
    scale: sc
    visible: body.shown
    z: dragging ? 10 : 0

    Behavior on scale {
        Anim {
            kind: "fast"
        }
    }

    WidgetView {
        id: body

        widget: frame.widget
        editing: frame.editing
        enabled: !frame.editing
        layer.enabled: frame.frameless
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.5)
            shadowBlur: 0.8
            shadowVerticalOffset: 3
            autoPaddingEnabled: true
        }
    }

    // --- arranging ---
    Rectangle {
        visible: frame.editing
        anchors.fill: parent
        anchors.margins: -10 / frame.sc
        radius: Style.radiusXl / frame.sc
        color: Colors.alpha(Colors.primary, drag.active ? 0.14 : hover.hovered ? 0.08 : 0.04)
        border.width: 2 / frame.sc
        border.color: Colors.alpha(Colors.primary, drag.active || hover.hovered ? 0.9 : 0.45)
    }

    HoverHandler {
        id: hover

        enabled: frame.editing
        cursorShape: Qt.SizeAllCursor
    }

    DragHandler {
        id: drag

        enabled: frame.editing
        target: null
        property real startX: 0
        property real startY: 0

        onActiveChanged: {
            if (active) {
                startX = frame.cx;
                startY = frame.cy;
                frame.dragX = startX;
                frame.dragY = startY;
                frame.dragging = true;
            } else {
                Desktop.update(frame.widget.id, {
                    x: frame.dragX / frame.area.width,
                    y: frame.dragY / frame.area.height
                });
                frame.dragging = false;
                frame.area.guideX = -1;
                frame.area.guideY = -1;
            }
        }
        onTranslationChanged: {
            const [x, gx] = frame.snap(startX + translation.x, frame.width * frame.sc / 2, frame.lines(true));
            const [y, gy] = frame.snap(startY + translation.y, frame.height * frame.sc / 2, frame.lines(false));
            frame.dragX = x;
            frame.dragY = y;
            frame.area.guideX = gx;
            frame.area.guideY = gy;
        }
    }

    WheelSteps {
        id: wheelSteps
    }

    WheelHandler {
        enabled: frame.editing
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const n = wheelSteps.take(event);
            if (n !== 0)
                Desktop.update(frame.widget.id, {
                    scale: Math.round(Math.max(0.3, Math.min(4, frame.sc + n * 0.05)) * 100) / 100
                });
        }
    }

    // buttons stay the same size whatever the widget's scale
    Row {
        visible: frame.editing
        anchors.right: parent.right
        anchors.bottom: parent.top
        anchors.bottomMargin: 14 / frame.sc
        scale: 1 / frame.sc
        transformOrigin: Item.BottomRight
        spacing: Style.gapXs

        IconButton {
            visible: frame.widget.type === "clock"
            size: 34
            icon: "style"
            variant: "filled"
            onClicked: Desktop.nextClockStyle(frame.widget)
        }
        IconButton {
            size: 34
            icon: "close"
            variant: "filled"
            onClicked: Desktop.remove(frame.widget.id)
        }
    }
}
