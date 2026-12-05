pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components

// Window switcher (Alt + Tab): the open windows as preview cards (or icons), the selected one
// highlighted. Bind Alt + Tab / Alt + Shift + Tab to `mochi ipc call switcher next` / `prev`;
// letting go of Alt switches (switcher.releaseToSwitch), as do Enter and a click. Tab / arrows
// move, Escape cancels. The list and order live in services/Switcher.qml.
Popout {
    id: root

    readonly property bool icons: Config.switcher.style === "icons"
    readonly property var windows: Switcher.windows
    readonly property int count: windows.length
    readonly property real gap: Style.gapMd
    readonly property real pad: Style.gapLg
    readonly property real cardW: icons ? 108 : Math.max(120, Config.switcher.cardWidth)
    readonly property real previewH: icons ? 64 : Math.round(cardW * 10 / 16)
    readonly property real titleH: Config.switcher.showTitles ? 24 : 0
    readonly property real cardH: previewH + titleH + Style.gapSm * 2
    // as many to a row as fit on the screen
    readonly property int columns: Math.max(1, Math.min(count, Math.floor((width * 0.92 - pad * 2 + gap) / (cardW + gap))))
    readonly property int rows: Math.max(1, Math.ceil(count / columns))

    name: "switcher"
    align: "middle"
    contentWidth: columns * cardW + (columns - 1) * gap + pad * 2
    contentHeight: rows * cardH + (rows - 1) * gap + pad * 2

    onOpened: keys.forceActiveFocus()

    Item {
        id: keys

        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Tab || event.key === Qt.Key_Right || event.key === Qt.Key_Down)
                Switcher.move(event.key === Qt.Key_Down ? root.columns : 1);
            else if (event.key === Qt.Key_Backtab || event.key === Qt.Key_Left || event.key === Qt.Key_Up)
                Switcher.move(event.key === Qt.Key_Up ? -root.columns : -1);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                Switcher.commit();
            else if (event.key === Qt.Key_Escape)
                Switcher.cancel();
            else
                return;
            event.accepted = true;
        }
        // letting go of the modifier that opened it (Alt, or Super for Super + Tab) switches
        Keys.onReleased: event => {
            if (Config.switcher.releaseToSwitch && [Qt.Key_Alt, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_AltGr].includes(event.key))
                Switcher.commit();
        }
    }

    MText {
        visible: root.count === 0
        anchors.centerIn: parent
        text: "No windows"
        color: Colors.surfaceVariantContent
    }

    Grid {
        x: root.pad
        y: root.pad
        columns: root.columns
        spacing: root.gap

        Repeater {
            model: root.windows

            Item {
                id: card

                required property var modelData
                required property int index
                readonly property bool selected: Switcher.index === index

                width: root.cardW
                height: root.cardH

                Rectangle {
                    anchors.fill: parent
                    radius: Style.radiusLg
                    color: card.selected ? Colors.selected : Colors.alpha(Colors.surfaceContent, hit.containsMouse ? 0.06 : 0)
                    scale: card.selected ? 1.03 : 1

                    Behavior on color {
                        CAnim {}
                    }
                    Behavior on scale {
                        Anim {
                            kind: "fast"
                        }
                    }
                }

                // the preview: a snapshot of the window, its icon until that's there
                ClippingRectangle {
                    id: preview

                    x: Style.gapSm
                    y: Style.gapSm
                    width: parent.width - Style.gapSm * 2
                    height: root.previewH
                    radius: Style.radiusMd
                    color: root.icons ? "transparent" : Colors.field

                    ScreencopyView {
                        id: cap

                        visible: !root.icons && hasContent
                        anchors.fill: parent
                        captureSource: !root.icons && root.active && card.modelData?.wayland ? card.modelData.wayland : null
                        live: false
                        constraintSize: Qt.size(width * 2, height * 2)
                    }

                    AppIcon {
                        anchors.centerIn: parent
                        visible: root.icons || !cap.hasContent
                        implicitSize: root.icons ? 56 : 48
                        name: Apps.iconFor(Apps.appIdOf(card.modelData))
                    }

                    // the app's icon on its preview
                    AppIcon {
                        visible: !root.icons && cap.hasContent
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.margins: Style.gapSm
                        implicitSize: 28
                        name: Apps.iconFor(Apps.appIdOf(card.modelData))
                    }
                }

                MText {
                    visible: Config.switcher.showTitles
                    x: Style.gapSm
                    anchors.top: preview.bottom
                    anchors.topMargin: 4
                    width: parent.width - Style.gapSm * 2
                    horizontalAlignment: root.icons ? Text.AlignHCenter : Text.AlignLeft
                    text: card.modelData?.title || Apps.appIdOf(card.modelData)
                    color: card.selected ? Colors.selectedContent : Colors.surfaceContent
                    font.pixelSize: Style.textSm
                    font.weight: card.selected ? Font.DemiBold : Font.Medium
                }

                MouseArea {
                    id: hit

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: mouse => {
                        if (Ui.pointerMoved(hit, mouse.x, mouse.y))
                            Switcher.index = card.index;
                    }
                    onClicked: {
                        Switcher.index = card.index;
                        Switcher.commit();
                    }
                }
            }
        }
    }
}
