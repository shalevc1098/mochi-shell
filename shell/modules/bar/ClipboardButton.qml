import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Opens the launcher in clipboard-history mode.
Chip {
    id: root

    tip: "Clipboard history"

    padding: bar.padFor(widgetId, Config.bar.iconPadding, 0)
    active: Ui.isOpen("launcher", bar.screen?.name) && Ui.launcherClip
    onClicked: {
        if (Ui.isOpen("launcher", bar.screen?.name) && Ui.launcherClip)
            Ui.close();
        else if (Ui.isOpen("launcher", bar.screen?.name))
            Ui.launcherPrefix = ";"; // the open launcher switches to the clipboard
        else
            Ui.openClipboard(bar.screen.name, bar.rectOf(root));
    }

    Item {
        width: root.vertical ? parent.width : 20
        height: root.vertical ? 20 : root.bar.chipHeight

        Icon {
            anchors.centerIn: parent
            icon: "content_paste"
            size: root.bar.iconFor(root.widgetId)
            color: root.bar.tint(Colors.surfaceVariantContent)
        }
    }
}
