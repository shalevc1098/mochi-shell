pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// Desktop widgets. Normally each widget is its own small window on the layer under your windows,
// so a ticking clock only repaints its own patch of the screen (one full-screen window would
// repaint and recomposite the whole monitor every tick). While arranging (Desktop.editing) a
// full-screen overlay above everything takes over: dim backdrop, drag / scroll / remove, a
// toolbar to add widgets, Escape or Done to finish.
Variants {
    model: Config.desktop.enabled ? Quickshell.screens : []

    Scope {
        id: scr

        required property ShellScreen modelData
        // a widget for a monitor that isn't connected (undocked) shows on the first one, so it can
        // still be seen, arranged and moved back; it used to vanish everywhere
        readonly property bool first: modelData?.name === Quickshell.screens[0]?.name
        readonly property var widgets: (Config.desktop.widgets ?? []).filter(w => !w.screen || w.screen === modelData?.name || (first && !Quickshell.screens.some(s => s.name === w.screen)))
        // the area left after bars and other reserved zones: widget positions are fractions of it
        readonly property var monitor: Hyprland.monitorFor(modelData)
        readonly property var reserved: monitor?.lastIpcObject?.reserved ?? [0, 0, 0, 0]
        readonly property real areaW: (modelData?.width ?? 0) - reserved[0] - reserved[2]
        readonly property real areaH: (modelData?.height ?? 0) - reserved[1] - reserved[3]

        // Widgets show once the bar's room has been read: Hyprland's first answer comes before the bar,
        // and widgets placed by it moved up a few pixels when the next one arrived.
        property bool placed: false
        readonly property bool barsUp: Ui.started
        onBarsUpChanged: place()
        Component.onCompleted: place()

        function place(): void {
            if (!barsUp || placed)
                return;
            if (Wm.hyprland)
                Hypr.refreshMonitors();
            else
                placed = true;
        }

        Connections {
            target: scr.monitor
            enabled: !scr.placed

            function onLastIpcObjectChanged(): void {
                if (scr.barsUp)
                    scr.placed = true;
            }
        }

        // reserved zones change when bars come and go; Hyprland only reports them on request
        Connections {
            target: Hyprland

            function onRawEvent(event: HyprlandEvent): void {
                if (["openlayer", "closelayer", "monitoradded", "monitorremoved", "configreloaded"].includes(event.name))
                    refresh.restart();
            }
        }

        Timer {
            id: refresh

            interval: 300
            onTriggered: Hypr.refreshMonitors()
        }

        Variants {
            model: Desktop.editing ? [] : scr.widgets

            PanelWindow {
                id: single

                required property var modelData
                readonly property real sc: Math.max(0.3, Math.min(4, modelData.scale ?? 1))
                readonly property real room: 28 // for the text shadow
                readonly property real w: view.implicitWidth * sc
                readonly property real h: view.implicitHeight * sc
                // text-only widgets get a readability shadow; dials and cards don't need one (a
                // shadow would be re-rendered on every frame the seconds move)
                readonly property bool frameless: Desktop.frameless(modelData)
                readonly property bool interactive: ["media", "photo", "todo"].includes(modelData.type)

                screen: scr.modelData
                // only whether it has a size: a widget whose text changes while its window maps
                // (data arriving right then) re-entered `visible` through its width
                readonly property bool sized: w > 0
                // after mochi's layer rules exist, or this window would miss them
                visible: view.shown && sized && Hypr.rulesReady && scr.placed
                WlrLayershell.layer: WlrLayer.Bottom
                WlrLayershell.namespace: "mochi-desktop"
                exclusionMode: ExclusionMode.Normal
                anchors.top: true
                anchors.left: true
                // where the window would start; it can't go past the screen edge, so the widget
                // shifts inside it instead (it used to jump inward after arranging it at the edge)
                readonly property real wantX: Math.round(modelData.x * scr.areaW - w / 2 - room)
                readonly property real wantY: Math.round(modelData.y * scr.areaH - h / 2 - room)
                margins.left: Math.max(0, wantX)
                margins.top: Math.max(0, wantY)
                implicitWidth: Math.max(1, Math.ceil(w + room * 2))
                implicitHeight: Math.max(1, Math.ceil(h + room * 2))
                color: "transparent"
                mask: Region {
                    item: single.interactive ? view : null
                }

                WidgetView {
                    id: view

                    x: single.room + Math.min(0, single.wantX)
                    y: single.room + Math.min(0, single.wantY)
                    widget: single.modelData
                    scale: single.sc
                    transformOrigin: Item.TopLeft
                    layer.enabled: single.frameless
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: Qt.rgba(0, 0, 0, 0.5)
                        shadowBlur: 0.8
                        shadowVerticalOffset: 3
                        autoPaddingEnabled: true
                    }
                }
            }
        }

        PanelWindow {
            id: win

            readonly property ShellScreen modelData: scr.modelData
            readonly property var widgets: scr.widgets
            property bool adding: false

            screen: modelData
            visible: Desktop.editing
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "mochi-desktop"
            WlrLayershell.keyboardFocus: Desktop.editing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            // the whole screen, so the dim reaches the top too (under the bars it left a strip);
            // the widgets keep living in the area the bars leave, like outside arranging
            exclusionMode: ExclusionMode.Ignore
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            color: "transparent"

            onVisibleChanged: if (!visible)
                adding = false

            Connections {
                target: Desktop

                function onEditingChanged(): void {
                    win.adding = false;
                    if (Desktop.editing)
                        keys.forceActiveFocus();
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Colors.alpha(Colors.scrim, Desktop.editing ? 0.35 : 0)

                Behavior on color {
                    CAnim {}
                }
            }

            Item {
                id: area

                // where the dragged widget lines up (-1: nowhere)
                property real guideX: -1
                property real guideY: -1

                x: scr.reserved[0]
                y: scr.reserved[1]
                width: scr.areaW
                height: scr.areaH

                Item {
                    id: keys

                    focus: Desktop.editing
                    Keys.onEscapePressed: Desktop.editing = false
                    Keys.onPressed: event => {
                        const ctrl = event.modifiers & Qt.ControlModifier;
                        const shift = event.modifiers & Qt.ShiftModifier;
                        if (ctrl && event.key === Qt.Key_Z && !shift)
                            Desktop.undo();
                        else if (ctrl && (event.key === Qt.Key_Y || (event.key === Qt.Key_Z && shift)))
                            Desktop.redo();
                        else
                            return;
                        event.accepted = true;
                    }
                }

                // guides while a widget lines up with the screen's center or another widget
                Rectangle {
                    visible: Desktop.editing && area.guideX >= 0
                    x: Math.round(area.guideX)
                    width: 1
                    height: parent.height
                    color: Colors.primary
                }
                Rectangle {
                    visible: Desktop.editing && area.guideY >= 0
                    y: Math.round(area.guideY)
                    width: parent.width
                    height: 1
                    color: Colors.primary
                }

                Item {
                    id: frames

                    anchors.fill: parent

                    Repeater {
                        // only while arranging: otherwise these copies would run their timers
                        // and polling in the background for nothing
                        model: ScriptModel {
                            values: Desktop.editing ? win.widgets : []
                            objectProp: "id"
                        }

                        Frame {
                            area: area
                        }
                    }
                }

                // toolbar while arranging
                Column {
                    visible: Desktop.editing
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Style.gapXl * 2
                    spacing: Style.gapMd

                    // widget picker
                    Rectangle {
                        visible: win.adding
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(area.width - 64, 760)
                        height: picker.height + Style.gapLg * 2
                        radius: Style.radiusXl
                        color: Colors.panel
                        border.width: Colors.lineWidth
                        border.color: Colors.line

                        Flow {
                            id: picker

                            x: Style.gapLg
                            y: Style.gapLg
                            width: parent.width - Style.gapLg * 2
                            spacing: Style.gapSm

                            Repeater {
                                model: Desktop.catalog

                                MButton {
                                    required property var modelData

                                    text: modelData.label
                                    icon: modelData.icon
                                    variant: "tonal"
                                    onClicked: {
                                        Desktop.add(modelData, win.modelData.name);
                                        win.adding = false;
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: bar.width + Style.gapSm * 2
                        height: bar.height + Style.gapSm * 2
                        radius: height / 2
                        color: Colors.panel
                        border.width: Colors.lineWidth
                        border.color: Colors.line

                        Row {
                            id: bar

                            anchors.centerIn: parent
                            spacing: Style.gapSm

                            MButton {
                                text: win.adding ? "Close" : "Add widget"
                                icon: win.adding ? "close" : "add"
                                variant: "tonal"
                                onClicked: win.adding = !win.adding
                            }
                            IconButton {
                                anchors.verticalCenter: parent.verticalCenter
                                size: 36
                                icon: "undo"
                                enabled: Desktop.canUndo
                                opacity: enabled ? 1 : 0.4
                                onClicked: Desktop.undo()
                            }
                            IconButton {
                                anchors.verticalCenter: parent.verticalCenter
                                size: 36
                                icon: "redo"
                                enabled: Desktop.canRedo
                                opacity: enabled ? 1 : 0.4
                                onClicked: Desktop.redo()
                            }
                            MText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Drag to move, scroll to resize"
                                color: Colors.surfaceVariantContent
                                font.pixelSize: Style.textSm
                                rightPadding: Style.gapSm
                                leftPadding: Style.gapSm
                            }
                            MButton {
                                text: "Done"
                                icon: "check"
                                variant: "filled"
                                onClicked: Desktop.editing = false
                            }
                        }
                    }
                }
            }
        }
    }
}
