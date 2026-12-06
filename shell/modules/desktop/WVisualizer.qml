pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Audio spectrum from cava, mirrored around the middle line.
Item {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }
    property bool editing: false
    readonly property int count: Math.max(1, Visualizer.values.length || Visualizer.bars)

    implicitWidth: Config.desktop.visualizerWidth
    implicitHeight: Config.desktop.visualizerHeight
    readonly property bool shown: Visualizer.available && (Visualizer.playing || editing)

    Component.onCompleted: Visualizer.watchers++
    Component.onDestruction: Visualizer.watchers = Math.max(0, Visualizer.watchers - 1)

    Row {
        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: root.count

            Rectangle {
                required property int index

                anchors.verticalCenter: parent.verticalCenter
                width: (root.width - (root.count - 1) * 6) / root.count
                height: Math.max(width, (Visualizer.values[index] ?? 0) * root.height)
                radius: width / 2
                color: index % 2 === 0 ? root.look.accent : Colors.tertiary

                Behavior on height {
                    Anim {
                        kind: "fast"
                    }
                }
            }
        }
    }
}
