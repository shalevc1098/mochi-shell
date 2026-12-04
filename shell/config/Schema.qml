import QtQuick
import Quickshell
import Quickshell.Io

// Every setting and its default. Config.qml keeps one copy for the live config file and one
// untouched copy as the defaults (used by the reset buttons in settings).
JsonAdapter {
    property JsonObject appearance: JsonObject {
        property string fontFamily: ""      // empty = pick a nice installed font
        property string monoFamily: ""
        property real fontScale: 1.0
        property real rounding: 1.0         // multiplies every corner radius
        property real spacing: 1.0          // multiplies paddings and gaps
        property real panelOpacity: 1.0     // background opacity of panels, popups, dock, OSD (the bar uses bar.opacity)
        property bool shadows: true
        property int screenCorners: 0       // rounded screen corners radius in px (0 = off)
        property string avatar: "~/.face"   // your picture (control center, lock screen, bar)
        property bool blur: true            // ask Hyprland to blur behind the shell (needs opacity < 1)
        // xray: blur only the wallpaper (ignore windows behind). On for the bar it matches how other
        // bars look; off for panels so a panel over a window shows that window, not the wallpaper
        property bool barXray: true
        property bool panelXray: false
    }

    property JsonObject theme: JsonObject {
        property string mode: "dark"                // dark | light
        // how colors are used: crisp = neutral surfaces, solid accents, outlined controls,
        // solid hover; tonal = Material 3 tinted containers and soft state layers
        property string palette: "crisp"
        property string source: "wallpaper"         // wallpaper | color
        property string scheme: "scheme-tonal-spot" // any matugen scheme type
        property string seedColor: "#a47f42"        // used when source = color
        property real contrast: 0                   // -1 .. 1
        property string wallpaper: ""               // fixed image; empty = auto-detect
        property string wallpaperFile: "~/.local/state/wallpaper.txt" // file holding the current wallpaper path
        // run when dark / light changes, so apps follow ({mode} = dark | light)
        property string modeCommand: "dconf write /org/gnome/desktop/interface/color-scheme \"'prefer-{mode}'\""
        // follow dark / light from a file that holds "dark" or "light" (e.g. written by your own
        // theme script); changes read from it don't re-run modeCommand
        property string modeFile: ""
    }

    property JsonObject animation: JsonObject {
        property bool enabled: true
        property real speed: 1.0    // > 1 is faster
        property real bounce: 1.2   // 0 = no overshoot, 1 = Material 3 Expressive, 2 = jelly
    }

    property JsonObject bar: JsonObject {
        property string position: "top"     // top | bottom
        property string style: "islands"    // islands | floating | solid
        property int height: 40
        property int margin: 6              // gap around the bar (islands / floating)
        property list<string> screens: []   // monitor names; empty = every monitor
        property list<string> left: ["launcher", "workspaces", "window"]
        property list<string> center: ["clock"]
        property list<string> right: ["media", "tray", "weather", "privacy", "notifications", "status", "power"]

        // look
        property real radius: -1            // corner radius of islands / floating bar; -1 = fully round
        property int padding: 4             // space between an island's edge and its modules
        property int spacing: 2             // space between modules
        property int chipInset: 4           // space above and below each module's pill
        property string background: "surface"  // any matugen color role: surface, surfaceContainer, primaryContainer, ... or #rrggbb
        property real opacity: 1.0          // background opacity
        property int iconSize: 18
        property real fontScale: 1.0

        property JsonObject border: JsonObject {
            property int width: 0
            property string color: ""       // empty = outlineVariant; a role name or "#rrggbb"
        }

        // modules
        property int windowTitleWidth: 320
        property int mediaWidth: 220
        property string systemMonitor: "missioncenter" // opened by the system module
        property string launcherIcon: "mochi"   // mochi | distro (its logo) | symbol | image
        property string launcherSymbol: "apps"  // a Material Symbols name, for "symbol"
        property string launcherImage: ""       // an image file (png / svg), for "image"
        property bool launcherTint: true        // the distro logo / image drawn in the theme color

        property JsonObject status: JsonObject {
            property bool network: true
            property bool bluetooth: true
            property bool volume: true
            property bool vpn: true         // only shows while a VPN is connected
            property bool microphone: true  // only shows while muted
            property bool dnd: true         // only shows while on
            property bool badge: false      // unread count on the status icons (the bell module shows it too)
        }

        property JsonObject system: JsonObject {
            property bool cpu: true
            property bool memory: true
        }

        property JsonObject taskbar: JsonObject {
            property string scope: "monitor" // monitor | workspace | all: which windows show
            property bool group: true       // one icon per app instead of one per window
        }

        property JsonObject netSpeed: JsonObject {
            property bool download: true
            property bool upload: true
            property bool bits: false       // Mb/s instead of MB/s
        }

        property JsonObject lockKeys: JsonObject {
            property bool caps: true
            property bool num: false
            property bool hideWhenOff: true // only show a key while it's on
        }

        property JsonObject visualizer: JsonObject {
            property int bars: 8
            property bool onlyWhilePlaying: true
        }

        property int spacerWidth: 12        // width of the "spacer" module

        // Your own modules, placed on the bar as "custom:0", "custom:1", ... Each one:
        // { name, icon, text, command, rightCommand, middleCommand, scrollUpCommand,
        //   scrollDownCommand, textCommand, interval }. textCommand's output (first line) is shown
        // and refreshed every `interval` seconds.
        property var custom: []

        property JsonObject workspaces: JsonObject {
            property string style: "numbers" // numbers | dots | pills
            property int shown: 5           // minimum number of slots
            property int max: 10            // maximum slots; past it the strip slides along
        }

        property JsonObject shadow: JsonObject {
            property bool enabled: true
            property real blur: 16
            property real opacity: 0.35
            property real offsetY: 3
            property real spread: 0
        }
    }

    property JsonObject wallpaper: JsonObject {
        property string dir: "~/Pictures/Wallpapers"
        // {path} is replaced with the chosen image (already quoted)
        property string command: "awww img {path} --transition-type grow --transition-fps 120 || swww img {path} --transition-type grow"
        property int columns: 4
    }

    property JsonObject weather: JsonObject {
        property bool enabled: true
        property string location: ""        // city name; empty = guess from your IP
        property bool fahrenheit: false
        property int refreshMinutes: 20
    }

    property JsonObject tools: JsonObject {
        property string screenshotArea: "grimblast --freeze copy area"
        property string screenshotScreen: "grimblast copy output"
        property string screenshotEdit: "grimblast --freeze save area - | swappy -f -"
        property string colorPicker: "hyprpicker -a"
        property string recordDir: "~/Videos"
        property bool recordAudio: false
        property string recordMode: "area"  // area (pick a region with slurp) | screen
        property string ocrLanguages: ""    // tesseract languages, "eng+heb" ("" = the installed ones)
        property string translateTo: ""     // language code, "he" ("" = the system's language)
        property string translateFrom: ""   // language code the text is in ("" = detect it)
        property list<string> translateRecent: [] // last picked target languages, shown first
    }

    property JsonObject nightLight: JsonObject {
        property int temperature: 4000      // kelvin while on
    }

    property JsonObject brightness: JsonObject {
        property bool enabled: true         // external monitors over DDC (needs ddcutil)
        property bool linked: false         // one slider moves every monitor
        property real step: 0.05            // per brightness key press / scroll step
    }

    property JsonObject desktop: JsonObject {
        property bool enabled: true         // widgets on the wallpaper, under windows
        property int grid: 16               // snap step (px) while arranging
        // placed widgets: { id, type, screen ("" = every monitor), x, y (center, 0..1), scale, ...options }
        property var widgets: [
            {
                id: "clock",
                type: "clock",
                style: "stacked",
                screen: "",
                x: 0.12,
                y: 0.24,
                scale: 1
            },
            {
                id: "glance",
                type: "glance",
                screen: "",
                x: 0.14,
                y: 0.44,
                scale: 1
            }
        ]
    }
    property JsonObject vpn: JsonObject {
        property bool tailscale: false      // list Tailscale next to NetworkManager VPNs
    }
    property JsonObject dock: JsonObject {
        property bool enabled: false
        property bool autoHide: true        // hide while windows are open; touch the bottom edge to show
        property list<string> pinned: []    // desktop entry ids, e.g. "kitty", "org.kde.dolphin"
        property int iconSize: 48
        property bool magnify: true
        property bool showRunning: true     // also show running apps that aren't pinned
    }

    property JsonObject clock: JsonObject {
        property bool use24h: true
        property bool showSeconds: false
        property bool showDate: true
        property string dateFormat: "ddd d MMM"
        property string alarmSound: ""      // sound file for alarms and timers; empty = mochi's soft "bip bip"
        property int volume: 50             // percent of the system volume it swells to (starts at a third)
        property int snooze: 10             // minutes
        property int ringMinutes: 5         // stop ringing after this long (a notification stays)
    }

    property JsonObject launcher: JsonObject {
        property int maxResults: 7
        property string terminal: "kitty"
        property bool calculator: true
        property bool windows: true         // open windows show up as results
        property bool actions: true         // lock / reboot / settings / ... as results
        property bool webSearch: true       // last result searches the web
        property string searchUrl: "https://www.google.com/search?q=%s"
    }

    property JsonObject notifications: JsonObject {
        property bool dnd: false
        property bool persist: true         // keep the history across restarts
        property int timeout: 6000          // ms, when the app doesn't ask for one
        property int maxPopups: 4
        property int width: 400
        // per-app rules by app name (lowercase): "quiet" = history only, no popup (critical ones
        // still pop up); "mute" = dropped entirely
        property var rules: ({})
    }

    property JsonObject osd: JsonObject {
        property bool enabled: true         // popups at the bottom of the screen
        property int timeout: 1400
        property bool lockKeys: true        // Caps Lock / Num Lock on and off
        property bool keyboardLayout: true  // the layout you switched to
        property bool brightness: true      // brightness keys and scrolling the brightness chip
    }

    property JsonObject audio: JsonObject {
        property real step: 0.05
        property real maxVolume: 1.0
    }

    property JsonObject session: JsonObject {
        property string lock: "hyprlock || loginctl lock-session" // or "mochi" for the built-in lock screen
        property string lockPam: "login"    // PAM service the built-in lock screen authenticates with
        property string suspend: "systemctl suspend"
        property string logout: ""          // empty = exit Hyprland
        property string reboot: "systemctl reboot"
        property string poweroff: "systemctl poweroff"
    }

    // Calendar events. sources: [{ "name": "Work", "url": "https://...ics" }, { "name": "Home", "path":
    // "~/calendars/home" }]: a Google calendar's secret iCal address, any iCal link, or a .ics file /
    // folder (e.g. CalDAV synced with vdirsyncer).
    property JsonObject calendar: JsonObject {
        property var sources: []
        property int remind: 10             // minutes before a timed event; 0 = no reminders
        property int refresh: 15            // minutes between fetches
    }

    // Monitor settings from Settings > Displays. keep: re-apply them after every Hyprland start /
    // config reload (Hyprland forgets runtime changes); monitors: what's kept, by "desc:..." name.
    property JsonObject displays: JsonObject {
        property bool keep: false
        property var monitors: ({})
    }

    // What happens when you leave the computer alone (minutes, 0 = never). Off by default: turn it
    // on unless something like hypridle already does this. Apps that keep the screen awake (video,
    // mochi's keep awake) hold it off.
    property JsonObject idle: JsonObject {
        property bool enabled: false
        property real lockAfter: 10
        property real screenOffAfter: 15
        property real suspendAfter: 0
    }

    // Password prompts for apps that need admin rights (polkit). If another agent such as
    // polkit-gnome runs, it keeps them and mochi stays out of the way.
    property JsonObject polkit: JsonObject {
        property bool enabled: true
    }
}
