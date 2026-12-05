pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.config
import qs.services
import qs.theme
import qs.components

// The on-screen keyboard: a board at the bottom of one screen that types into whatever has the
// keyboard (services/Osk.qml sends the keys). Its window never takes the keyboard itself, so
// tapping it leaves the focus where it was. It's made only while it's up.
Scope {
    Timer {
        id: leaving

        interval: Motion.duration("close")
    }

    Connections {
        target: Osk

        function onOpenChanged(): void {
            if (!Osk.open)
                leaving.restart();
            // Hyprland doesn't announce the space it reserves: panels re-read it
            Hyprland.refreshMonitors();
            reread.restart();
        }
    }

    Timer {
        id: reread

        interval: 300
        onTriggered: Hyprland.refreshMonitors()
    }

    LazyLoader {
        // kept a moment after closing, for the slide down
        active: Osk.open || leaving.running

        PanelWindow {
            id: win

            // US layout, 15 units a row; w is a key's width in units (1 when left out)
            readonly property var rows: [
                [
                    { sym: "Escape", text: "Esc" },
                    { k: "1", s: "!" }, { k: "2", s: "@" }, { k: "3", s: "#" }, { k: "4", s: "$" }, { k: "5", s: "%" },
                    { k: "6", s: "^" }, { k: "7", s: "&" }, { k: "8", s: "*" }, { k: "9", s: "(" }, { k: "0", s: ")" },
                    { k: "-", s: "_" }, { k: "=", s: "+" },
                    { sym: "BackSpace", icon: "backspace", w: 2 }
                ],
                [
                    { sym: "Tab", icon: "keyboard_tab", w: 1.5 },
                    { k: "q" }, { k: "w" }, { k: "e" }, { k: "r" }, { k: "t" }, { k: "y" }, { k: "u" }, { k: "i" }, { k: "o" }, { k: "p" },
                    { k: "[", s: "{" }, { k: "]", s: "}" }, { k: "\\", s: "|", w: 1.5 }
                ],
                [
                    { action: "caps", icon: "keyboard_capslock", w: 1.75 },
                    { k: "a" }, { k: "s" }, { k: "d" }, { k: "f" }, { k: "g" }, { k: "h" }, { k: "j" }, { k: "k" }, { k: "l" },
                    { k: ";", s: ":" }, { k: "'", s: "\"" },
                    { sym: "Return", icon: "keyboard_return", w: 2.25 }
                ],
                [
                    { mod: "shift", icon: "shift", w: 2 },
                    { k: "z" }, { k: "x" }, { k: "c" }, { k: "v" }, { k: "b" }, { k: "n" }, { k: "m" },
                    { k: ",", s: "<" }, { k: ".", s: ">" }, { k: "/", s: "?" },
                    { sym: "Up", icon: "keyboard_arrow_up" },
                    { mod: "shift", icon: "shift", w: 2 }
                ],
                [
                    { mod: "ctrl", text: "Ctrl", w: 1.5 },
                    { mod: "logo", icon: "grid_view", w: 1.25 },
                    { mod: "alt", text: "Alt", w: 1.25 },
                    { k: " ", w: 6 },
                    { k: "`", s: "~" },
                    { sym: "Left", icon: "keyboard_arrow_left" },
                    { sym: "Down", icon: "keyboard_arrow_down" },
                    { sym: "Right", icon: "keyboard_arrow_right" },
                    { action: "hide", icon: "keyboard_hide" }
                ]
            ]

            readonly property real margin: Osk.margin
            readonly property real boardHeight: Config.osk.height

            screen: Quickshell.screens.find(s => s.name === Osk.screen) ?? Quickshell.screens[0] ?? null
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            implicitHeight: boardHeight + margin * 2
            // pushes windows up (and panels stay out of it) unless it's set to float over them
            exclusiveZone: Config.osk.reserve && Osk.open ? implicitHeight : 0
            exclusionMode: Config.osk.reserve ? ExclusionMode.Normal : ExclusionMode.Ignore
            color: "transparent"
            mask: Region {
                item: board
            }
            WlrLayershell.namespace: "mochi-osk"
            WlrLayershell.layer: WlrLayer.Overlay
            // never takes the keyboard: the keys it sends go to what had it
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                id: board

                readonly property real pad: Style.gapSm
                readonly property real gap: Style.gapXs + 1
                readonly property real unit: (width - pad * 2) / 15
                readonly property real rowHeight: (height - pad * 2) / win.rows.length

                width: Math.min(parent.width - win.margin * 2, Config.osk.width)
                height: win.boardHeight
                anchors.horizontalCenter: parent.horizontalCenter
                // slides up out of the screen's edge, and back down when it goes
                y: Osk.open && shown ? win.margin : win.implicitHeight + 8
                radius: Style.radiusXl
                color: Colors.alpha(Colors.panel, Config.appearance.panelOpacity)
                border.width: 1
                border.color: Colors.alpha(Colors.line, Config.appearance.panelOpacity)

                property bool shown: false
                Component.onCompleted: shown = true

                Behavior on y {
                    Anim {
                        kind: Osk.open ? "spatial" : "close"
                    }
                }

                Repeater {
                    model: win.rows

                    Item {
                        id: row

                        required property var modelData
                        required property int index

                        y: board.pad + index * board.rowHeight
                        width: board.width
                        height: board.rowHeight

                        Repeater {
                            model: {
                                // each key's place along the row, in units
                                let at = 0;
                                return row.modelData.map(k => {
                                    const o = Object.assign({ at, w: 1 }, k);
                                    at += o.w;
                                    return o;
                                });
                            }

                            OskKey {
                                required property var modelData

                                x: board.pad + modelData.at * board.unit + board.gap / 2
                                y: board.gap / 2
                                width: modelData.w * board.unit - board.gap
                                height: board.rowHeight - board.gap
                                k: modelData.k ?? ""
                                s: modelData.s ?? ""
                                sym: modelData.sym ?? ""
                                mod: modelData.mod ?? ""
                                action: modelData.action ?? ""
                                icon: modelData.icon ?? ""
                                text: modelData.text ?? ""
                            }
                        }
                    }
                }
            }
        }
    }
}
