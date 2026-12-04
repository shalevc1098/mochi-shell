pragma ComponentBehavior: Bound

import QtQuick
import qs.services
import qs.theme
import qs.components

// Power menu. Arrow keys / Tab to move, Enter to choose, Escape to cancel.
Popout {
    id: root

    property int current: 0
    readonly property var actions: [
        {
            icon: "lock",
            label: "Lock",
            run: () => Session.lock()
        },
        {
            icon: "bedtime",
            label: "Sleep",
            run: () => Session.suspend()
        },
        {
            icon: "logout",
            label: "Log out",
            run: () => Session.logout()
        },
        {
            icon: "restart_alt",
            label: "Restart",
            run: () => Session.reboot()
        },
        {
            icon: "power_settings_new",
            label: "Shut down",
            run: () => Session.poweroff()
        }
    ]

    name: "session"
    align: "middle"
    scrim: true
    contentWidth: buttons.implicitWidth + Style.gapXl * 2
    contentHeight: 210

    onOpened: keys.forceActiveFocus()
    // back to the first button once it's gone: done on open, the highlight slid over (with its
    // bounce) while the menu was still growing
    onHidden: current = 0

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
                root.actions[root.current].run();
            } else if (event.key === Qt.Key_Escape) {
                Ui.close();
            } else {
                return;
            }
            event.accepted = true;
        }
    }

    Column {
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

                    spacing: Style.gapSm

                    Rectangle {
                        width: 92
                        height: 92
                        radius: action.selected ? Style.radiusXl : width / 2
                        color: action.selected ? (action.index === 4 ? Colors.error : Colors.primary) : Colors.field
                        scale: area.held ? 0.9 : action.selected ? 1.06 : 1

                        Icon {
                            scale: 1 / parent.scale // the squish is for the circle; the icon stays sharp
                            anchors.centerIn: parent
                            icon: action.modelData.icon
                            size: 34
                            fill: action.selected ? 1 : 0
                            color: action.selected ? (action.index === 4 ? Colors.errorContent : Colors.primaryContent) : Colors.surfaceVariantContent
                        }

                        StateLayer {
                            id: area

                            radius: parent.radius
                            onPositionChanged: mouse => {
                                if (Ui.pointerMoved(area, mouse.x, mouse.y))
                                    root.current = action.index;
                            }
                            onClicked: action.modelData.run()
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
                        text: action.modelData.label
                        color: action.selected ? Colors.surfaceContent : Colors.surfaceVariantContent
                        font.weight: action.selected ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }
}
