pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Audio spectrum bars (needs cava). By default it only shows while something plays.
// Click opens the media panel.
Chip {
    id: root

    readonly property bool shown: Visualizer.available && (Visualizer.playing || !Config.bar.visualizer.onlyWhilePlaying)

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: shown
    active: Ui.isOpen("media", bar.screen?.name)
    onClicked: bar.toggle("media", root)

    Component.onCompleted: Visualizer.watchers++
    Component.onDestruction: Visualizer.watchers = Math.max(0, Visualizer.watchers - 1)

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.visualizer.gap, 0)

        Repeater {
            model: Visualizer.bars

            Rectangle {
                required property int index

                // (lying down, growing sideways, down a side bar)
                readonly property real level: Math.max(3, (Visualizer.values[index] ?? 0) * (root.bar.chipHeight - 10))
                width: root.vertical ? level : 3
                height: root.vertical ? 3 : level
                radius: 1.5
                color: Colors.primary
            }
        }
    }
}
