pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import Quickshell
import qs.services
import qs.theme
import qs.components

// Material-styled menu for tray apps, with submenus.
Popout {
    id: root

    readonly property real pad: Style.gapSm
    property var stack: []
    readonly property var menu: stack.length > 0 ? stack[stack.length - 1] : (Ui.trayItem?.menu ?? null)

    fallbackAlign: "right"
    name: "tray"
    contentWidth: Config.panels.trayMenuWidth
    contentHeight: list.implicitHeight + pad * 2
    radius: Style.radiusLg

    onOpened: stack = []

    Behavior on contentHeight {
        Anim {
            kind: "fast"
        }
    }

    QsMenuOpener {
        id: opener

        menu: root.menu
    }

    Column {
        id: list

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2

        Rectangle {
            visible: root.stack.length > 0
            width: parent.width
            height: visible ? 38 : 0
            radius: Style.radiusSm
            color: "transparent"

            StateLayer {
                onClicked: root.stack = root.stack.slice(0, -1)
            }

            IconLabel {
                x: Style.gapSm
                anchors.verticalCenter: parent.verticalCenter
                icon: "arrow_back"
                iconSize: 18
                text: "Back"
                font.weight: Font.Medium
            }
        }

        Repeater {
            model: opener.children

            Item {
                id: entry

                required property QsMenuEntry modelData

                width: list.width
                height: modelData.isSeparator ? 9 : 38

                Rectangle {
                    visible: entry.modelData.isSeparator
                    anchors.centerIn: parent
                    width: parent.width - Style.gapMd * 2
                    height: 1
                    color: Colors.outlineVariant
                }

                Rectangle {
                    visible: !entry.modelData.isSeparator
                    anchors.fill: parent
                    radius: Style.radiusSm
                    color: "transparent"
                    opacity: entry.modelData.enabled ? 1 : 0.4

                    StateLayer {
                        enabled: entry.modelData.enabled
                        onClicked: {
                            if (entry.modelData.hasChildren) {
                                root.stack = [...root.stack, entry.modelData];
                            } else {
                                entry.modelData.triggered();
                                Ui.close();
                            }
                        }
                    }

                    Row {
                        x: Style.gapSm
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - Style.gapSm * 2
                        spacing: Style.iconGap

                        Icon {
                            visible: entry.modelData.buttonType !== QsMenuButtonType.None
                            anchors.verticalCenter: parent.verticalCenter
                            size: 18
                            fill: 1
                            color: Colors.primary
                            icon: {
                                const on = entry.modelData.checkState === Qt.Checked;
                                if (entry.modelData.buttonType === QsMenuButtonType.RadioButton)
                                    return on ? "radio_button_checked" : "radio_button_unchecked";
                                return on ? "check_box" : "check_box_outline_blank";
                            }
                        }

                        AppIcon {
                            visible: entry.modelData.icon !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            implicitSize: 18
                            name: entry.modelData.icon
                            // not in the icon theme: an empty slot, so the text still lines up
                            fallback: ""
                            opacity: status === Image.Ready ? 1 : 0
                        }

                        MText {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 60
                            text: entry.modelData.text.replace(/_(?!_)/g, "")
                        }
                    }

                    Icon {
                        visible: entry.modelData.hasChildren
                        anchors.right: parent.right
                        anchors.rightMargin: Style.gapSm
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "chevron_right"
                        size: 18
                    }
                }
            }
        }
    }
}
