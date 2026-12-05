// The login screen: a second entry point next to shell.qml, run by greetd inside a small Hyprland
// (`mochi-greeter`, set up by the NixOS module in nix/greeter-module.nix). It shares the theme,
// components and services with the shell; see services/Greeter.qml.
//@ pragma Env QSG_RENDER_LOOP=threaded
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services
import qs.theme
import qs.modules.greeter

ShellRoot {
    id: root

    // the password field goes on the monitor Hyprland focuses (where the pointer starts)
    readonly property string focusName: Hyprland.focusedMonitor?.name ?? (Quickshell.screens[0]?.name ?? "")

    // the palette comes from the user's saved theme, never from matugen
    Component.onCompleted: Colors.frozen = true

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win

            required property var modelData
            readonly property bool main: modelData.name === root.focusName

            screen: modelData
            anchors.top: true
            anchors.bottom: true
            anchors.left: true
            anchors.right: true
            exclusionMode: ExclusionMode.Ignore
            color: "black"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "mochi-greeter"

            GreeterSurface {
                anchors.fill: parent
                main: win.main
            }
        }
    }
}
