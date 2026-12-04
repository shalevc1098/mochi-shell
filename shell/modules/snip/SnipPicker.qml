pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// Picking the area for the screen tools. Every monitor freezes on a still frame of itself and
// dims; drag a rectangle, or click a window to take all of it (a click on the bare desktop takes
// the whole monitor). Escape or a right click cancels. The area is cut out of the still frame,
// so what you saw is what gets read, even a video that kept playing.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win

        required property ShellScreen modelData
        readonly property var monitor: Hyprland.monitorFor(modelData)
        readonly property bool focused: Ui.focusedScreen() === modelData?.name
        readonly property real dpr: modelData?.devicePixelRatio || 1
        readonly property bool ready: shot.hasContent && Snip.picking

        // the selection, in this window's coordinates
        property point from: Qt.point(0, 0)
        property point to: Qt.point(0, 0)
        property bool pressing: false
        property bool dragging: false
        property bool done: false
        readonly property rect dragRect: Qt.rect(Math.min(from.x, to.x), Math.min(from.y, to.y), Math.abs(to.x - from.x), Math.abs(to.y - from.y))
        property rect hover: Qt.rect(0, 0, 0, 0)
        property rect picked: Qt.rect(0, 0, 0, 0)
        readonly property rect sel: done ? picked : dragging ? dragRect : hover
        readonly property bool hasSel: sel.width > 0 && sel.height > 0

        readonly property var modes: ({
                text: ["document_scanner", "Read text"],
                copy: ["content_copy", "Copy text"],
                translate: ["translate", "Translate"],
                search: ["travel_explore", "Search text"],
                lens: ["image_search", "Search image"]
            })

        // the topmost window under a point, from Hyprland's view of this monitor's workspace
        function windowAt(x: real, y: real): rect {
            const mon = monitor;
            if (!mon)
                return Qt.rect(0, 0, 0, 0);
            const gx = x + mon.x, gy = y + mon.y;
            const list = Hyprland.toplevels.values.filter(t => t.workspace === mon.activeWorkspace && t.lastIpcObject?.at);
            list.sort((a, b) => (b.lastIpcObject.floating ? 1 : 0) - (a.lastIpcObject.floating ? 1 : 0) || (a.lastIpcObject.focusHistoryID ?? 0) - (b.lastIpcObject.focusHistoryID ?? 0));
            for (const t of list) {
                const [ax, ay] = t.lastIpcObject.at, [w, h] = t.lastIpcObject.size;
                if (gx >= ax && gx < ax + w && gy >= ay && gy < ay + h) {
                    // kept on this monitor
                    const x0 = Math.max(0, ax - mon.x), y0 = Math.max(0, ay - mon.y);
                    return Qt.rect(x0, y0, Math.min(width, ax - mon.x + w) - x0, Math.min(height, ay - mon.y + h) - y0);
                }
            }
            return Qt.rect(0, 0, 0, 0);
        }

        // cut the area out of the still frame at (at least) twice the logical size: small text
        // reads much better a bit bigger
        function finish(r: rect): void {
            const area = Qt.rect(Math.round(r.x), Math.round(r.y), Math.round(r.width), Math.round(r.height));
            if (area.width < 4 || area.height < 4)
                return;
            picked = area;
            done = true;
            const f = Math.max(2, dpr);
            Qt.callLater(() => cut.grabToImage(result => {
                    if (result.saveToFile(Snip.imagePath))
                        Snip.picked(Snip.imagePath);
                    else
                        Snip.cancel();
                }, Qt.size(Math.round(area.width * f), Math.round(area.height * f))));
        }

        function reset(): void {
            pressing = false;
            dragging = false;
            done = false;
            hover = Qt.rect(0, 0, 0, 0);
        }

        onVisibleChanged: {
            reset();
            if (visible)
                Hyprland.refreshToplevels();
        }

        screen: modelData
        visible: Snip.picking
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "mochi-snip"
        WlrLayershell.keyboardFocus: focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        // the still frame: captured fresh each time picking starts
        ScreencopyView {
            id: shot

            anchors.fill: parent
            captureSource: Snip.picking ? win.modelData : null
            live: false
            visible: win.ready
        }

        // the picked area, drawn exactly over the same pixels of the still frame, for the cut
        ShaderEffectSource {
            id: cut

            x: win.picked.x
            y: win.picked.y
            width: win.picked.width
            height: win.picked.height
            sourceItem: shot
            sourceRect: win.picked
            visible: win.done
            smooth: true
        }

        // the selection as drawn: glides from window to window, follows a drag at once
        Item {
            id: view

            x: win.sel.x
            y: win.sel.y
            width: win.sel.width
            height: win.sel.height

            Behavior on x {
                enabled: !win.dragging && !win.done
                Anim {
                    kind: "fast"
                }
            }
            Behavior on y {
                enabled: !win.dragging && !win.done
                Anim {
                    kind: "fast"
                }
            }
            Behavior on width {
                enabled: !win.dragging && !win.done
                Anim {
                    kind: "fast"
                }
            }
            Behavior on height {
                enabled: !win.dragging && !win.done
                Anim {
                    kind: "fast"
                }
            }
        }

        // dim everywhere but the selection
        Item {
            readonly property color tint: Colors.alpha(Colors.scrim, 0.45)
            readonly property bool hole: win.hasSel && view.width > 0.5 && view.height > 0.5

            anchors.fill: parent
            visible: win.ready
            opacity: win.ready ? 1 : 0

            Behavior on opacity {
                Anim {
                    kind: "effectFast"
                }
            }

            Rectangle {
                width: parent.width
                height: parent.hole ? view.y : parent.height
                color: parent.tint
            }
            Rectangle {
                visible: parent.hole
                y: view.y
                width: view.x
                height: view.height
                color: parent.tint
            }
            Rectangle {
                visible: parent.hole
                x: view.x + view.width
                y: view.y
                width: parent.width - x
                height: view.height
                color: parent.tint
            }
            Rectangle {
                visible: parent.hole
                y: view.y + view.height
                width: parent.width
                height: parent.height - y
                color: parent.tint
            }
        }

        // the selection's edge and its size
        Rectangle {
            visible: win.ready && win.hasSel
            x: view.x - 1
            y: view.y - 1
            width: view.width + 2
            height: view.height + 2
            radius: 3
            color: "transparent"
            border.width: 2
            border.color: Colors.primary
        }

        Rectangle {
            readonly property bool below: view.y + view.height + 40 < win.height

            visible: win.ready && win.hasSel && view.width > 40 && !win.done
            x: Style.clamp(view.x + view.width / 2 - width / 2, 8, win.width - width - 8)
            y: below ? view.y + view.height + 8 : view.y - height - 8
            width: sizeText.implicitWidth + Style.gapMd * 2
            height: 26
            radius: 13
            color: Colors.primary

            MText {
                id: sizeText

                anchors.centerIn: parent
                // the monitor's real pixels: Qt draws these windows at 2x on a 1.5x monitor, so its
                // pixel ratio doubled the numbers
                text: `${Math.round(view.width * (win.monitor?.scale || win.dpr))} × ${Math.round(view.height * (win.monitor?.scale || win.dpr))}`
                color: Colors.primaryContent
                font.pixelSize: Style.textXs
                font.weight: Font.DemiBold
                font.features: ({
                        "tnum": 1
                    })
            }
        }

        // what to do, on the focused monitor
        Rectangle {
            id: hint

            readonly property var mode: win.modes[Snip.mode] ?? win.modes.text

            visible: win.focused && win.ready && !win.dragging && !win.done
            anchors.horizontalCenter: parent.horizontalCenter
            y: win.ready ? 24 : -height
            width: hintRow.implicitWidth + Style.gapLg * 2
            height: 48
            radius: 24
            color: Colors.surfaceContainerHigh
            border.width: Colors.lineWidth
            border.color: Colors.line

            Behavior on y {
                Anim {
                    kind: "spatial"
                }
            }

            Row {
                id: hintRow

                anchors.centerIn: parent
                spacing: Style.gapMd

                IconLabel {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: hint.mode[0]
                    iconSize: 22
                    iconFill: 1
                    iconColor: Colors.primary
                    text: hint.mode[1]
                    font.weight: Font.DemiBold
                }
                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Drag an area or click a window · Esc to cancel"
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                }
            }
        }

        FocusScope {
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: Snip.cancel()

            MouseArea {
                anchors.fill: parent
                enabled: win.ready && !win.done
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.CrossCursor

                onPressed: m => {
                    if (m.button === Qt.RightButton) {
                        Snip.cancel();
                        return;
                    }
                    win.from = Qt.point(m.x, m.y);
                    win.to = win.from;
                    win.pressing = true;
                }
                onPositionChanged: m => {
                    const x = Style.clamp(m.x, 0, win.width), y = Style.clamp(m.y, 0, win.height);
                    if (win.pressing) {
                        win.to = Qt.point(x, y);
                        if (!win.dragging && Math.hypot(x - win.from.x, y - win.from.y) > 4)
                            win.dragging = true;
                    } else {
                        win.hover = win.windowAt(x, y);
                    }
                }
                onReleased: m => {
                    if (m.button !== Qt.LeftButton || !win.pressing)
                        return;
                    win.pressing = false;
                    if (win.dragging) {
                        win.dragging = false;
                        win.finish(win.dragRect);
                    } else {
                        const w = win.windowAt(m.x, m.y);
                        win.finish(w.width > 0 ? w : Qt.rect(0, 0, win.width, win.height));
                    }
                }
            }
        }
    }
}
