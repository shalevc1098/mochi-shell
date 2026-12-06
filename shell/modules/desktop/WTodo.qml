pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import Quickshell
import qs.services
import qs.theme
import qs.components

// The open to-dos on the desktop; tick them off right here. Click the title for the notes panel.
WCard {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }

    color: root.look.card

    readonly property int shownMax: 8

    Item {
        width: Config.desktop.todoWidth
        height: 28

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: "To-do"
            color: root.look.accent
            font.pixelSize: Style.textLg
            font.weight: Font.DemiBold

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    Ui.notesPage = "todo";
                    Ui.toggle("notes", "", undefined);
                }
            }
        }
        MText {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: Notes.openTodos.length > 0
            text: `${Notes.openTodos.length} left`
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }
    }

    MText {
        visible: Notes.openTodos.length === 0
        text: "All done"
        color: Colors.surfaceVariantContent
    }

    Repeater {
        model: ScriptModel {
            values: Notes.openTodos.slice(0, root.shownMax)
            objectProp: "id"
        }

        Item {
            id: row

            required property var modelData

            width: Config.desktop.todoWidth
            height: Math.max(32, label.implicitHeight + 6)

            Rectangle {
                id: box

                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                radius: 11
                color: Colors.alpha(root.look.accent, 0)
                border.width: 2
                border.color: Colors.outline

                StateLayer {
                    anchors.margins: -5
                    radius: 16
                    color: root.look.accent
                    onClicked: Notes.toggleTodo(row.modelData.id)
                }
            }
            MText {
                id: label

                anchors.left: box.right
                anchors.leftMargin: Style.gapMd
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.text
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }
        }
    }

    MText {
        visible: Notes.openTodos.length > root.shownMax
        text: `+${Notes.openTodos.length - root.shownMax} more`
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
    }
}
