import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// The real session lock (ext-session-lock) plus a preview window for trying the look safely.
Scope {
    Binding {
        target: Lock
        property: "secure"
        value: session.secure
    }

    WlSessionLock {
        id: session

        locked: Lock.locked

        WlSessionLockSurface {
            id: lockSurface

            color: "black"

            LockSurface {
                anchors.fill: parent
                screenName: lockSurface.screen?.name ?? ""
            }
        }
    }

    // like the real lock: every monitor, with the keyboard on the one you're on
    LazyLoader {
        active: Lock.preview

        Scope {
            id: previewScope

            readonly property string focusName: Ui.focusedScreen() || (Quickshell.screens[0]?.name ?? "")

            Variants {
                model: Quickshell.screens

                PanelWindow {
                    required property var modelData

                    screen: modelData
                    anchors.top: true
                    anchors.bottom: true
                    anchors.left: true
                    anchors.right: true
                    exclusionMode: ExclusionMode.Ignore
                    color: "black"
                    WlrLayershell.layer: WlrLayer.Overlay
                    WlrLayershell.keyboardFocus: modelData.name === previewScope.focusName ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                    WlrLayershell.namespace: "mochi-lock-preview"

                    LockSurface {
                        anchors.fill: parent
                        screenName: modelData.name
                    }
                }
            }
        }
    }
}
