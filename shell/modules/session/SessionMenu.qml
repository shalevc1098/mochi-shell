pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Power menu. Arrow keys / Tab to move, Enter or a button's number to choose, Escape to cancel.
// Which buttons show is session.buttons; with session.countdown, log out / restart / shut down
// count down first (choose again to go now; Escape or another button cancels).
Popout {
    id: root

    property int current: 0
    readonly property var all: [
        {
            id: "lock",
            icon: "lock",
            label: "Lock",
            run: () => Session.lock()
        },
        {
            id: "sleep",
            icon: "bedtime",
            label: "Sleep",
            run: () => Session.suspend()
        },
        {
            id: "logout",
            icon: "logout",
            label: "Log out",
            final: true,
            run: () => Session.logout()
        },
        {
            id: "restart",
            icon: "restart_alt",
            label: "Restart",
            final: true,
            run: () => Session.reboot()
        },
        {
            id: "shutdown",
            icon: "power_settings_new",
            label: "Shut down",
            final: true,
            run: () => Session.poweroff()
        },
        {
            id: "firmware",
            icon: "memory",
            label: "Firmware",
            final: true,
            run: () => Session.firmware()
        }
    ]
    readonly property var actions: {
        const want = Config.session.buttons;
        const out = want.map(id => all.find(a => a.id === id)).filter(a => a);
        return out.length ? out : all.slice(0, 5);
    }

    // a countdown running for one of the buttons (-1: none)
    property int pending: -1
    property int remaining: 0
    function activate(i: int): void {
        const a = actions[i];
        if (!a)
            return;
        current = i;
        if (a.final && Config.session.countdown > 0 && pending !== i) {
            pending = i;
            remaining = Config.session.countdown;
            countdown.restart();
            return;
        }
        cancel();
        a.run();
    }
    function cancel(): void {
        pending = -1;
        countdown.stop();
    }
    onCurrentChanged: if (pending >= 0 && current !== pending)
        cancel()

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            root.remaining--;
            if (root.remaining <= 0) {
                const i = root.pending;
                root.cancel();
                root.actions[i]?.run();
            }
        }
    }

    name: "session"
    align: "middle"
    scrim: true
    contentWidth: buttons.implicitWidth + Style.gapXl * 2
    contentHeight: menu.implicitHeight + Style.gapXl * 2

    onOpened: keys.forceActiveFocus()
    // back to the first button once it's gone: done on open, the highlight slid over (with its
    // bounce) while the menu was still growing
    onHidden: current = 0
    onClosed: cancel()

    Item {
        id: keys

        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const n = root.actions.length;
            if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab || event.key === Qt.Key_L) {
                root.current = (root.current + 1) % n;
            } else if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab || event.key === Qt.Key_H) {
                root.current = (root.current - 1 + n) % n;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                root.activate(root.current);
            } else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9) {
                root.activate(event.key - Qt.Key_1);
            } else if (event.key === Qt.Key_Escape) {
                // a countdown stops first
                if (root.pending >= 0)
                    root.cancel();
                else
                    Ui.close();
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    Column {
        id: menu

        anchors.centerIn: parent
        spacing: Style.gapLg

        MText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "See you soon"
            font.pixelSize: Style.textXl
            font.weight: Font.DemiBold
        }

        Row {
            id: buttons

            spacing: Style.gapMd

            Repeater {
                model: root.actions

                Column {
                    id: action

                    required property var modelData
                    required property int index
                    readonly property bool selected: root.current === index
                    readonly property bool counting: root.pending === index
                    readonly property bool danger: modelData.id === "shutdown" || counting

                    spacing: Style.gapSm

                    Rectangle {
                        width: 92
                        height: 92
                        radius: action.selected ? Style.radiusXl : width / 2
                        color: action.selected ? (action.danger ? Colors.error : Colors.primary) : Colors.field
                        scale: area.held ? 0.9 : action.selected ? 1.06 : 1

                        Icon {
                            visible: !action.counting
                            scale: 1 / parent.scale // the squish is for the circle; the icon stays sharp
                            anchors.centerIn: parent
                            icon: action.modelData.icon
                            size: 34
                            fill: action.selected ? 1 : 0
                            color: action.selected ? (action.danger ? Colors.errorContent : Colors.primaryContent) : Colors.surfaceVariantContent
                        }

                        // counting down: the seconds left instead of the icon
                        MText {
                            visible: action.counting
                            scale: 1 / parent.scale
                            anchors.centerIn: parent
                            optical: true
                            text: root.remaining
                            color: Colors.errorContent
                            font.pixelSize: 34
                            font.weight: Font.Bold
                            font.features: ({
                                    "tnum": 1
                                })
                        }

                        // its number key
                        MText {
                            visible: Config.session.showShortcuts && action.index < 9
                            scale: 1 / parent.scale
                            anchors.top: parent.top
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.topMargin: 9
                            text: action.index + 1
                            color: action.selected ? (action.danger ? Colors.errorContent : Colors.primaryContent) : Colors.surfaceVariantContent
                            opacity: 0.7
                            font.pixelSize: Style.textXs
                            font.weight: Font.DemiBold
                        }

                        StateLayer {
                            id: area

                            radius: parent.radius
                            onPositionChanged: mouse => {
                                if (Ui.pointerMoved(area, mouse.x, mouse.y))
                                    root.current = action.index;
                            }
                            onClicked: root.activate(action.index)
                        }

                        Behavior on radius {
                            Anim {
                                kind: "fast"
                            }
                        }
                        Behavior on scale {
                            Anim {
                                kind: "press"
                            }
                        }
                        Behavior on color {
                            CAnim {}
                        }
                    }

                    MText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: action.counting ? `${action.modelData.label} in ${root.remaining}` : action.modelData.label
                        color: action.selected ? Colors.surfaceContent : Colors.surfaceVariantContent
                        font.weight: action.selected ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }
}
