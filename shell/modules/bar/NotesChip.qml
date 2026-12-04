import QtQuick
import qs.services
import qs.theme
import qs.components

// To-dos and notes: a checklist icon with the number of open tasks; click for the notes panel,
// right click to jump straight to the notes.
Chip {
    id: root

    tip: Notes.openTodos.length ? `${Notes.openTodos.length} to-do left` : "To-do and notes"

    padding: Style.gapSm
    active: Ui.isOpen("notes", bar.screen?.name)
    onClicked: mouse => {
        Ui.notesPage = mouse.button === Qt.RightButton ? "notes" : "todo";
        bar.toggle("notes", root);
    }

    Row {
        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: "checklist"
            size: root.bar.iconSize
            color: Colors.surfaceVariantContent
        }
        MText {
            visible: Notes.openTodos.length > 0
            anchors.verticalCenter: parent.verticalCenter
            text: Notes.openTodos.length
            color: Colors.surfaceVariantContent
            font.pixelSize: root.bar.textSmall
            font.weight: Font.DemiBold
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
