pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components

// App launcher. Type to fuzzy-search apps; "=" or plain math is a calculator, ">" runs a command,
// ";" searches the clipboard history (Ctrl+P pins an entry, Shift+Delete removes one), "/" finds
// files (Shift+Enter opens the folder one is in).
// The panel's height springs with the number of results.
Popout {
    id: root

    property string query: ""
    readonly property var results: Apps.search(query)
    readonly property int shownRows: Math.min(results.length, Config.launcher.maxResults)
    readonly property real rowHeight: Config.launcher.rowHeight
    property int current: 0

    // When the results change under the same query (a deleted clipboard entry, a window renamed),
    // the list resets its own index to the top without asking: the highlight showed row 1 while
    // Enter used the old row. Put them back in step (clamped to what's left).
    // It goes back to the top too, in the middle of scrolling it when a window's title changed: it
    // stays where it was, and goes on to where the wheel was taking it.
    property string listed: "" // the query the list shows
    onResultsChanged: {
        const y = list.contentY, goal = wheel.driving ? wheel.goal : y, same = listed === query;
        listed = query;
        list.model = results;
        if (same) {
            list.forceLayout();
            list.contentY = wheel.clamp(y);
            wheel.glide(goal);
        } else {
            list.positionViewAtBeginning();
        }
        Qt.callLater(() => {
            const c = Math.max(0, Math.min(current, results.length - 1));
            current = -1;
            current = c;
        });
    }

    // Up / down: the row comes into view. Not when the pointer picks one: at the list's edge that
    // pulled the list back while the wheel was scrolling it.
    // Around the list's end the highlight jumps with it: sliding back past every row, it was out of
    // view for a third of a second, which looked like the list had stopped.
    property bool wrapping: false
    function pick(index: int): void {
        wrapping = Math.abs(index - current) > 1;
        current = index;
        wrapping = false;
        list.positionViewAtIndex(index, ListView.Contain);
    }

    name: "launcher"
    align: "center"
    contentWidth: Config.launcher.width
    contentHeight: Style.gapMd * 2 + 52 + (shownRows > 0 ? Style.gapSm + shownRows * rowHeight : 0)

    function activate(index: int): void {
        const r = results[index];
        if (!r)
            return;
        if (r.kind === "hint")
            return;
        if (r.kind === "app")
            Apps.launch(r.app);
        else if (r.kind === "file")
            Files.open(r.path, false);
        else if (r.kind === "calc")
            Quickshell.clipboardText = r.value;
        else if (r.kind === "emoji") {
            Quickshell.clipboardText = r.value;
            Emoji.used(r.value);
        }
        else if (r.kind === "command")
            Apps.run(r.command);
        else if (r.kind === "clip") {
            // copies it, and pastes it where you were (clipboard.autoPaste); closes the launcher
            Clip.choose(r.entry);
            return;
        }
        else if (r.kind === "window")
            Apps.focusWindow(r.toplevel);
        else if (r.kind === "web")
            Apps.openWeb(r.query);
        else if (r.kind === "appAction")
            Apps.launchAction(r.app, r.desktopAction);
        else if (r.kind === "action") {
            Ui.close();
            r.action.run();
            return;
        }
        Ui.close();
    }

    readonly property bool clipMode: query.startsWith(";")

    // only the open launcher says (each monitor has one; a closed one's old text set it wrong)
    onClipModeChanged: {
        if (open)
            Ui.launcherClip = clipMode;
        if (clipMode)
            Clip.refresh();
    }

    // asked for clipboard history while already open: switch to it (it used to be taken up only
    // on the next open, which then started in clipboard mode by surprise)
    Connections {
        target: Ui

        function onLauncherPrefixChanged(): void {
            if (root.open && Ui.launcherPrefix !== "") {
                input.text = Ui.launcherPrefix;
                Ui.launcherPrefix = "";
            }
        }
    }
    onQueryChanged: {
        current = 0;
        Files.find(Config.launcher.files && query.startsWith("/") ? query.slice(1) : "");
    }
    onOpened: {
        Emoji.load(); // the emoji list loads on first use; start it before ":" is typed
        input.text = Ui.launcherPrefix;
        Ui.launcherPrefix = "";
        Ui.launcherClip = clipMode;
        if (clipMode)
            Clip.refresh(); // (reopened before the old text was cleared, clipMode didn't change)
        current = 0;
        list.positionViewAtBeginning();
        input.forceActiveFocus();
    }
    // the old search goes with it: opened on the clipboard twice in a row, the list was the old one,
    // and a closed launcher kept searching again as windows and apps changed
    onHidden: input.text = ""

    Spring on contentHeight {
        kind: "fast"
    }

    Item {
        anchors.fill: parent
        anchors.margins: Style.gapMd

        // search field
        Rectangle {
            id: field

            width: parent.width
            height: 52
            radius: height / 2
            color: Colors.field

            Icon {
                id: searchIcon

                anchors.left: parent.left
                anchors.leftMargin: Style.gapLg
                anchors.verticalCenter: parent.verticalCenter
                icon: root.clipMode ? "content_paste_search" : root.query.startsWith(">") ? "terminal" : root.query.startsWith("=") ? "calculate" : root.query.startsWith("?") ? "travel_explore" : root.query.startsWith(":") ? "mood" : root.query.startsWith("/") && Config.launcher.files ? "folder_open" : "search"
                size: 22
                color: Colors.primary
            }

            TextInput {
                id: input

                anchors.left: searchIcon.right
                anchors.leftMargin: Style.gapMd
                anchors.right: parent.right
                anchors.rightMargin: Style.gapLg
                anchors.verticalCenter: parent.verticalCenter
                color: Colors.surfaceContent
                selectionColor: Colors.primary
                selectedTextColor: Colors.primaryContent
                font.family: Style.font
                font.pixelSize: Style.textLg
                clip: true
                focus: true
                onTextChanged: root.query = text

                Keys.onPressed: event => {
                    const n = root.results.length;
                    if (event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier)) || (event.key === Qt.Key_J && event.modifiers & Qt.ControlModifier)) {
                        root.pick(n ? (root.current + 1) % n : 0);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || (event.key === Qt.Key_K && event.modifiers & Qt.ControlModifier)) {
                        root.pick(n ? (root.current - 1 + n) % n : 0);
                        event.accepted = true;
                    } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && event.modifiers & Qt.ShiftModifier && root.results[root.current]?.kind === "file") {
                        Files.open(root.results[root.current].path, true);
                        Ui.close();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                        root.activate(root.current);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier && root.clipMode) {
                        const r = root.results[root.current];
                        if (r?.entry)
                            Clip.togglePin(r.entry);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Delete && event.modifiers & Qt.ShiftModifier && root.clipMode) {
                        const r = root.results[root.current];
                        if (r?.entry)
                            Clip.remove(r.entry);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        Ui.close();
                        event.accepted = true;
                    }
                }

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === ""
                    text: `Apps, windows, actions   = math   > run   ; clipboard   : emoji${Config.launcher.files ? "   / files" : ""}   ? web`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textLg
                }
            }
        }

        ListView {
            id: list

            anchors.top: field.bottom
            anchors.topMargin: Style.gapSm
            width: parent.width
            height: root.shownRows * root.rowHeight
            clip: true
            currentIndex: root.current
            boundsBehavior: Flickable.DragOverBounds
            highlightFollowsCurrentItem: false

            highlight: Rectangle {
                width: list.width
                height: root.rowHeight
                y: list.currentItem?.y ?? 0
                radius: Style.radiusLg
                color: Colors.selected

                Spring on y {
                    enabled: !root.wrapping
                    kind: "fast"
                }
            }

            delegate: Item {
                id: row

                required property var modelData
                required property int index
                readonly property bool selected: index === root.current

                // whether the highlight is behind `item`'s middle now: it slides to the selected row,
                // and text colored as soon as its row was picked was unreadable until it got there
                function lit(item: Item): bool {
                    const at = list.highlightItem ? list.highlightItem.y - y : NaN;
                    const mid = (item === line ? 0 : line.y + labels.y) + item.y + item.height / 2;
                    return mid >= at && mid < at + height;
                }

                width: list.width
                height: root.rowHeight

                Row {
                    id: line

                    anchors.left: parent.left
                    anchors.leftMargin: Style.gapMd
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapMd
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.rowGap

                    Item {
                        width: 36
                        height: 36
                        anchors.verticalCenter: parent.verticalCenter

                        AppIcon {
                            visible: ["app", "window", "appAction"].includes(row.modelData.kind)
                            anchors.fill: parent
                            implicitSize: 36
                            name: ["app", "window", "appAction"].includes(row.modelData.kind) ? row.modelData.icon : ""
                            instant: true
                            scale: row.selected ? 1.08 : 1

                            Behavior on scale {
                                Anim {
                                    kind: "fast"
                                }
                            }
                        }

                        ClippingRectangle {
                            visible: row.modelData.kind === "clip" && row.modelData.entry.image
                            anchors.fill: parent
                            radius: Style.radiusXs
                            color: Colors.field

                            Image {
                                id: thumb

                                readonly property var entry: row.modelData.kind === "clip" && row.modelData.entry.image ? row.modelData.entry : null
                                // a strip (a line of text, a banner) cropped to a square shows only its blank middle
                                readonly property bool strip: !!entry && entry.height > 0 && (entry.width / entry.height > 2.5 || entry.width / entry.height < 0.4)

                                anchors.fill: parent
                                // thumbnails are decoded in the background; load each once it's there
                                source: entry && (Clip.decoded[entry.id] || entry.pinned) ? `file://${entry.path}` : ""
                                fillMode: strip ? Image.PreserveAspectFit : Image.PreserveAspectCrop
                                sourceSize: strip ? Qt.size(144, 144) : Qt.size(96, 96)
                                asynchronous: true
                                cache: false
                            }
                        }

                        MText {
                            visible: row.modelData.kind === "emoji"
                            anchors.centerIn: parent
                            text: visible ? row.modelData.icon : ""
                            font.pixelSize: 26
                            scale: row.selected ? 1.12 : 1

                            Behavior on scale {
                                Anim {
                                    kind: "fast"
                                }
                            }
                        }

                        Rectangle {
                            visible: !["app", "window", "appAction", "emoji"].includes(row.modelData.kind) && !(row.modelData.kind === "clip" && row.modelData.entry.image)
                            anchors.fill: parent
                            radius: Style.radiusSm
                            color: Colors.tertiaryContainer

                            Icon {
                                anchors.centerIn: parent
                                icon: row.modelData.icon
                                color: Colors.tertiaryContainerContent
                                size: 22
                            }
                        }
                    }

                    Column {
                        id: labels

                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 36 - Style.gapMd - (row.modelData.kind === "clip" ? 40 : 0)

                        MText {
                            id: titleText

                            width: parent.width
                            text: row.modelData.title
                            font.pixelSize: row.modelData.kind === "calc" ? Style.textXl : Style.textMd
                            font.weight: Font.Medium
                            fades: false // (the highlight may be past before a fade ends)
                            color: row.lit(titleText) ? Colors.selectedContent : Colors.surfaceContent
                        }

                        MText {
                            id: noteText

                            width: parent.width
                            visible: text !== ""
                            text: row.modelData.subtitle
                            font.pixelSize: Style.textSm
                            fades: false
                            color: row.lit(noteText) ? Colors.selectedContent : Colors.surfaceVariantContent
                            opacity: 0.85
                        }
                    }
                }

                MouseArea {
                    id: hover

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: mouse => {
                        if (Ui.pointerMoved(hover, mouse.x, mouse.y))
                            root.current = row.index;
                    }
                    onClicked: root.activate(row.index)
                }

                // a clipboard entry's pin (shown on the pinned ones, and the one you're on)
                IconButton {
                    readonly property bool isPinned: row.modelData.kind === "clip" && Clip.pinned(row.modelData.entry)

                    visible: row.modelData.kind === "clip" && (isPinned || row.selected)
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapMd
                    anchors.verticalCenter: parent.verticalCenter
                    size: 32
                    icon: "keep"
                    toggled: isPinned
                    contentColor: row.lit(line) ? Colors.selectedContent : Colors.surfaceVariantContent
                    onClicked: Clip.togglePin(row.modelData.entry)
                }
            }

            WheelScroll {
                id: wheel

                flickable: list
            }
        }
    }

    // Decode every app icon once, shortly after startup, and keep them referenced so the
    // launcher's icons come straight from the image cache.
    Timer {
        id: warm

        interval: 2500
        running: true
        onTriggered: preload.active = true
    }

    Loader {
        id: preload

        active: false
        visible: false
        sourceComponent: Item {
            Repeater {
                model: Apps.apps

                AppIcon {
                    required property var modelData

                    implicitSize: 36
                    name: modelData.icon
                }
            }
        }
    }
}
