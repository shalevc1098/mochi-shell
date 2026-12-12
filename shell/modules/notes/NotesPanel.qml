pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// To-dos and quick notes, Google Keep style. To-do: type and Enter to add, tick to finish (done
// ones fold away under "Done"), click a task to edit it. Notes: tinted cards edited in place,
// pinned ones first. Opened from the bar's notes chip or `mochi ipc call notes toggle`.
Popout {
    id: root

    readonly property real pad: Style.gapLg
    readonly property string page: Ui.notesPage || "todo"
    property bool showDone: false
    property string focusNote: "" // a note just made, to type into right away

    // the card tints, matching Notes' `tone`
    function tone(i: int): color {
        return [Colors.card, Colors.primaryContainer, Colors.secondaryContainer, Colors.tertiaryContainer, Colors.errorContainer][i] ?? Colors.card;
    }
    function toneContent(i: int): color {
        return [Colors.surfaceContent, Colors.primaryContainerContent, Colors.secondaryContainerContent, Colors.tertiaryContainerContent, Colors.errorContainerContent][i] ?? Colors.surfaceContent;
    }

    name: "notes"
    fallbackAlign: "right"
    contentWidth: Config.panels.notesWidth
    contentHeight: Math.min(Config.panels.notesHeight, body.implicitHeight + pad * 2)

    onOpened: {
        Notes.dropEmpty(); // empty notes from last time (by now anything typed is saved)
        if (page === "todo")
            focusTimer.restart();
    }

    Spring on contentHeight {
        kind: "fast"
    }

    Timer {
        id: focusTimer

        interval: 60
        onTriggered: root.focusAdd()
    }
    signal focusAdd

    Column {
        id: body

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        spacing: Style.gapLg

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Style.gapXs

            Repeater {
                model: [
                    {
                        page: "todo",
                        icon: "checklist",
                        label: Notes.openTodos.length ? `To-do · ${Notes.openTodos.length}` : "To-do"
                    },
                    {
                        page: "notes",
                        icon: "sticky_note_2",
                        label: "Notes"
                    }
                ]

                MButton {
                    required property var modelData

                    text: modelData.label
                    icon: modelData.icon
                    variant: root.page === modelData.page ? "filled" : "tonal"
                    onClicked: {
                        Ui.notesPage = modelData.page;
                        if (modelData.page === "todo")
                            focusTimer.restart();
                    }
                }
            }
        }

        Loader {
            width: parent.width
            sourceComponent: root.page === "notes" ? notesPage : todoPage
        }
    }

    // a round tick box
    component Check: Rectangle {
        id: check

        property bool checked: false
        signal toggled

        width: 24
        height: 24
        radius: 12
        color: checked ? Colors.primary : Colors.alpha(Colors.primary, 0)
        border.width: checked ? 0 : 2
        border.color: Colors.outline

        Behavior on color {
            CAnim {}
        }

        Icon {
            anchors.centerIn: parent
            icon: "check"
            size: 18
            color: Colors.primaryContent
            scale: check.checked ? 1 : 0.3
            opacity: check.checked ? 1 : 0

            Behavior on scale {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on opacity {
                Anim {
                    kind: "effectFast"
                }
            }
        }

        StateLayer {
            anchors.margins: -6
            radius: 18
            color: Colors.primary
            onClicked: check.toggled()
        }
    }

    // ---------------------------------------------------------------- to-do
    Component {
        id: todoPage

        Column {
            spacing: Style.gapSm

            // add a task
            Rectangle {
                width: parent.width
                height: 48
                radius: height / 2
                color: Colors.field
                border.width: add.activeFocus ? 2 : 0
                border.color: Colors.primary

                Icon {
                    id: plus

                    x: Style.gapLg
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "add_task"
                    size: 22
                    color: Colors.surfaceVariantContent
                }

                TextInput {
                    id: add

                    anchors.left: plus.right
                    anchors.leftMargin: Style.gapMd
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapLg
                    anchors.verticalCenter: parent.verticalCenter
                    color: Colors.surfaceContent
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.primaryContent
                    font.family: Style.font
                    font.pixelSize: Style.textMd
                    clip: true
                    onAccepted: {
                        Notes.addTodo(text);
                        text = "";
                    }
                    Keys.onEscapePressed: Ui.close()

                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: add.text === ""
                        text: "Add a task"
                        color: Colors.surfaceVariantContent
                    }

                    Connections {
                        target: root

                        function onFocusAdd(): void {
                            add.forceActiveFocus();
                        }
                    }
                }
            }

            Column {
                width: parent.width
                spacing: Style.gapSm
                visible: Notes.todos.length === 0

                Item {
                    width: 1
                    height: Style.gapMd
                }
                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "task_alt"
                    size: 40
                    color: Colors.primary
                }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Nothing to do"
                    color: Colors.surfaceVariantContent
                }
            }

            Flickable {
                id: listScroll

                width: parent.width
                height: Math.min(lists.implicitHeight, 480)
                contentHeight: lists.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                WheelScroll {
                    flickable: listScroll
                }

                Column {
                    id: lists

                    width: parent.width

                    Repeater {
                        model: ScriptModel {
                            values: Notes.openTodos
                            objectProp: "id"
                        }

                        TodoRow {}
                    }

                    // done ones, folded
                    Item {
                        visible: Notes.doneTodos.length > 0
                        width: parent.width
                        height: 44

                        MButton {
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: `Done · ${Notes.doneTodos.length}`
                            icon: root.showDone ? "expand_less" : "expand_more"
                            variant: "text"
                            buttonHeight: 32
                            onClicked: root.showDone = !root.showDone
                        }
                        MButton {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Clear"
                            icon: "delete_sweep"
                            variant: "text"
                            buttonHeight: 32
                            onClicked: Notes.clearDone()
                        }
                    }

                    Repeater {
                        model: ScriptModel {
                            values: root.showDone ? Notes.doneTodos : []
                            objectProp: "id"
                        }

                        TodoRow {}
                    }
                }
            }
        }
    }

    component TodoRow: Item {
        id: row

        required property var modelData

        width: parent?.width ?? 0
        height: Math.max(44, label.implicitHeight + Style.gapMd)

        HoverHandler {
            id: rowHover
        }

        Check {
            id: tick

            x: Style.gapSm
            anchors.verticalCenter: parent.verticalCenter
            checked: row.modelData.done
            onToggled: Notes.toggleTodo(row.modelData.id)
        }

        // click to edit; Enter or clicking away keeps it
        TextInput {
            id: label

            anchors.left: tick.right
            anchors.leftMargin: Style.gapMd
            anchors.right: remove.left
            anchors.rightMargin: Style.gapSm
            anchors.verticalCenter: parent.verticalCenter
            wrapMode: TextInput.Wrap
            color: row.modelData.done ? Colors.surfaceVariantContent : Colors.surfaceContent
            selectionColor: Colors.primary
            selectedTextColor: Colors.primaryContent
            font.family: Style.font
            font.pixelSize: Style.textMd
            font.strikeout: row.modelData.done
            Component.onCompleted: text = row.modelData.text
            onEditingFinished: {
                if (text.trim() === "")
                    Notes.removeTodo(row.modelData.id);
                else if (text !== row.modelData.text)
                    Notes.setTodo(row.modelData.id, {
                        text: text.trim()
                    });
            }
        }

        IconButton {
            id: remove

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            size: 32
            icon: "close"
            opacity: rowHover.hovered ? 1 : 0
            onClicked: Notes.removeTodo(row.modelData.id)

            Behavior on opacity {
                Anim {
                    kind: "effectFast"
                }
            }
        }
    }

    // ---------------------------------------------------------------- notes
    Component {
        id: notesPage

        Column {
            spacing: Style.gapMd

            MButton {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "New note"
                icon: "note_add"
                variant: "tonal"
                onClicked: root.focusNote = Notes.addNote("")
            }

            Column {
                width: parent.width
                spacing: Style.gapSm
                visible: Notes.notes.length === 0

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    icon: "lightbulb"
                    size: 40
                    color: Colors.primary
                }
                MText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Notes you write show up here"
                    color: Colors.surfaceVariantContent
                }
            }

            Flickable {
                id: cardScroll

                width: parent.width
                height: Math.min(cards.implicitHeight, 520)
                contentHeight: cards.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                WheelScroll {
                    flickable: cardScroll
                }

                Column {
                    id: cards

                    width: parent.width
                    spacing: Style.gapSm

                    Repeater {
                        model: ScriptModel {
                            values: Notes.sortedNotes
                            objectProp: "id"
                        }

                        Rectangle {
                            id: card

                            required property var modelData
                            readonly property color ink: root.toneContent(modelData.tone)

                            width: cards.width
                            height: edit.implicitHeight + footer.height + Style.gapMd * 2 + Style.gapXs
                            radius: Style.radiusLg
                            color: root.tone(card.modelData.tone)
                            border.width: card.modelData.tone === 0 ? Colors.lineWidth : 0
                            border.color: Colors.line

                            Behavior on color {
                                CAnim {}
                            }

                            TextEdit {
                                id: edit

                                x: Style.gapMd
                                y: Style.gapMd
                                width: parent.width - Style.gapMd * 2
                                wrapMode: TextEdit.Wrap
                                color: card.ink
                                selectionColor: Colors.primary
                                selectedTextColor: Colors.primaryContent
                                font.family: Style.font
                                font.pixelSize: Style.textMd
                                Component.onCompleted: {
                                    text = card.modelData.text;
                                    if (root.focusNote === card.modelData.id) {
                                        forceActiveFocus();
                                        root.focusNote = "";
                                    }
                                }
                                // the card can be made before focusNote names it (addNote returns the id
                                // after the list already changed)
                                Connections {
                                    target: root

                                    function onFocusNoteChanged(): void {
                                        if (root.focusNote === card.modelData.id) {
                                            edit.forceActiveFocus();
                                            root.focusNote = "";
                                        }
                                    }
                                }

                                // kept as you type (a moment after you stop)
                                onTextChanged: if (activeFocus)
                                    keep.restart()
                                onEditingFinished: keep.triggered()
                                Keys.onEscapePressed: Ui.close()

                                Timer {
                                    id: keep

                                    interval: 700
                                    onTriggered: if (edit.text !== card.modelData.text)
                                        Notes.setNote(card.modelData.id, {
                                            text: edit.text
                                        })
                                }

                                MText {
                                    visible: edit.text === ""
                                    text: "Note"
                                    color: card.ink
                                    opacity: 0.6
                                }
                            }

                            Item {
                                id: footer

                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: Style.gapSm
                                x: Style.gapSm
                                width: parent.width - Style.gapSm * 2
                                height: 32

                                // tint
                                Row {
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: Style.gapXs

                                    Repeater {
                                        model: 5

                                        Rectangle {
                                            id: dot

                                            required property int index

                                            width: 20
                                            height: 20
                                            radius: 10
                                            color: root.tone(index)
                                            border.width: card.modelData.tone === index ? 2 : 1
                                            border.color: card.modelData.tone === index ? card.ink : Colors.alpha(card.ink, 0.35)

                                            StateLayer {
                                                anchors.margins: -3
                                                radius: 13
                                                color: card.ink
                                                onClicked: Notes.setNote(card.modelData.id, {
                                                    tone: dot.index
                                                })
                                            }
                                        }
                                    }
                                }

                                Row {
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter

                                    IconButton {
                                        size: 32
                                        icon: "push_pin"
                                        toggled: card.modelData.pinned
                                        contentColor: card.ink
                                        onClicked: Notes.setNote(card.modelData.id, {
                                            pinned: !card.modelData.pinned
                                        })
                                    }
                                    IconButton {
                                        size: 32
                                        icon: "delete"
                                        contentColor: card.ink
                                        onClicked: Notes.removeNote(card.modelData.id)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
