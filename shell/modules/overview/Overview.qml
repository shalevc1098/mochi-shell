pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components

// Window overview for this monitor. Every workspace slot is a card (empty ones too, so you can
// drop onto them) with live previews laid out like the real thing.
//  - click a window: jump to it          - drag a window onto another card: move it there
//  - drag a window onto another window in the same workspace: swap their places
//  - middle click / x on a window: close  - click a card: switch to that workspace
// Previews are snapshots refreshed twice a second rather than a live stream: asking for a frame of
// a window that just closed kills the Wayland connection, and a live stream at a high refresh
// rate asks constantly. A capture also ends whenever its window changes size (moves, swaps), so a
// stopped preview restarts itself, and a preview is detached before mochi closes or moves its
// window.
Popout {
    id: root

    readonly property var monitor: Hyprland.monitors.values.find(m => m.name === screenName) ?? null
    readonly property string wall: Wall.forScreen(screenName)
    // the monitor reports 0 x 0 (scale 0) until Hyprland describes it: fall back until then
    // Hyprland reports the mode size before rotation: a portrait monitor (transform 1 / 3 / 5 / 7)
    // swaps them, or its cards came out landscape with windows squashed
    readonly property bool turned: (monitor?.lastIpcObject?.transform ?? 0) % 2 === 1
    readonly property real rawW: monitor && monitor.width > 0 && monitor.scale > 0 ? monitor.width / monitor.scale : 1920
    readonly property real rawH: monitor && monitor.height > 0 && monitor.scale > 0 ? monitor.height / monitor.scale : 1080
    readonly property real monW: turned ? rawH : rawW
    readonly property real monH: turned ? rawW : rawH
    readonly property var byId: {
        const m = {};
        for (const ws of Hyprland.workspaces.values)
            m[ws.id] = ws;
        return m;
    }
    // this monitor's workspaces plus empty slots up to the bar's minimum, skipping ids that
    // live on another monitor
    readonly property var slots: {
        const ids = new Set();
        let top = Math.max(1, Config.bar.workspaces.shown);
        for (const ws of Hyprland.workspaces.values)
            if (ws.id > 0 && ws.monitor === monitor) {
                ids.add(ws.id);
                top = Math.max(top, ws.id);
            }
        top = Math.min(top, Math.max(Config.bar.workspaces.max, 1) + (monitor?.activeWorkspace?.id ?? 0));
        for (let i = 1; i <= top; i++) {
            const ws = byId[i];
            if (!ws || !ws.monitor || ws.monitor === monitor)
                ids.add(i);
        }
        return [...ids].sort((a, b) => a - b);
    }
    readonly property int count: slots.length
    readonly property int columns: count <= 3 ? count : count <= 6 ? 3 : count <= 8 ? 4 : 5
    readonly property int rows: Math.ceil(count / columns)
    readonly property real pad: Style.gapLg
    readonly property real gap: Style.gapMd
    readonly property real labelH: 26
    // as big as fits: width-limited or height-limited, whichever is tighter
    readonly property real cardW: Math.min(800, (width * 0.94 - pad * 2 - (columns - 1) * gap) / columns, ((height * 0.9 - pad * 2 - 44 - rows * (labelH + gap)) / rows) * monW / monH)
    readonly property real cardH: cardW * monH / monW
    readonly property real inset: 6

    // drag state
    property var dragging: null // the HyprlandToplevel being dragged
    property real dragW: 0
    property real dragH: 0
    property int hoverSlot: -1
    property var hoverWindow: null // window under the pointer while dragging (same workspace swap)
    property var cards: ({})
    // last picture of every window (address -> grab result), so a preview never goes blank: shown
    // while a capture restarts, and handed to the new card when a window changes workspace
    property var frameCache: ({})
    property int layoutEpoch: 0 // bumped on every layout change; previews recapture at once

    function remember(address: string, result: var): void {
        // only windows that still exist: closed ones' pictures piled up for the whole session
        const alive = {};
        for (const t of Hyprland.toplevels.values)
            alive[Hypr.addressOf(t)] = true;
        const c = {};
        for (const a in frameCache)
            if (alive[a])
                c[a] = frameCache[a];
        c[address] = result;
        frameCache = c;
    }
    property var windowItems: [] // live window preview items, for hit testing

    function windowAt(p: point, except: var): var {
        for (const w of windowItems) {
            if (!w || w.modelData === except)
                continue;
            const q = w.mapFromItem(ghost.parent, p.x, p.y);
            if (q.x >= 0 && q.y >= 0 && q.x <= w.width && q.y <= w.height)
                return w.modelData;
        }
        return null;
    }

    name: "overview"
    align: "middle"
    scrim: true
    contentWidth: columns * cardW + (columns - 1) * gap + pad * 2
    contentHeight: pad * 2 + 44 + rows * (cardH + labelH + gap)

    // previews glide when the layout changes while the overview is up, but not while opening:
    // the fresh window positions asked for on open would slide everything from stale spots
    property bool glide: false

    onOpened: {
        glide = false;
        glideTimer.restart();
        Hyprland.refreshToplevels();
        Hyprland.refreshWorkspaces();
        keys.forceActiveFocus();
    }
    onClosed: {
        dragging = null;
        hoverSlot = -1; // a drag cut short by Escape left its swap target tinted for next time
        hoverWindow = null;
        glide = false;
    }

    // Focus a window from the overview: close first, then ask Hyprland a moment later. While
    // the overview holds the keyboard Hyprland refuses focus (activate() did nothing) and, for
    // a window elsewhere, switched to its workspace and then back to the old window on close.
    function focusAfterClose(t: var): void {
        Ui.close();
        focusTimer.window = t;
        focusTimer.workspace = 0;
        focusTimer.restart();
    }

    // same for a workspace card: switched while the overview still had the keyboard, Hyprland
    // went straight back to the old window's workspace once it closed
    function workspaceAfterClose(id: int): void {
        Ui.close();
        focusTimer.window = null;
        focusTimer.workspace = id;
        focusTimer.restart();
    }

    Timer {
        id: focusTimer

        property var window: null
        property int workspace: 0

        interval: 60
        onTriggered: {
            if (window)
                Hypr.focusWindow(window);
            else if (workspace > 0)
                Hypr.focusWorkspace(workspace);
            window = null;
            workspace = 0;
        }
    }

    Timer {
        id: glideTimer

        interval: 600
        onTriggered: root.glide = true
    }

    function slotAt(p: point): int {
        for (const id in cards) {
            const c = cards[id];
            if (!c)
                continue;
            const q = c.mapFromItem(ghost.parent, p.x, p.y);
            if (q.x >= 0 && q.y >= 0 && q.x <= c.width && q.y <= c.height)
                return Number(id);
        }
        return -1;
    }

    // windows whose preview is detached because they're about to move / close
    property var releasing: []

    function release(t: var, action: var): void {
        releasing = [...releasing, t];
        const timer = releaseTimer.createObject(root, {
            run: () => {
                action();
                releasing = releasing.filter(x => x !== t);
                refreshLater.restart();
            }
        });
        timer.start();
    }

    function drop(t: var, p: point): void {
        const target = slotAt(p);
        if (target > 0 && t.workspace?.id !== target) {
            release(t, () => Hypr.moveWindow(t, target, true));
        } else if (target > 0) {
            const other = windowAt(p, t);
            if (other)
                Hypr.swapWindows(t, other, true), refreshLater.restart();
        }
        dragging = null;
        hoverSlot = -1;
        hoverWindow = null;
    }

    function close(t: var): void {
        release(t, () => Hypr.closeWindow(t, true));
    }

    Component {
        id: releaseTimer

        Timer {
            property var run

            interval: 220
            onTriggered: {
                run();
                destroy();
            }
        }
    }

    Timer {
        id: refreshLater

        interval: 80
        onTriggered: {
            Hyprland.refreshToplevels();
            Hyprland.refreshWorkspaces();
        }
    }

    // Window positions come from Hyprland's IPC snapshot, which only updates when asked. Ask
    // whenever something changes the layout (from anywhere, not just this overview)...
    Connections {
        target: Hyprland
        enabled: root.active

        function onRawEvent(event: HyprlandEvent): void {
            if (["openwindow", "closewindow", "movewindow", "movewindowv2", "changefloatingmode", "fullscreen", "moveworkspace", "activewindow", "activewindowv2", "resizewindow", "windowtitle"].includes(event.name)) {
                root.layoutEpoch++;
                refreshLater.restart();
            }
        }
    }

    // ...and now and then, for resizes that don't send an event
    Timer {
        interval: 1500
        repeat: true
        running: root.open
        onTriggered: Hyprland.refreshToplevels()
    }

    Item {
        id: keys

        focus: true
        Keys.onEscapePressed: Ui.close()
    }

    Item {
        id: header

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        height: 36

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: `Overview - ${root.screenName}`
            font.pixelSize: Style.textXl
            font.weight: Font.DemiBold
        }

        MText {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Drag to move or swap windows - middle click closes"
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }
    }

    // The cards' wallpaper, decoded at the largest card size in physical pixels. Not the card
    // size itself: that follows the window, which collapses while the overview is closed, so
    // every open decoded the wallpaper again and the cards showed blank for a moment.
    readonly property size wallSize: {
        const sc = monitor?.scale > 0 ? monitor.scale : 1;
        return Qt.size(Math.ceil(800 * sc), Math.ceil(800 * sc * monH / monW));
    }

    // keeps that decoded wallpaper around, so a card for a new workspace shows it at once
    Image {
        visible: false
        source: root.wall ? `file://${root.wall}` : ""
        sourceSize: root.wallSize
        asynchronous: true
    }

    Grid {
        id: grid

        anchors.top: header.bottom
        anchors.topMargin: Style.gapSm
        anchors.horizontalCenter: parent.horizontalCenter
        columns: root.columns
        columnSpacing: root.gap
        rowSpacing: root.gap

        Repeater {
            // diffed, not replaced: opening refreshes the workspaces, and a plain array model
            // rebuilt every card each time (their wallpaper blank until it decoded again)
            model: ScriptModel {
                values: root.slots
            }

            Column {
                id: space

                required property int modelData
                readonly property var ws: root.byId[modelData] ?? null
                readonly property bool current: ws !== null && ws === root.monitor?.activeWorkspace
                readonly property bool target: root.dragging !== null && root.hoverSlot === modelData && root.dragging.workspace?.id !== modelData
                readonly property var windows: ws ? ws.toplevels.values.filter(t => t.lastIpcObject?.at) : []

                spacing: 6

                Row {
                    height: root.labelH - 6
                    spacing: Style.gapSm

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: `Workspace ${space.modelData}`
                        color: space.current ? Colors.primary : Colors.surfaceContent
                        font.pixelSize: Style.textSm
                        font.weight: Font.DemiBold
                    }
                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: space.windows.length === 0 ? "empty" : space.windows.length === 1 ? "1 window" : `${space.windows.length} windows`
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textXs
                    }
                }

                ClippingRectangle {
                    id: card

                    width: root.cardW
                    height: root.cardH
                    radius: Style.radiusLg
                    color: Colors.card
                    border.width: space.target || space.current || cardHover.hovered ? 2 : Colors.lineWidth
                    border.color: space.target ? Colors.tertiary : space.current ? Colors.primary : cardHover.hovered ? Colors.outline : Colors.line
                    contentUnderBorder: true
                    scale: space.target ? 1.02 : 1

                    Component.onCompleted: {
                        const c = Object.assign({}, root.cards);
                        c[space.modelData] = card;
                        root.cards = c;
                    }
                    Component.onDestruction: {
                        const c = Object.assign({}, root.cards);
                        delete c[space.modelData];
                        root.cards = c;
                    }

                    Behavior on scale {
                        Anim {
                            kind: "fast"
                        }
                    }

                    HoverHandler {
                        id: cardHover
                    }

                    Image {
                        anchors.fill: parent
                        source: root.wall ? `file://${root.wall}` : ""
                        sourceSize: root.wallSize
                        fillMode: Image.PreserveAspectCrop
                        opacity: space.windows.length ? 0.5 : 0.3
                        asynchronous: true
                    }

                    // drop highlight
                    Rectangle {
                        anchors.fill: parent
                        color: Colors.tertiary
                        opacity: space.target ? 0.16 : 0

                        Behavior on opacity {
                            Anim {
                                kind: "effectFast"
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.workspaceAfterClose(space.modelData)
                    }

                    Icon {
                        anchors.centerIn: parent
                        visible: space.windows.length === 0
                        icon: space.target ? "move_down" : "add"
                        size: 32
                        color: Colors.surfaceVariantContent
                        opacity: 0.7
                    }

                    // the desktop, scaled down, inside a small inset
                    Item {
                        id: desk

                        readonly property real ratio: width / root.monW

                        anchors.fill: parent
                        anchors.margins: root.inset

                        Repeater {
                            model: space.windows

                            Item {
                                id: win

                                required property var modelData
                                readonly property var ipc: modelData.lastIpcObject
                                readonly property real rx: (ipc.at[0] - (root.monitor?.x ?? 0)) * desk.ratio
                                readonly property real ry: (ipc.at[1] - (root.monitor?.y ?? 0)) * desk.ratio
                                readonly property bool hot: winHover.hovered && root.dragging === null
                                readonly property bool lifted: root.dragging === modelData
                                readonly property bool swapTarget: root.hoverWindow === modelData
                                readonly property string address: Hypr.addressOf(modelData)
                                readonly property var cached: root.frameCache[address] ?? null

                                Component.onCompleted: root.windowItems = [...root.windowItems, win]
                                Component.onDestruction: root.windowItems = root.windowItems.filter(w => w !== win)

                                // clamp to the desk so nothing sticks out of the card
                                x: Style.clamp(rx, 0, desk.width - 16)
                                y: Style.clamp(ry, 0, desk.height - 16)
                                width: Math.max(16, Math.min(ipc.size[0] * desk.ratio, desk.width - x))
                                height: Math.max(16, Math.min(ipc.size[1] * desk.ratio, desk.height - y))
                                z: hot ? 3 : ipc.floating ? 2 : 1
                                opacity: lifted ? 0.35 : 1
                                scale: winHit.pressed && !lifted ? 0.97 : 1

                                Behavior on scale {
                                    Anim {
                                        kind: "press"
                                    }
                                }
                                Behavior on opacity {
                                    Anim {
                                        kind: "effectFast"
                                    }
                                }
                                // glide to the new spot when the layout changes
                                Behavior on x {
                                    enabled: root.glide

                                    Anim {
                                        kind: "fast"
                                    }
                                }
                                Behavior on y {
                                    enabled: root.glide

                                    Anim {
                                        kind: "fast"
                                    }
                                }
                                Behavior on width {
                                    enabled: root.glide

                                    Anim {
                                        kind: "fast"
                                    }
                                }
                                Behavior on height {
                                    enabled: root.glide

                                    Anim {
                                        kind: "fast"
                                    }
                                }

                                HoverHandler {
                                    id: winHover
                                }

                                ClippingRectangle {
                                    anchors.fill: parent
                                    radius: Style.radiusSm
                                    color: Colors.panel
                                    border.width: win.hot || win.swapTarget ? 2 : 1
                                    border.color: win.swapTarget ? Colors.tertiary : win.hot ? Colors.primary : Colors.alpha(Colors.line, 0.8)
                                    contentUnderBorder: true

                                    // last known picture, under the live capture
                                    Image {
                                        anchors.fill: parent
                                        source: win.cached?.url ?? ""
                                        visible: !cap.hasContent && source != ""
                                        fillMode: Image.PreserveAspectCrop
                                        smooth: true
                                        cache: false
                                    }

                                    ScreencopyView {
                                        id: cap

                                        property bool paused: false
                                        property int restarts: 0

                                        // cover the box at the frame's own aspect ratio: while a fresh
                                        // frame is on its way the old one is cropped, never stretched
                                        readonly property real boxAspect: parent.width / Math.max(1, parent.height)
                                        readonly property real frameAspect: sourceSize.width > 0 && sourceSize.height > 0 ? sourceSize.width / sourceSize.height : boxAspect
                                        width: frameAspect > boxAspect ? parent.height * frameAspect : parent.width
                                        height: frameAspect > boxAspect ? parent.height : parent.width / frameAspect
                                        x: (parent.width - width) / 2
                                        y: (parent.height - height) / 2
                                        captureSource: root.active && !paused && !root.releasing.includes(win.modelData) ? win.modelData.wayland : null
                                        live: false
                                        constraintSize: Qt.size(win.width * 1.5, win.height * 1.5)

                                        Timer {
                                            interval: 500
                                            repeat: true
                                            running: cap.captureSource !== null && cap.hasContent
                                            onTriggered: {
                                                if (win.modelData?.wayland && cap.captureSource !== null) {
                                                    cap.captureFrame();
                                                    keep.restart();
                                                }
                                            }
                                        }

                                        // layout changed: grab fresh frames now, and twice more to catch
                                        // the end of Hyprland's resize animation
                                        property int burst: 0

                                        Connections {
                                            target: root

                                            function onLayoutEpochChanged(): void {
                                                cap.burst = 3;
                                                burstTimer.restart();
                                                burstTimer.triggered();
                                            }
                                        }

                                        Timer {
                                            id: burstTimer

                                            interval: 160
                                            repeat: true
                                            onTriggered: {
                                                if (cap.burst <= 0) {
                                                    stop();
                                                    return;
                                                }
                                                cap.burst--;
                                                if (cap.hasContent && cap.captureSource !== null && win.modelData?.wayland) {
                                                    cap.captureFrame();
                                                    keep.restart();
                                                }
                                            }
                                        }

                                        // copy the fresh frame into the cache
                                        Timer {
                                            id: keep

                                            interval: 120
                                            onTriggered: {
                                                if (cap.hasContent && cap.width > 1)
                                                    cap.grabToImage(r => root.remember(win.address, r));
                                            }
                                        }

                                        // Quickshell's ScreencopyView never emits `stopped`; a dead capture
                                        // just drops hasContent. Lost the picture (or never got one)?
                                        // Detach briefly and capture again.
                                        function recover(): void {
                                            if (root.active && !paused && restarts < 30) {
                                                restarts++;
                                                paused = true;
                                                restart.restart();
                                            }
                                        }

                                        onHasContentChanged: {
                                            if (hasContent)
                                                keep.restart();
                                            else if (captureSource !== null)
                                                recover();
                                        }

                                        // a fresh capture that fails right away (window still resizing)
                                        // leaves hasContent false without a change signal, so poll quickly
                                        Timer {
                                            interval: 80
                                            repeat: true
                                            running: root.active && !cap.hasContent && !cap.paused && cap.captureSource !== null
                                            onTriggered: cap.recover()
                                        }

                                        // detach briefly, then capture again with the new size
                                        Timer {
                                            id: restart

                                            interval: 30
                                            onTriggered: cap.paused = false
                                        }

                                        // forget old failures once it's working, so later moves can restart too
                                        Timer {
                                            interval: 4000
                                            running: cap.restarts > 0 && cap.hasContent
                                            onTriggered: cap.restarts = 0
                                        }
                                    }

                                    Column {
                                        anchors.centerIn: parent
                                        visible: !cap.hasContent && !win.cached
                                        width: parent.width - 16
                                        spacing: 4

                                        AppIcon {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            implicitSize: Math.min(48, win.width * 0.35, win.height * 0.45)
                                            name: Apps.iconFor(Apps.appIdOf(win.modelData))
                                        }
                                        MText {
                                            width: parent.width
                                            visible: win.height > 70
                                            horizontalAlignment: Text.AlignHCenter
                                            text: win.modelData.title
                                            color: Colors.surfaceVariantContent
                                            font.pixelSize: Style.textXs
                                        }
                                    }

                                    Rectangle {
                                        anchors.fill: parent
                                        color: win.swapTarget ? Colors.tertiary : Colors.primary
                                        opacity: win.swapTarget ? 0.25 : win.hot ? 0.12 : 0

                                        Behavior on opacity {
                                            Anim {
                                                kind: "effectFast"
                                            }
                                        }
                                    }
                                }

                                // app badge
                                Rectangle {
                                    x: 4
                                    y: 4
                                    width: Math.min(28, win.width * 0.3)
                                    height: width
                                    radius: width / 2.6
                                    color: Colors.alpha(Colors.panel, 0.85)
                                    visible: cap.hasContent && cap.captureSource !== null && win.width > 40 && win.height > 30

                                    AppIcon {
                                        anchors.centerIn: parent
                                        implicitSize: parent.width - 6
                                        name: Apps.iconFor(Apps.appIdOf(win.modelData))
                                    }
                                }

                                // title on hover
                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 6
                                    width: Math.min(parent.width - 12, label.implicitWidth + 16)
                                    height: 24
                                    radius: 12
                                    color: Colors.primary
                                    opacity: win.hot ? 1 : 0
                                    visible: opacity > 0.01 && win.width > 60

                                    MText {
                                        id: label

                                        anchors.centerIn: parent
                                        width: Math.min(implicitWidth, parent.width - 16)
                                        text: win.modelData.title
                                        color: Colors.primaryContent
                                        font.pixelSize: Style.textXs
                                        font.weight: Font.Medium
                                    }

                                    Behavior on opacity {
                                        Anim {
                                            kind: "effectFast"
                                        }
                                    }
                                }

                                MouseArea {
                                    id: winHit

                                    property point pressAt
                                    property bool moved: false

                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                    cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                    preventStealing: true

                                    onPressed: mouse => {
                                        pressAt = Qt.point(mouse.x, mouse.y);
                                        moved = false;
                                    }
                                    onPositionChanged: mouse => {
                                        if (!pressed || mouse.buttons !== Qt.LeftButton)
                                            return;
                                        if (!moved && Math.hypot(mouse.x - pressAt.x, mouse.y - pressAt.y) > 6) {
                                            moved = true;
                                            root.dragW = win.width;
                                            root.dragH = win.height;
                                            root.dragging = win.modelData;
                                        }
                                        if (moved) {
                                            const p = mapToItem(ghost.parent, mouse.x, mouse.y);
                                            ghost.x = p.x - pressAt.x;
                                            ghost.y = p.y - pressAt.y;
                                            root.hoverSlot = root.slotAt(p);
                                            root.hoverWindow = root.hoverSlot === win.modelData.workspace?.id ? root.windowAt(p, win.modelData) : null;
                                        }
                                    }
                                    onReleased: mouse => {
                                        // `moved` stays true until the next press, so the click
                                        // that follows a drag is ignored
                                        if (moved)
                                            root.drop(win.modelData, mapToItem(ghost.parent, mouse.x, mouse.y));
                                    }
                                    onClicked: mouse => {
                                        if (moved)
                                            return;
                                        if (mouse.button === Qt.MiddleButton) {
                                            root.close(win.modelData);
                                        } else {
                                            root.focusAfterClose(win.modelData);
                                        }
                                    }
                                }

                                // close button on hover
                                IconButton {
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 4
                                    size: Math.min(26, win.width * 0.25)
                                    icon: "close"
                                    variant: "tonal"
                                    visible: win.hot && win.width > 60 && win.height > 40
                                    onClicked: root.close(win.modelData)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // the preview that follows the pointer while dragging
    ClippingRectangle {
        id: ghost

        visible: root.dragging !== null
        width: root.dragW
        height: root.dragH
        radius: Style.radiusSm
        color: Colors.panel
        border.width: 2
        border.color: Colors.tertiary
        contentUnderBorder: true
        z: 100
        scale: visible ? 1.05 : 0.9
        opacity: 0.95

        Behavior on scale {
            Anim {
                kind: "fast"
            }
        }

        Image {
            anchors.fill: parent
            readonly property var cached: root.dragging ? root.frameCache[Hypr.addressOf(root.dragging)] ?? null : null
            source: cached?.url ?? ""
            fillMode: Image.PreserveAspectCrop
            cache: false
        }

        Column {
            anchors.centerIn: parent
            visible: !(root.dragging && root.frameCache[Hypr.addressOf(root.dragging)])
            width: parent.width - 16
            spacing: 4

            AppIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                implicitSize: Math.min(48, root.dragW * 0.35, root.dragH * 0.45)
                name: root.dragging ? Apps.iconFor(Apps.appIdOf(root.dragging)) : ""
            }
            MText {
                width: parent.width
                visible: root.dragH > 70
                horizontalAlignment: Text.AlignHCenter
                text: root.dragging?.title ?? ""
                font.pixelSize: Style.textXs
            }
        }
    }
}
