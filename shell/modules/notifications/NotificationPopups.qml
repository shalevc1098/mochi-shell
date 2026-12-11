pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// Notification popups, top right of the monitor you were on when they arrived.
// Cards bounce in from the side, the stack reflows with a spring, and only the cards
// themselves take input (the rest of the window is click-through).
PanelWindow {
    id: root

    readonly property var shown: Notifs.popups.slice(-Config.notifications.maxPopups).reverse()

    screen: Quickshell.screens.find(s => s.name === Notifs.popupScreen) ?? Quickshell.screens[0]
    anchors.top: true
    anchors.right: true
    anchors.bottom: true
    implicitWidth: Config.notifications.width + Style.gapMd * 2
    color: "transparent"
    exclusionMode: ExclusionMode.Normal
    visible: shown.length > 0 || linger.running
    WlrLayershell.namespace: "mochi-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    // keyboard only while a reply box is open (Escape or sending gives it back)
    WlrLayershell.keyboardFocus: Notifs.replying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // only the cards take input (the list itself is as tall as the screen)
    mask: Region {
        item: hitArea
    }

    onShownChanged: if (shown.length === 0)
        linger.restart()

    // The cards are held back until the window is on screen: it only maps when a notification
    // arrives, and a card added in that same change slid in before there was anything to see (it
    // just appeared). Kept mapped instead, an empty overlay would sit over fullscreen games.
    property bool mapped: false
    onVisibleChanged: if (!visible)
        mapped = false

    Connections {
        target: list.Window.window
        enabled: root.visible && !root.mapped

        function onFrameSwapped(): void {
            root.mapped = true;
        }
    }

    Timer {
        id: linger

        interval: 800
    }

    Item {
        id: hitArea

        x: list.x
        y: list.y
        width: list.width
        height: Math.min(list.contentHeight, list.height)
    }

    ListView {
        id: list

        x: Style.gapMd
        y: Style.gapSm
        width: Config.notifications.width
        // full height, not just the cards': a list that shrinks the moment a card is removed
        // culls that card before its exit animation can play
        height: root.height - Style.gapSm * 2
        spacing: Style.space(Config.notifications.gap)
        interactive: false
        model: ScriptModel {
            values: root.mapped ? root.shown : []
        }

        delegate: NotificationCard {
            required property var modelData

            width: list.width
            notif: modelData
            popup: true
        }

        add: Transition {
            ParallelAnimation {
                Anim {
                    property: "x"
                    from: list.width * 0.6
                    to: 0
                    distance: list.width * 0.6
                    kind: "spatial"
                }
                Anim {
                    property: "opacity"
                    from: 0
                    to: 1
                    kind: "effect"
                }
                Anim {
                    property: "scale"
                    from: 0.85
                    to: 1
                    kind: "spatial"
                }
            }
        }

        remove: Transition {
            SequentialAnimation {
                PropertyAction {
                    property: "ListView.delayRemove"
                    value: true
                }
                ParallelAnimation {
                    Anim {
                        property: "x"
                        to: list.width
                        kind: "exit"
                    }
                    Anim {
                        property: "opacity"
                        to: 0
                        kind: "exit"
                    }
                }
                PropertyAction {
                    property: "ListView.delayRemove"
                    value: false
                }
            }
        }

        // a card pushed down while it's still sliding in has its own entrance cut short (that's
        // how ListView works): finish it here, or it stays half in, faded and shrunk
        displaced: Transition {
            ParallelAnimation {
                Anim {
                    property: "y"
                    kind: "fast"
                }
                Anim {
                    property: "x"
                    to: 0
                    kind: "spatial"
                }
                Anim {
                    properties: "opacity,scale"
                    to: 1
                    kind: "effect"
                }
            }
        }
    }
}
