pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Keybind cheatsheet with search. Type to filter, Escape to close.
Popout {
    id: root

    property string filter: ""
    readonly property var shown: Binds.binds.filter(b => !filter || `${b.keys.join(" ")} ${b.action}`.toLowerCase().includes(filter.toLowerCase()))
    readonly property var groups: ["Apps & commands", "Windows", "Workspaces", "Other"].filter(g => shown.some(b => b.group === g))

    name: "keybinds"
    align: "middle"
    scrim: true
    contentWidth: Config.panels.keybindsWidth
    contentHeight: Config.panels.keybindsHeight

    onOpened: {
        Binds.refresh();
        search.text = "";
        search.forceActiveFocus();
    }

    Item {
        id: header

        x: Style.gapLg
        y: Style.gapLg
        width: parent.width - Style.gapLg * 2
        height: 48

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: "Keybinds"
            font.pixelSize: Style.textXl
            font.weight: Font.DemiBold
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 320
            height: 44
            radius: 22
            color: Colors.field

            Icon {
                id: glass

                x: Style.gapMd
                anchors.verticalCenter: parent.verticalCenter
                icon: "search"
                size: 20
                color: Colors.primary
            }

            TextInput {
                id: search

                anchors.left: glass.right
                anchors.leftMargin: Style.gapSm
                anchors.right: parent.right
                anchors.rightMargin: Style.gapMd
                anchors.verticalCenter: parent.verticalCenter
                color: Colors.surfaceContent
                font.family: Style.font
                font.pixelSize: Style.textMd
                clip: true
                onTextChanged: root.filter = text
                Keys.onEscapePressed: Ui.close()

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text === ""
                    text: "Filter keys or actions"
                    color: Colors.surfaceVariantContent
                }
            }
        }
    }

    // runs to the panel's bottom edge, so cards scroll away under its rounded corner; the room
    // below the last card is inside the scrolled content (stopping short, the list was cut off
    // in a hard line above the edge and looked like it overflowed)
    Flickable {
        id: bindScroll

        anchors.top: header.bottom
        anchors.topMargin: Style.gapMd
        anchors.bottom: parent.bottom
        x: Style.gapLg
        width: parent.width - Style.gapLg * 2
        contentHeight: flow.implicitHeight + Style.gapLg
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        WheelScroll {
            flickable: bindScroll
        }

        Flow {
            id: flow

            width: parent.width
            spacing: Style.gapMd

            Repeater {
                model: root.groups

                Rectangle {
                    id: group

                    required property string modelData
                    readonly property var items: root.shown.filter(b => b.group === modelData)

                    width: (flow.width - Style.gapMd) / 2
                    height: groupCol.implicitHeight + Style.gapMd * 2
                    radius: Style.radiusLg
                    color: Colors.card

                    Column {
                        id: groupCol

                        x: Style.gapMd
                        y: Style.gapMd
                        width: parent.width - Style.gapMd * 2
                        spacing: 4

                        MText {
                            text: group.modelData
                            color: Colors.primary
                            font.weight: Font.DemiBold
                            bottomPadding: 4
                        }

                        Repeater {
                            model: group.items

                            Item {
                                id: bind

                                required property var modelData

                                width: groupCol.width
                                height: 30

                                Row {
                                    id: caps

                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 3

                                    Repeater {
                                        model: bind.modelData.keys

                                        Rectangle {
                                            required property string modelData

                                            height: 24
                                            width: Math.max(24, capText.implicitWidth + 12)
                                            radius: Style.radiusXs
                                            color: Colors.field
                                            border.width: 1
                                            border.color: Colors.outlineVariant

                                            MText {
                                                id: capText

                                                anchors.centerIn: parent
                                                text: parent.modelData
                                                font.pixelSize: Style.textXs
                                                font.weight: Font.DemiBold
                                            }
                                        }
                                    }
                                }

                                MText {
                                    anchors.left: caps.right
                                    anchors.leftMargin: Style.gapMd
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: bind.modelData.action
                                    color: Colors.surfaceVariantContent
                                    font.pixelSize: Style.textSm
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
