import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.config
import qs.services
import qs.theme
import qs.components

// Icon and title of the focused window on this monitor. Hops in when the app changes.
Item {
    id: root

    required property var bar
    property string widgetId: "" // set by the bar: its own settings (bar.widgets)

    readonly property var monitor: Wm.hyprland ? Hyprland.monitorFor(bar.screen) : null
    // Niri takes the focus off every window while a mochi panel has the keyboard, which emptied
    // the title (and shrank its island) each time a panel opened: the last one stays meanwhile
    readonly property var active: ToplevelManager.activeToplevel
    property var lastActive: null
    onActiveChanged: if (active)
        lastActive = active
    readonly property var toplevel: {
        if (!Wm.hyprland) {
            // Niri, Sway...: the focused window, on whichever screen (the window list
            // doesn't say which workspace a window is on)
            const kept = Ui.panel !== "" && ToplevelManager.toplevels.values.includes(lastActive) ? lastActive : null;
            const t = active ?? kept;
            return t && (t.screens.length === 0 || t.screens.includes(bar.screen)) ? t : null;
        }
        const a = Hyprland.activeToplevel;
        if (a && a.monitor === monitor && a.workspace === monitor?.activeWorkspace)
            return a;
        return monitor?.activeWorkspace?.toplevels?.values?.[0] ?? null;
    }
    readonly property string title: toplevel?.title ?? ""
    readonly property string appId: Wm.hyprland ? Apps.appIdOf(toplevel) : toplevel?.appId ?? ""

    // down a side bar: just the app's icon (the title is in its tooltip... and too long to fit)
    readonly property bool vertical: bar.vertical
    implicitWidth: !title ? 0 : vertical ? bar.chipHeight : row.implicitWidth + root.bar.padFor(root.widgetId, Config.bar.windowPadding, 0) * 2
    implicitHeight: !title ? 0 : vertical ? row.implicitHeight + root.bar.padFor(root.widgetId, Config.bar.windowPadding, 0) : bar.chipHeight
    clip: true

    onAppIdChanged: if (appId)
        hop.restart()

    Row {
        id: row

        x: root.vertical ? Math.round((root.width - width) / 2) : root.bar.padFor(root.widgetId, Config.bar.windowPadding, 0)
        anchors.verticalCenter: parent.verticalCenter
        spacing: root.bar.gapFor(root.widgetId, Config.bar.windowGap, 0) // the icon's own padding already adds to this
        transform: Translate {
            id: shift
        }

        AppIcon {
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: root.bar.iconFor(root.widgetId)
            name: Apps.iconFor(root.appId)
        }

        MText {
            visible: !root.vertical
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Config.bar.windowTitleWidth)
            text: root.title
            font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSize)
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
