import QtQuick
import qs.services
import qs.theme
import qs.components

// Volume with its level. Click opens the sound page, right / middle click mutes, scroll changes it.
Chip {
    id: root

    tip: Audio.sink ? Audio.nodeName(Audio.sink) : "Volume"

    padding: Style.gapSm + 2
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "output"
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            bar.openControl("output", root);
        else
            Audio.toggleMute();
    }
    onStep: n => Audio.step(Math.max(-3, Math.min(3, n)))

    Row {
        id: inner

        height: root.height
        spacing: Style.chipGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: Audio.icon
            size: root.bar.iconSize
            fill: 1
            color: Audio.muted ? Colors.error : Colors.surfaceVariantContent
        }

        MText {
            id: value

            anchors.verticalCenter: parent.verticalCenter
            // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
            // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
            property real widest: 0
            width: Math.max(implicitWidth, widest)
            onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
            text: Audio.muted ? "Muted" : `${Math.round(Audio.volume * 100)}%`
            font.pixelSize: root.bar.textSmall
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
