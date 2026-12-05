import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Volume with its level. Click opens the sound page, right / middle click mutes, scroll changes it.
Chip {
    id: root

    tip: Audio.sink ? Audio.nodeName(Audio.sink) : "Volume"

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    active: Ui.isOpen("control", bar.screen?.name) && Ui.controlPage === "output"
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            bar.openControl("output", root);
        else
            Audio.toggleMute();
    }
    onStep: n => Audio.step(Math.max(-3, Math.min(3, n)))

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: Audio.icon
            size: root.bar.iconFor(root.widgetId)
            fill: 1
            color: Audio.muted ? Colors.error : Colors.surfaceVariantContent
        }

        MText {
            id: value

            // grows to the widest value it has shown and stays there: 9% -> 12% would otherwise
            // resize the pill and shift its whole island, and a fixed two-digit slot left a gap
            property real widest: 0
            width: root.vertical ? implicitWidth : Math.max(implicitWidth, widest)
            onImplicitWidthChanged: widest = Math.max(widest, implicitWidth)
            readonly property bool sideways: root.vertical
            onSidewaysChanged: widest = 0
            // ("Off" down a side bar: "Muted" doesn't fit across it)
            text: Audio.muted ? (root.vertical ? "Off" : "Muted") : `${Math.round(Audio.volume * 100)}%`
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
            font.features: ({
                    "tnum": 1
                })
        }
    }
}
