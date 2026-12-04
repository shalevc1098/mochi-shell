pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.services
import qs.theme
import qs.components

// System tray. Left click activates, right click opens a Material menu, middle click is the
// app's secondary action, scrolling is forwarded to the app.
Item {
    id: root

    required property var bar

    implicitWidth: SystemTray.items.values.length > 0 ? row.implicitWidth + Style.gapXs * 2 : 0
    implicitHeight: bar.chipHeight

    Row {
        id: row

        x: Style.gapXs
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Repeater {
            model: SystemTray.items

            Rectangle {
                id: cell

                required property SystemTrayItem modelData
                readonly property bool menuOpen: Ui.isOpen("tray", root.bar.screen?.name) && Ui.trayItem === modelData

                width: root.bar.chipHeight
                height: width
                radius: width / 2
                color: menuOpen ? Colors.soft : Colors.alpha(Colors.soft, 0)
                scale: area.held ? 0.82 : 1

                function openMenu(): void {
                    // another icon's menu is open: switch to this one (toggling closed it)
                    if (Ui.isOpen("tray", root.bar.screen?.name) && Ui.trayItem !== modelData) {
                        Ui.trayItem = modelData;
                        Ui.open("tray", root.bar.screen.name, root.bar.rectOf(cell));
                        return;
                    }
                    Ui.trayItem = modelData;
                    root.bar.toggle("tray", cell);
                }

                AppIcon {
                    scale: 1 / cell.scale // the squish is for the circle; the icon stays sharp
                    anchors.centerIn: parent
                    implicitSize: root.bar.iconSize
                    name: cell.modelData.icon
                }

                Tooltip {
                    target: cell
                    text: cell.modelData.tooltipTitle || cell.modelData.title || ""
                    show: area.containsMouse && !cell.menuOpen && !area.pressed
                    above: !root.bar.atTop
                }

                StateLayer {
                    id: area

                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        const item = cell.modelData;
                        if (mouse.button === Qt.MiddleButton)
                            item.secondaryActivate();
                        else if (mouse.button === Qt.RightButton || item.onlyMenu)
                            item.hasMenu ? cell.openMenu() : item.activate();
                        else
                            item.activate();
                    }
                    onWheel: event => cell.modelData.scroll(event.angleDelta.y !== 0 ? event.angleDelta.y : event.angleDelta.x, event.angleDelta.y === 0)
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
        }
    }
}
