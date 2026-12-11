pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components
import qs.modules.settings

// Wallpaper grid. Click a picture to apply it (colors follow); arrows + Enter work too.
Popout {
    id: root

    readonly property int columns: Math.max(2, Config.wallpaper.columns)
    readonly property real pad: Style.gapLg
    readonly property real cellW: (fw - pad * 2) / columns - Style.gapSm
    readonly property real cellH: cellW * 9 / 16
    // how far a card under the pointer grows past its cell (scale 1.03, plus its border): the grid
    // clips a little outside its cards, else the first column and the top row were cut off on hover
    readonly property real room: Math.ceil(cellW * 0.03 / 2) + 3
    // decode size, from the fixed panel width so pictures never re-decode while it animates
    readonly property size thumbSize: {
        const w = Math.max(64, (contentWidth - pad * 2) / columns - Style.gapSm);
        return Qt.size(Math.round(w * 2), Math.round(w * 2 * 9 / 16));
    }
    property int current: 0
    // the screen a pick goes to ("" = every screen)
    readonly property string target: Config.wallpaper.perMonitor && Quickshell.screens.length > 1 ? screenName : ""

    name: "wallpaper"
    align: "center"
    contentWidth: Config.wallpaper.pickerWidth
    contentHeight: Config.wallpaper.pickerHeight

    onOpened: {
        // made when it opens (a PanelSlot): start on the picture that's up
        current = Math.max(0, Wall.files.indexOf(Wall.forScreen(screenName)));
        grid.positionViewAtIndex(current, GridView.Center);
        Wall.refresh();
        keys.forceActiveFocus();
    }

    Connections {
        target: Wall

        function onFilesChanged(): void {
            root.current = Math.max(0, Wall.files.indexOf(Wall.forScreen(root.screenName)));
            // centered, not just brought into view: at the edge it left a sliver of the next row
            // under it, which looked like a stray line
            grid.positionViewAtIndex(root.current, GridView.Center);
        }
    }

    Item {
        id: keys

        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const n = Wall.files.length;
            if (!n)
                return;
            if (event.key === Qt.Key_Right)
                root.current = Math.min(n - 1, root.current + 1);
            else if (event.key === Qt.Key_Left)
                root.current = Math.max(0, root.current - 1);
            else if (event.key === Qt.Key_Down)
                root.current = Math.min(n - 1, root.current + root.columns);
            else if (event.key === Qt.Key_Up)
                root.current = Math.max(0, root.current - root.columns);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                Wall.set(Wall.files[root.current], root.target);
            else if (event.key === Qt.Key_Escape)
                Ui.close();
            else
                return;
            grid.positionViewAtIndex(root.current, GridView.Contain);
            event.accepted = true;
        }
    }

    Item {
        id: header

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        height: 40

        Column {
            anchors.verticalCenter: parent.verticalCenter

            MText {
                text: "Wallpapers"
                font.pixelSize: Style.textXl
                font.weight: Font.DemiBold
            }
            MText {
                text: `${Wall.files.length} in ${Config.wallpaper.dir}`
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textSm
            }
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.gapXs

            Choice {
                anchors.verticalCenter: parent.verticalCenter
                visible: Quickshell.screens.length > 1
                value: Config.wallpaper.perMonitor
                options: [
                    {
                        value: false,
                        label: "All screens"
                    },
                    {
                        value: true,
                        label: "This screen"
                    }
                ]
                onPicked: v => Config.wallpaper.perMonitor = v
            }
            MButton {
                text: "Surprise me"
                icon: "shuffle"
                variant: "tonal"
                onClicked: Wall.random(root.target)
            }
            MButton {
                text: "Open folder"
                icon: "folder_open"
                variant: "text"
                onClicked: {
                    Quickshell.execDetached(["xdg-open", Wall.dir]);
                    Ui.close();
                }
            }
        }
    }

    GridView {
        id: grid

        anchors.top: header.bottom
        anchors.topMargin: Style.gapLg - root.room
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pad - root.room
        x: root.pad - root.room
        width: parent.width - root.pad * 2 + root.room * 2
        leftMargin: root.room
        rightMargin: root.room
        topMargin: root.room
        bottomMargin: root.room
        cellWidth: (width - root.room * 2) / root.columns
        cellHeight: root.cellH + Style.gapSm
        clip: true
        boundsBehavior: Flickable.DragOverBounds
        model: Wall.files

        MText {
            anchors.centerIn: parent
            visible: Wall.files.length === 0
            text: "No pictures found. Set wallpaper.dir in settings."
            color: Colors.surfaceVariantContent
        }

        delegate: Item {
            id: cell

            required property string modelData
            required property int index
            readonly property bool applied: modelData === Wall.forScreen(root.screenName)
            readonly property bool focused: index === root.current

            width: root.cellW
            height: root.cellH

            ClippingRectangle {
                anchors.fill: parent
                radius: cell.applied ? Style.radiusXl : Style.radiusMd
                color: Colors.field
                // pops under the pointer only: the keyboard-focused card (the current wallpaper when
                // it opens) has its outline, and scaled it sat past its cell and the grid's edge
                scale: hit.pressed ? 0.93 : hit.containsMouse ? 1.03 : 1
                border.width: cell.applied ? 3 : cell.focused ? 2 : 0
                border.color: cell.applied ? Colors.primary : Colors.outline
                contentUnderBorder: true

                // Cached thumbnail when there is one; otherwise the picture itself, which is then
                // saved as a thumbnail for next time.
                Image {
                    id: pic

                    // decided once, so a thumbnail saved later doesn't swap (and re-fade) the picture
                    property bool useThumb: false

                    Component.onCompleted: useThumb = Wall.hasThumb(cell.modelData)
                    anchors.fill: parent
                    source: useThumb ? `file://${Wall.thumbFor(cell.modelData)}` : cell.modelData ? `file://${cell.modelData}` : ""
                    sourceSize: root.thumbSize
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    opacity: status === Image.Ready ? 1 : 0
                    onStatusChanged: {
                        if (status === Image.Error && useThumb)
                            useThumb = false;
                        else if (status === Image.Ready && !useThumb)
                            saveThumb.restart();
                    }

                    Timer {
                        id: saveThumb

                        interval: 600
                        onTriggered: {
                            if (pic.width < 32 || pic.status !== Image.Ready || !root.open || !pic.Window.window)
                                return;
                            const path = cell.modelData;
                            pic.grabToImage(r => {
                                if (r.saveToFile(Wall.thumbFor(path)))
                                    Wall.thumbSaved(path);
                            }, root.thumbSize);
                        }
                    }

                    Behavior on opacity {
                        Anim {
                            kind: "effect"
                        }
                    }
                }

                Rectangle {
                    visible: cell.applied
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Style.gapSm
                    width: 28
                    height: 28
                    radius: 14
                    color: Colors.primary

                    Icon {
                        anchors.centerIn: parent
                        icon: "check"
                        size: 18
                        weight: 600
                        color: Colors.primaryContent
                    }
                }

                Behavior on scale {
                    Anim {
                        kind: "fast"
                    }
                }
                Behavior on radius {
                    Anim {
                        kind: "fast"
                    }
                }
            }

            MouseArea {
                id: hit

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onPositionChanged: mouse => {
                    if (Ui.pointerMoved(hit, mouse.x, mouse.y))
                        root.current = cell.index;
                }
                onClicked: Wall.set(cell.modelData, root.target)
            }
        }
    }
}
