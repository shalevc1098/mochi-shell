pragma ComponentBehavior: Bound

import QtQuick
import qs.config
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
    property string widgetId: "" // set by the bar: its own settings (bar.widgets)

    // a column down a side bar
    readonly property bool vertical: bar.vertical
    readonly property real pad: root.bar.padFor(root.widgetId, Config.bar.trayPadding, 0)
    readonly property bool any: SystemTray.items.values.length > 0
    implicitWidth: !any ? 0 : vertical ? bar.chipHeight : row.implicitWidth + pad * 2
    implicitHeight: !any ? 0 : vertical ? row.implicitHeight + pad * 2 : bar.chipHeight

    Grid {
        id: row

        // one column down a side bar, else one long row (only the column count changes:
        // switching rows and columns together passed through a 1 x 1 grid)
        columns: root.vertical ? 1 : Math.max(1, SystemTray.items.values.length)
        x: root.vertical ? 0 : root.pad
        y: root.vertical ? root.pad : Math.floor(root.height / 2 + 0.5) - Math.floor(height / 2 + 0.5)
        spacing: root.bar.gapFor(root.widgetId, Config.bar.trayGap, 0)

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
                    implicitSize: root.bar.iconFor(root.widgetId)
                    name: cell.modelData.icon
                }

                Tooltip {
                    target: cell
                    text: cell.modelData.tooltipTitle || cell.modelData.title || ""
                    show: area.containsMouse && !cell.menuOpen && !area.pressed
                    side: root.bar.tooltipSide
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
