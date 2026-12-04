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

    padding: Style.gapSm + 2
    implicitWidth: shown ? inner.width + padding * 2 : 0
    active: Ui.isOpen("media", bar.screen?.name)
    onClicked: bar.toggle("media", root)

    Component.onCompleted: Visualizer.watchers++
    Component.onDestruction: Visualizer.watchers = Math.max(0, Visualizer.watchers - 1)

    Row {
        id: inner

        height: root.height
        spacing: 2

        Repeater {
            model: Visualizer.bars

            Rectangle {
                required property int index

                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: Math.max(3, (Visualizer.values[index] ?? 0) * (root.height - 10))
                radius: 1.5
                color: Colors.primary
            }
        }
    }
}
