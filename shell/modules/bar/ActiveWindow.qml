import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import qs.services
import qs.theme
import qs.components

// Icon and title of the focused window on this monitor. Hops in when the app changes.
Item {
    id: root

    required property var bar

    readonly property var monitor: Hyprland.monitorFor(bar.screen)
    readonly property var toplevel: {
        const a = Hyprland.activeToplevel;
        if (a && a.monitor === monitor && a.workspace === monitor?.activeWorkspace)
            return a;
        return monitor?.activeWorkspace?.toplevels?.values?.[0] ?? null;
    }
    readonly property string title: toplevel?.title ?? ""
    readonly property string appId: Apps.appIdOf(toplevel)

    implicitWidth: title ? row.implicitWidth + Style.gapMd * 2 : 0
    implicitHeight: bar.chipHeight
    clip: true

    onAppIdChanged: if (appId)
        hop.restart()

    Row {
        id: row

        x: Style.gapMd
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4 // the icon's own padding already adds to this
        transform: Translate {
            id: shift
        }

        AppIcon {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: root.bar.iconSize
            name: Apps.iconFor(root.appId)
        }

        MText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Config.bar.windowTitleWidth)
            text: root.title
            font.pixelSize: root.bar.textSize
            font.weight: Font.Medium
        }
    }

    ParallelAnimation {
        id: hop

        Anim {
            target: shift
            property: "y"
            from: 10
            to: 0
            kind: "fast"
        }
        Anim {
            target: row
            property: "opacity"
            from: 0
            to: 1
            kind: "effect"
        }
    }
}
