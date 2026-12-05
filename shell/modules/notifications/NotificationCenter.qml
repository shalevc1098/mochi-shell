pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Notification history (opened from the bell), newest first and grouped by app: an app with
// several shows its newest on top of a little stack, and its header expands the rest or clears
// them. Do not disturb and "clear all" in the header; cards can be dismissed one by one and the
// rest reflow with a spring.
Popout {
    id: root

    // [{ app, items }] newest app first, each app's notifications newest first
    readonly property var groups: {
        const map = new Map();
        for (const n of Notifs.list.slice().reverse()) {
            if (!map.has(n.appName))
                map.set(n.appName, []);
            map.get(n.appName).push(n);
        }
        return [...map].map(([app, items]) => ({
                    app,
                    items
                }));
    }
    property var expanded: ({})

    function toggleGroup(app: string): void {
        const e = Object.assign({}, expanded);
        e[app] = !e[app];
        expanded = e;
    }

    readonly property real pad: Style.gapMd
    readonly property real header: 48
    readonly property real listHeight: Notifs.count === 0 ? 150 : Math.min(cards.implicitHeight, 640)

    name: "notifications"
    fallbackAlign: "right"
    contentWidth: Config.notifications.panelWidth
    contentHeight: pad * 2 + header + Style.gapSm + listHeight

    Behavior on contentHeight {
        Anim {
            kind: "fast"
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: root.pad

        // header
        Item {
            id: top

            width: parent.width
            height: root.header

            Column {
                anchors.left: parent.left
                anchors.leftMargin: Style.gapXs
                anchors.right: actions.left
                anchors.verticalCenter: parent.verticalCenter

                MText {
                    text: "Notifications"
                    font.pixelSize: Style.textLg
                    font.weight: Font.DemiBold
                }

                MText {
                    text: Notifs.dnd ? "Do not disturb is on" : Notifs.count === 0 ? "Nothing new" : Notifs.count === 1 ? "1 notification" : `${Notifs.count} notifications`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
            }

            Row {
                id: actions

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.gapXs

                MButton {
                    visible: Notifs.count > 0
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Clear all"
                    icon: "clear_all"
                    variant: "text"
                    buttonHeight: 32
                    onClicked: Notifs.clear()
                }

                IconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    size: 36
                    icon: "do_not_disturb_on"
                    variant: "tonal"
                    toggled: Notifs.dnd
                    onClicked: Notifs.toggleDnd()
                }
            }
        }

        // empty state
        Column {
            visible: Notifs.count === 0
            anchors.horizontalCenter: parent.horizontalCenter
            y: top.height + Style.gapSm + (root.listHeight - height) / 2
            spacing: Style.gapSm

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                icon: Notifs.dnd ? "notifications_paused" : "done_all"
                size: 40
                color: Colors.primary
            }

            MText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Notifs.dnd ? "Only critical notifications will pop up" : "You're all caught up"
                color: Colors.surfaceVariantContent
            }
        }

        Flickable {
            id: flick

            visible: Notifs.count > 0
            y: top.height + Style.gapSm
            width: parent.width
            height: root.listHeight
            contentHeight: cards.implicitHeight
            clip: true
            boundsBehavior: Flickable.DragOverBounds

            Column {
                id: cards

                width: flick.width
                spacing: Style.gapSm

                Repeater {
                    model: ScriptModel {
                        values: root.groups
                        objectProp: "app"
                    }

                    Column {
                        id: group

                        required property var modelData
                        readonly property var items: modelData.items
                        readonly property bool many: items.length > 1
                        readonly property bool open: many && (root.expanded[modelData.app] ?? false)

                        width: cards.width
                        spacing: Style.gapXs

                        // app header (only for apps with more than one)
                        Item {
                            visible: group.many
                            width: parent.width
                            height: 32

                            AppIcon {
                                id: groupIcon

                                anchors.left: parent.left
                                anchors.leftMargin: Style.gapXs
                                anchors.verticalCenter: parent.verticalCenter
                                readonly property string symbol: (group.items[0]?.appIcon ?? "").startsWith("symbol:") ? group.items[0].appIcon.slice(7) : ""

                                implicitSize: 18
                                name: symbol ? "" : group.items[0]?.appIcon ?? ""
                                fallback: ""
                                visible: status === Image.Ready
                            }
                            Icon {
                                id: groupSymbol

                                visible: groupIcon.symbol !== ""
                                anchors.left: parent.left
                                anchors.leftMargin: Style.gapXs
                                anchors.verticalCenter: parent.verticalCenter
                                icon: groupIcon.symbol
                                size: 18
                                fill: 1
                                color: Colors.primary
                            }
                            MText {
                                id: groupName

                                anchors.left: groupIcon.visible ? groupIcon.right : groupSymbol.visible ? groupSymbol.right : parent.left
                                anchors.leftMargin: Style.gapSm
                                anchors.verticalCenter: parent.verticalCenter
                                text: group.modelData.app
                                font.pixelSize: Style.textSm
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                anchors.left: groupName.right
                                anchors.leftMargin: Style.gapSm
                                anchors.verticalCenter: parent.verticalCenter
                                width: Math.max(20, countText.implicitWidth + 10)
                                height: 20
                                radius: 10
                                color: Colors.soft

                                MText {
                                    id: countText

                                    anchors.centerIn: parent
                                    optical: true
                                    text: group.items.length
                                    color: Colors.softContent
                                    font.pixelSize: Style.textXs
                                    font.weight: Font.DemiBold
                                }
                            }
                            Row {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter

                                IconButton {
                                    size: 28
                                    icon: "expand_more"
                                    rotation: group.open ? 180 : 0
                                    onClicked: root.toggleGroup(group.modelData.app)

                                    Behavior on rotation {
                                        Anim {
                                            kind: "fast"
                                        }
                                    }
                                }
                                IconButton {
                                    size: 28
                                    icon: "close"
                                    onClicked: Notifs.clearApp(group.modelData.app)
                                }
                            }

                            TapHandler {
                                onTapped: root.toggleGroup(group.modelData.app)
                            }
                        }

                        // the cards; collapsed, the ones underneath peek out below the newest like a
                        // stack (whole card shapes, narrower and lower, behind it; click to expand).
                        // Hovering the stack fans them out from under it with a spring (sliding down
                        // and tilting) while the top card lifts a little.
                        Item {
                            id: stack

                            readonly property int behind: group.many && !group.open ? Math.min(2, group.items.length - 1) : 0
                            property real spread: stackHover.hovered && behind > 0 ? 1 : 0

                            width: parent.width
                            height: list.height + behind * (6 + 10 * spread)

                            Behavior on spread {
                                Anim {
                                    kind: "spatial"
                                }
                            }

                            HoverHandler {
                                id: stackHover
                            }

                            Repeater {
                                model: stack.behind

                                Rectangle {
                                    required property int index

                                    x: (index + 1) * (10 - 4 * stack.spread)
                                    y: (index + 1) * (6 + 10 * stack.spread)
                                    z: -index - 1
                                    // stack, not parent: parent is null for a moment while a group is cleared
                                    width: stack.width - x * 2
                                    height: list.height
                                    radius: Style.radiusLg
                                    // fanned out like a hand of cards
                                    rotation: stack.spread * (index === 0 ? -1.6 : 2.2)
                                    antialiasing: true
                                    // opaque, fading toward the panel the further back it sits (less so
                                    // while slid out, so they show)
                                    color: Qt.tint(Colors.card, Colors.alpha(Colors.panel, (0.4 + index * 0.25) * (1 - 0.5 * stack.spread)))

                                    TapHandler {
                                        onTapped: root.toggleGroup(group.modelData.app)
                                    }
                                }
                            }

                            Column {
                                id: list

                                width: parent.width
                                y: -2 * stack.spread
                                spacing: Style.gapSm

                                Repeater {
                                    model: ScriptModel {
                                        values: group.open ? group.items : group.items.slice(0, 1)
                                    }

                                    NotificationCard {
                                        required property var modelData

                                        width: cards.width
                                        notif: modelData
                                    }
                                }

                                move: Transition {
                                    Anim {
                                        property: "y"
                                        kind: "fast"
                                    }
                                }
                            }
                        }
                    }
                }

                move: Transition {
                    Anim {
                        property: "y"
                        kind: "fast"
                    }
                }
            }
        }
    }
}
