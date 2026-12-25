// Qt's basic render loop (which it picks on NVIDIA) steps animations on its own ~60 Hz timer,
// so on a 240 Hz monitor every panel animation moved in visible 4-refresh steps. The threaded
// loop follows the display's real refresh.
//@ pragma Env QSG_RENDER_LOOP=threaded
import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.modules
import qs.modules.notifications
import qs.modules.osd
import qs.modules.lock
import qs.modules.corners
import qs.modules.dock
import qs.modules.desktop
import qs.modules.clock
import qs.modules.displays
import qs.modules.snip
import qs.modules.osk

ShellRoot {
    // touch the Hyprland integration right away so its layer rules are in place before the bar maps
    readonly property bool rulesReady: Hypr.rulesReady
    // services that act on their own: idle timers and the polkit agent
    readonly property bool idleOn: Idle.enabled
    readonly property var hooks: Hooks.events // starts the hooks (singletons are made on first use)
    readonly property bool screenTime: ScreenTime.counting // starts counting screen time
    readonly property bool replay: Replay.wanted // starts the replay buffer when it's on
    readonly property bool polkitOn: Polkit.registered
    readonly property bool clockOn: Timers.restored
    readonly property bool agendaOn: Agenda.enabled
    readonly property bool displaysOn: Displays.confirming
    readonly property var appColors: AppColors.enabled // writes other apps' colors when they change
    readonly property bool greeterSync: GreeterSync.wanted // leaves your look for the login screen

    // changes from the last moment are still waiting to be saved (only the root hears of a quit:
    // the services' own onDestruction doesn't run)
    Component.onDestruction: {
        Config.flush();
        Notes.flush();
        Timers.flush();
        Notifs.flush();
        ScreenTime.flush();
    }

    Shell {}
    Ipc {}
    NotificationPopups {}
    Osd {}
    LockScreen {}
    ScreenCorners {}
    HotCorners {}
    Dock {}
    DesktopWidgets {}
    ClockRing {}
    IdentifyDisplays {}
    ConfirmDisplays {}
    SnipPicker {}
    OnScreenKeyboard {}

}
