import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// To-dos and notes: a checklist icon with the number of open tasks; click for the notes panel,
// right click to jump straight to the notes.
Chip {
    id: root

    tip: Notes.openTodos.length ? `${Notes.openTodos.length} to-do left` : "To-do and notes"

    padding: bar.padFor(widgetId, Config.bar.iconPadding, 0)
    active: Ui.isOpen("notes", bar.screen?.name)
    onClicked: mouse => {
        Ui.notesPage = mouse.button === Qt.RightButton ? "notes" : "todo";
        bar.toggle("notes", root);
    }

    ChipLayout {
        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: "checklist"
            size: root.bar.iconFor(root.widgetId)
            color: Colors.surfaceVariantContent
        }
        BarNumber {
            vertical: root.vertical
            room: "88"
            visible: Notes.openTodos.length > 0
            text: Notes.openTodos.length
            color: Colors.surfaceVariantContent
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.weight: Font.DemiBold
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
