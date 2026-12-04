pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Settings > Displays: drag the monitors to arrange them, pick one to set its resolution,
// refresh rate, scale, rotation and VRR. Every change applies right away; a popup then asks to
// keep it, or it goes back in 15 s (Displays + modules/displays/ConfirmDisplays).
Column {
    id: root

    property string selected: Displays.monitors[0]?.name ?? ""
    property bool copyMenu: false
    property point copyMenuAt: Qt.point(0, 0) // under the button, in the menu layer's coordinates
    property bool copied: false
    // the formats "Copy config" offers; the one matching this setup is marked
    readonly property var formats: [
        {
            id: "nix",
            icon: "ac_unit",
            label: "Nix",
            note: "home-manager monitor entries",
            text: () => Displays.nixConfig()
        },
        {
            id: "lua",
            icon: "code",
            label: "Lua",
            note: "hl.monitor() lines for hyprland.lua",
            text: () => Displays.luaConfig()
        },
        {
            id: "conf",
            icon: "description",
            label: "hyprland.conf",
            note: "monitor = ... lines",
            text: () => Displays.confConfig()
        }
    ]
    readonly property var monitor: Displays.byName(selected)
    readonly property var entry: Displays.draft[selected] ?? null

    spacing: Style.gapLg

    Component.onCompleted: Displays.refresh()

    Section {
        width: parent.width
        title: "Arrangement"
        icon: "monitor"

        // the monitors at their desktop positions. A dragged one always sits where it would land:
        // touching another and sliding along its edges, held for a moment where it lines up (edges,
        // centers), else on the grid (shown while dragging)
        Item {
            id: canvas

            readonly property real step: 160 // grid, in desktop pixels
            property string dragging: ""
            readonly property real magnet: 12 // canvas pixels: this close, a lined-up spot grabs the monitor
            readonly property real release: 32 // ...and holds it until pulled this far past

            // the lined-up spots for one axis: the other monitors' edges and centers, and touching them
            function spots(name: string, horizontal: bool): var {
                const me = rects[name], out = [];
                for (const n of names) {
                    if (n === name)
                        continue;
                    const o = rects[n];
                    if (horizontal)
                        out.push(o.x, o.x + o.w - me.w, o.x + (o.w - me.w) / 2, o.x + o.w, o.x - me.w);
                    else
                        out.push(o.y, o.y + o.h - me.h, o.y + (o.h - me.h) / 2, o.y + o.h, o.y - me.h);
                }
                return out;
            }

            // magnet for one axis. `held`: the spot it's stuck to (or null), `last`: the previous raw
            // position. Catches a spot when close to it or when it was jumped over (a fast drag),
            // and lets go once pulled `release` past it. Returns { at, held }.
            function stick(raw: real, last: real, held: var, spotList: var): var {
                if (held !== null && Math.abs(raw - held) * k < release)
                    return {
                        at: held,
                        held
                    };
                let best = null;
                for (const t of spotList) {
                    const close = Math.abs(raw - t) * k < magnet;
                    const crossed = held === null && (last - t) * (raw - t) < 0 && Math.abs(raw - t) * k < release;
                    if ((close || crossed) && t !== held && (best === null || Math.abs(raw - t) < Math.abs(raw - best)))
                        best = t;
                }
                return best !== null ? {
                    at: best,
                    held: best
                } : {
                    at: raw,
                    held: null
                };
            }

            readonly property var names: Object.keys(Displays.draft).filter(n => !Displays.draft[n].disabled)
            readonly property var rects: {
                const out = {};
                for (const n of names) {
                    const e = Displays.draft[n], size = Displays.logical(e);
                    out[n] = {
                        x: e.x,
                        y: e.y,
                        w: size.w,
                        h: size.h
                    };
                }
                return out;
            }
            // the map fits everything, the dragged monitor where it is right now included, so it
            // never slides out of view (it zooms out smoothly instead)
            property string liveName: ""
            property real liveX: 0
            property real liveY: 0
            readonly property var bounds: {
                let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
                for (const n of names) {
                    const r = rects[n];
                    if (!r)
                        continue; // a monitor that just went away
                    const x = n === liveName ? liveX : r.x, y = n === liveName ? liveY : r.y;
                    x0 = Math.min(x0, x);
                    y0 = Math.min(y0, y);
                    x1 = Math.max(x1, x + r.w);
                    y1 = Math.max(y1, y + r.h);
                }
                return names.length ? {
                    x0,
                    y0,
                    x1,
                    y1
                } : {
                    x0: 0,
                    y0: 0,
                    x1: 1,
                    y1: 1
                };
            }
            readonly property real spanW: Math.max(1, bounds.x1 - bounds.x0)
            readonly property real spanH: Math.max(1, bounds.y1 - bounds.y0)
            readonly property real k: Math.min((width - 40) / spanW, (height - 40) / spanH)
            // where desktop 0,0 is on the map
            readonly property real ox: (width - spanW * k) / 2 - bounds.x0 * k
            readonly property real oy: (height - spanH * k) / 2 - bounds.y0 * k

            // where a monitor dropped at (x, y) lands: touching the nearest side of another one,
            // its edges lined up when they're close
            function landing(name: string, x: real, y: real): var {
                const me = rects[name];
                let best = null;
                for (const n of names) {
                    if (n === name)
                        continue;
                    const o = rects[n];
                    const near = (v, targets) => targets.reduce((a, t) => Math.abs(t - v) < Math.abs(a - v) ? t : a, v);
                    // lined up with the other's edges or centered on it when close, else on the
                    // grid counted from its edge (still touching it)
                    const ys = [o.y, o.y + o.h - me.h, Math.round(o.y + (o.h - me.h) / 2)];
                    const xs = [o.x, o.x + o.w - me.w, Math.round(o.x + (o.w - me.w) / 2)];
                    const gridY = v => o.y + Math.round((v - o.y) / step) * step;
                    const gridX = v => o.x + Math.round((v - o.x) / step) * step;
                    const yAlign = Math.abs(near(y, ys) - y) < 160 ? near(y, ys) : Math.max(o.y - me.h + step, Math.min(o.y + o.h - step, gridY(y)));
                    const xAlign = Math.abs(near(x, xs) - x) < 160 ? near(x, xs) : Math.max(o.x - me.w + step, Math.min(o.x + o.w - step, gridX(x)));
                    // the side it's on: whichever way its center is further out from the other's
                    // center (relative to their sizes), so dragging sideways past the other one's
                    // middle moves it to the far side instead of under it
                    const dx = (x + me.w / 2 - (o.x + o.w / 2)) / (o.w + me.w);
                    const dy = (y + me.h / 2 - (o.y + o.h / 2)) / (o.h + me.h);
                    const c = Math.abs(dx) >= Math.abs(dy) ? (dx >= 0 ? [o.x + o.w, yAlign] : [o.x - me.w, yAlign]) : (dy >= 0 ? [xAlign, o.y + o.h] : [xAlign, o.y - me.h]);
                    const d = Math.hypot(c[0] - x, c[1] - y);
                    if (!best || d < best.d)
                        best = {
                            x: Math.round(c[0]),
                            y: Math.round(c[1]),
                            d
                        };
                }
                return best ?? {
                    x: 0,
                    y: 0
                };
            }

            width: parent.width
            height: 300
            // a monitor dragged past the edge is cut there (the map fits itself again on release)
            clip: true

            Rectangle {
                anchors.fill: parent
                radius: Style.radiusLg
                color: Colors.alpha(Colors.surfaceContainerLowest, 0.6)
                border.width: 1
                border.color: Colors.outlineVariant
            }

            // the grid, while dragging
            Item {
                id: gridLines

                readonly property real ox: canvas.ox
                readonly property real oy: canvas.oy
                readonly property real cell: canvas.step * canvas.k

                anchors.fill: parent
                anchors.margins: 1
                clip: true
                opacity: canvas.dragging ? 1 : 0

                Behavior on opacity {
                    Anim {
                        kind: "effect"
                    }
                }

                Repeater {
                    model: gridLines.cell > 4 ? Math.max(0, Math.ceil(canvas.width / gridLines.cell) + 2) : 0

                    Rectangle {
                        required property int index

                        x: (gridLines.ox % gridLines.cell + gridLines.cell) % gridLines.cell + (index - 1) * gridLines.cell
                        width: 1
                        height: gridLines.height
                        color: Colors.alpha(Colors.outlineVariant, 0.55)
                    }
                }
                Repeater {
                    model: gridLines.cell > 4 ? Math.max(0, Math.ceil(canvas.height / gridLines.cell) + 2) : 0

                    Rectangle {
                        required property int index

                        y: (gridLines.oy % gridLines.cell + gridLines.cell) % gridLines.cell + (index - 1) * gridLines.cell
                        width: gridLines.width
                        height: 1
                        color: Colors.alpha(Colors.outlineVariant, 0.55)
                    }
                }
            }

            Repeater {
                model: canvas.names

                Rectangle {
                    id: screenRect

                    required property string modelData
                    // a monitor that just went away has no rect for a moment
                    readonly property var r: canvas.rects[modelData] ?? ({
                            x: 0,
                            y: 0,
                            w: 0,
                            h: 0
                        })
                    readonly property bool picked: root.selected === modelData

                    // while dragging: where the magnets put it
                    property real dragX: 0
                    property real dragY: 0

                    x: canvas.ox + (drag.active ? dragX : r.x) * canvas.k
                    y: canvas.oy + (drag.active ? dragY : r.y) * canvas.k
                    width: r.w * canvas.k - 4
                    height: r.h * canvas.k - 4
                    radius: Style.radiusMd
                    color: picked ? Colors.primaryContainer : Colors.surfaceContainerHigh
                    border.width: picked ? 2 : 1
                    border.color: picked ? Colors.primary : Colors.outlineVariant
                    z: drag.active ? 2 : 1

                    Behavior on x {
                        Anim {
                            kind: drag.active ? "effectFast" : "fast"
                        }
                    }
                    Behavior on y {
                        Anim {
                            kind: drag.active ? "effectFast" : "fast"
                        }
                    }

                    Column {
                        anchors.centerIn: parent

                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: screenRect.modelData
                            color: screenRect.picked ? Colors.primaryContainerContent : Colors.surfaceContent
                            font.pixelSize: Style.textLg
                            font.weight: Font.DemiBold
                        }
                        MText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (Displays.draft[screenRect.modelData]?.mode ?? "").replace(/\.\d+Hz$/, " Hz").replace("@", " · ").replace("x", "×")
                            color: screenRect.picked ? Colors.primaryContainerContent : Colors.surfaceVariantContent
                            font.pixelSize: Style.textXs
                        }
                    }

                    TapHandler {
                        onTapped: root.selected = screenRect.modelData
                    }
                    DragHandler {
                        id: drag

                        property real startX: 0
                        property real startY: 0
                        property real startK: 1
                        property real lastX: 0
                        property real lastY: 0
                        property var heldX: null
                        property var heldY: null

                        target: null
                        enabled: canvas.names.length > 1
                        onActiveChanged: {
                            root.selected = screenRect.modelData;
                            if (active) {
                                startX = screenRect.r.x;
                                startY = screenRect.r.y;
                                startK = canvas.k;
                                lastX = startX;
                                lastY = startY;
                                // it starts lined up where it is
                                heldX = startX;
                                heldY = startY;
                                screenRect.dragX = startX;
                                screenRect.dragY = startY;
                                canvas.dragging = screenRect.modelData;
                            } else {
                                canvas.dragging = "";
                                canvas.liveName = "";
                                Displays.set(screenRect.modelData, {
                                    x: screenRect.dragX,
                                    y: screenRect.dragY
                                });
                            }
                        }
                        onTranslationChanged: if (active) {
                            const rawX = startX + translation.x / startK, rawY = startY + translation.y / startK;
                            const sx = canvas.stick(rawX, lastX, heldX, canvas.spots(screenRect.modelData, true));
                            const sy = canvas.stick(rawY, lastY, heldY, canvas.spots(screenRect.modelData, false));
                            heldX = sx.held;
                            heldY = sy.held;
                            lastX = rawX;
                            lastY = rawY;
                            // then onto a real spot: touching another one (sliding along its edges)
                            const p = canvas.landing(screenRect.modelData, sx.at, sy.at);
                            screenRect.dragX = p.x;
                            screenRect.dragY = p.y;
                            canvas.liveName = screenRect.modelData;
                            canvas.liveX = p.x;
                            canvas.liveY = p.y;
                        }
                    }
                }
            }
        }

        Flow {
            width: parent.width
            topPadding: Style.gapMd
            spacing: Style.gapSm

            MButton {
                text: "Identify"
                icon: "badge"
                variant: "tonal"
                onClicked: Displays.identify()
            }
            MButton {
                id: copyButton

                text: root.copied ? "Copied" : "Copy config"
                icon: root.copied ? "check" : "content_copy"
                variant: "tonal"
                onClicked: {
                    root.copyMenuAt = copyButton.mapToItem(overlay, 0, copyButton.height + Style.gapXs);
                    root.copyMenu = !root.copyMenu;
                }
            }
        }
    }

    Section {
        visible: root.monitor !== null && root.entry !== null
        width: parent.width
        title: root.monitor ? `${root.monitor.name} · ${[root.monitor.make, root.monitor.model].filter(x => x).join(" ")}` : ""
        icon: "desktop_windows"

        SettingRow {
            label: "Use this display"
            description: Object.keys(Displays.draft).filter(n => !Displays.draft[n].disabled).length <= 1 && !(root.entry?.disabled ?? true) ? "The only one on, so it stays on" : ""

            MSwitch {
                checked: !(root.entry?.disabled ?? false)
                enabled: (root.entry?.disabled ?? false) || Object.keys(Displays.draft).filter(n => !Displays.draft[n].disabled).length > 1
                onToggled: Displays.set(root.selected, {
                    disabled: !(root.entry?.disabled ?? false)
                })
            }
        }

        // resolution: each size once, biggest first
        SettingRow {
            visible: !(root.entry?.disabled ?? true)
            label: "Resolution"
            wide: true

            Flow {
                id: sizesFlow

                readonly property var current: Displays.parseMode(root.entry?.mode ?? "")
                readonly property var sizes: {
                    const seen = {}, out = [];
                    for (const m of root.monitor?.modes ?? []) {
                        const k = `${m.w}x${m.h}`;
                        if (!seen[k]) {
                            seen[k] = true;
                            out.push(m);
                        }
                    }
                    return out.sort((a, b) => b.w * b.h - a.w * a.h);
                }

                width: parent.width
                spacing: Style.gapXs

                Repeater {
                    model: sizesFlow.sizes

                    MButton {
                        required property var modelData
                        readonly property bool on: sizesFlow.current !== null && sizesFlow.current.w === modelData.w && sizesFlow.current.h === modelData.h

                        text: `${modelData.w}×${modelData.h}`
                        variant: on ? "filled" : "outlined"
                        buttonHeight: 30
                        onClicked: {
                            // keep the refresh rate as close as this size allows
                            const hz = sizesFlow.current?.hz ?? 60;
                            const same = (root.monitor?.modes ?? []).filter(m => m.w === modelData.w && m.h === modelData.h);
                            const best = same.sort((a, b) => Math.abs(a.hz - hz) - Math.abs(b.hz - hz))[0];
                            Displays.set(root.selected, {
                                mode: best.text
                            });
                        }
                    }
                }
            }
        }

        SettingRow {
            visible: !(root.entry?.disabled ?? true)
            label: "Refresh rate"
            wide: true

            Flow {
                id: ratesFlow

                readonly property var current: Displays.parseMode(root.entry?.mode ?? "")
                readonly property var rates: {
                    const seen = {}, out = [];
                    for (const m of root.monitor?.modes ?? []) {
                        if (!current || m.w !== current.w || m.h !== current.h)
                            continue;
                        const k = m.hz.toFixed(2);
                        if (!seen[k]) {
                            seen[k] = true;
                            out.push(m);
                        }
                    }
                    return out.sort((a, b) => b.hz - a.hz);
                }

                width: parent.width
                spacing: Style.gapXs

                Repeater {
                    model: ratesFlow.rates

                    MButton {
                        required property var modelData

                        text: `${+modelData.hz.toFixed(2)} Hz`
                        variant: root.entry?.mode === modelData.text ? "filled" : "outlined"
                        buttonHeight: 30
                        onClicked: Displays.set(root.selected, {
                            mode: modelData.text
                        })
                    }
                }
            }
        }

        SettingRow {
            visible: !(root.entry?.disabled ?? true)
            label: "Scale"
            description: root.entry ? `Desktop size ${Displays.logical(root.entry).w}×${Displays.logical(root.entry).h}` : ""
            wide: true

            Flow {
                width: parent.width
                spacing: Style.gapXs

                Repeater {
                    model: Displays.scalesFor(root.entry?.mode ?? "")

                    MButton {
                        required property real modelData

                        text: `${Math.round(modelData * 100)}%`
                        variant: Math.abs((root.entry?.scale ?? 1) - modelData) < 0.001 ? "filled" : "outlined"
                        buttonHeight: 30
                        onClicked: Displays.set(root.selected, {
                            scale: modelData
                        })
                    }
                }
            }
        }

        SettingRow {
            visible: !(root.entry?.disabled ?? true)
            label: "Rotation"

            Choice {
                value: root.entry?.transform ?? 0
                options: [
                    {
                        value: 0,
                        label: "Normal"
                    },
                    {
                        value: 1,
                        label: "90°"
                    },
                    {
                        value: 2,
                        label: "180°"
                    },
                    {
                        value: 3,
                        label: "270°"
                    }
                ]
                onPicked: v => Displays.set(root.selected, {
                    transform: v
                })
            }
        }

        SettingRow {
            visible: !(root.entry?.disabled ?? true)
            label: "Variable refresh rate"
            // Hyprland's Lua config applies a monitor rule's VRR only at a later mode change (with
            // the rule before's value), so it can't be switched live; it does apply at startup
            description: Hypr.lua ? "Smoother games and video with FreeSync / G-Sync. Hyprland only picks this up when it starts, so keep it (below) or copy it into your config" : "Smoother games and video on monitors with FreeSync / G-Sync"

            Choice {
                value: root.entry?.vrr ?? 0
                options: [
                    {
                        value: 0,
                        label: "Off"
                    },
                    {
                        value: 1,
                        label: "On"
                    },
                    {
                        value: 2,
                        label: "Fullscreen"
                    }
                ]
                onPicked: v => Displays.set(root.selected, {
                    vrr: v
                })
            }
        }
    }

    Section {
        width: parent.width
        title: "After restarts"
        icon: "restart_alt"

        SettingRow {
            label: "Keep after restarts"
            description: "Hyprland forgets changes made while it runs when its config reloads; this re-applies the kept ones every time. Off: your Hyprland / Nix config decides, and \"Copy config\" gives you the lines for it."
            keys: ["displays.keep"]

            MSwitch {
                checked: Config.displays.keep
                onToggled: {
                    Config.displays.keep = !Config.displays.keep;
                    if (Config.displays.keep)
                        Displays.save();
                }
            }
        }
    }

    // "Copy config" menu, over everything on the page; a click anywhere else closes it
    Item {
        id: overlay

        width: 1
        height: 1
        z: 10

        Timer {
            id: copiedTimer

            interval: 1600
            onTriggered: root.copied = false
        }

        MouseArea {
            visible: root.copyMenu
            x: -overlay.x
            y: -overlay.y
            width: root.width
            height: root.height
            onClicked: root.copyMenu = false
        }

        // a menu floats over the page: without a shadow it blended into the cards under it
        Shadow {
            target: menu
            cutout: false // the menu is opaque: nothing shows through it
            visible: Config.appearance.shadows && menu.visible
            radius: menu.radius
            blur: 28
            offsetY: 8
            strength: 0.6 // the page is dark already: a faint shadow didn't show at all
            scale: menu.scale
            transformOrigin: Item.Top
        }

        Rectangle {
            id: menu

            x: root.copyMenuAt.x
            y: root.copyMenuAt.y
            width: 300
            height: items.implicitHeight + Style.gapSm * 2
            radius: Style.radiusLg
            color: Colors.surfaceContainerHighest
            border.width: Colors.lineWidth
            border.color: Colors.line
            transformOrigin: Item.Top
            opacity: root.copyMenu ? 1 : 0
            scale: root.copyMenu ? 1 : 0.9
            visible: opacity > 0.01

            Behavior on opacity {
                Anim {
                    kind: "effectFast"
                }
            }
            Behavior on scale {
                Anim {
                    kind: root.copyMenu ? "fast" : "exit"
                }
            }

            Column {
                id: items

                x: Style.gapSm
                y: Style.gapSm
                width: parent.width - Style.gapSm * 2

                Repeater {
                    model: root.formats

                    Rectangle {
                        id: option

                        required property var modelData
                        readonly property bool mine: Displays.configKind === modelData.id

                        width: items.width
                        height: 52
                        radius: Style.radiusMd
                        color: "transparent"

                        Icon {
                            id: optionIcon

                            x: Style.gapMd
                            anchors.verticalCenter: parent.verticalCenter
                            icon: option.modelData.icon
                            size: 22
                            color: Colors.primary
                        }
                        Column {
                            anchors.left: optionIcon.right
                            anchors.leftMargin: Style.gapMd
                            anchors.right: parent.right
                            anchors.rightMargin: Style.gapMd
                            anchors.verticalCenter: parent.verticalCenter

                            Row {
                                spacing: Style.gapSm

                                MText {
                                    text: option.modelData.label
                                    font.weight: Font.Medium
                                }
                                Rectangle {
                                    visible: option.mine
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: mineText.implicitWidth + 12
                                    height: 18
                                    radius: 9
                                    color: Colors.primaryContainer

                                    MText {
                                        id: mineText

                                        anchors.centerIn: parent
                                        optical: true
                                        text: "Your setup"
                                        color: Colors.primaryContainerContent
                                        font.pixelSize: Style.textXs
                                        font.weight: Font.DemiBold
                                    }
                                }
                            }
                            MText {
                                width: parent.width
                                text: option.modelData.note
                                color: Colors.surfaceVariantContent
                                font.pixelSize: Style.textXs
                            }
                        }

                        StateLayer {
                            onClicked: {
                                Quickshell.clipboardText = option.modelData.text();
                                root.copyMenu = false;
                                root.copied = true;
                                copiedTimer.restart();
                            }
                        }
                    }
                }
            }
        }
    }
}
