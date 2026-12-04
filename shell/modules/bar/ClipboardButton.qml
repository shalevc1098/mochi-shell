import QtQuick
import qs.services
import qs.theme
import qs.components

// Opens the launcher in clipboard-history mode.
Chip {
    id: root

    tip: "Clipboard history"

    padding: Style.gapSm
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
        width: 20
        height: root.height

        Icon {
            anchors.centerIn: parent
            icon: "content_paste"
            size: root.bar.iconSize
            color: Colors.surfaceVariantContent
        }
    }
}
