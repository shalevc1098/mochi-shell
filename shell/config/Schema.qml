import QtQuick
import Quickshell
import Quickshell.Io

// Every setting and its default. Config.qml keeps one copy for the live config file and one
// untouched copy as the defaults (used by the reset buttons in settings).
JsonAdapter {
    property JsonObject appearance: JsonObject {
        property string fontFamily: ""      // empty = Google Sans Flex, which comes with mochi
        property string monoFamily: ""
        property bool advancedSettings: false // Settings shows its advanced sections too
        // sizes one by one (fontScale / rounding / spacing below multiply them)
        property JsonObject text: JsonObject {
            property real xs: 11            // captions, hints, badges
            property real sm: 12.5          // secondary text
            property real md: 14            // most text
            property real lg: 16            // card titles
            property real xl: 20            // panel titles
            property real xxl: 28           // big numbers
            property real huge: 44          // clocks
        }
        property JsonObject gaps: JsonObject {
            property int xs: 4
            property int sm: 8
            property int md: 12             // most padding inside panels and cards
            property int lg: 16
            property int xl: 24             // panel edges
            property int appIcon: 2         // an app icon to its name (rows mixing app icons and text)
            property int buttonIcon: 5      // a button's icon to its text
            property int titleIcon: 5       // a section title's or menu row's icon to its text
            property int tileIcon: 12       // control center tiles: icon to text
            property int launcherIcon: 12   // launcher results: icon to name
        }
        property JsonObject corners: JsonObject {
            property int xs: 6              // tiny badges
            property int sm: 10             // fields, small buttons
            property int md: 16             // tiles, list rows
            property int lg: 22             // cards
            property int xl: 30             // big cards, dock
        }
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
        property string source: "wallpaper"         // wallpaper | color | preset
        property string scheme: "scheme-tonal-spot" // any matugen scheme type
        property string seedColor: "#a47f42"        // used when source = color
        property string preset: "catppuccin"        // used when source = preset (theme/Presets.js)
        // other apps that get the shell's colors (services/AppColors.qml): gtk qt kitty foot
        // alacritty ghostty. Each is a file in ~/.local/state/mochi-shell/colors you include once.
        property var apps: []
        // your own: [{ "input": "~/x.template", "output": "~/.config/x/colors" }], {{primary}} etc.
        property var templates: []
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
        property int overshoot: 12  // px: the farthest a long move swings past where it stops
        property int scrollStep: 72 // px a list moves per mouse wheel notch
        // how long each kind of motion takes (ms at speed 1)
        property JsonObject timing: JsonObject {
            property int fast: 380          // hover, toggles, small things
            property int normal: 540        // panels opening
            property int slow: 700          // big moves, the workspace pill
            property int fadeFast: 140
            property int fade: 220          // colors, opacity
            property int fadeSlow: 340
            property int exit: 240          // popups going away
            property int close: 300         // panels closing
            property int emphasized: 450
            property int press: 200         // the squish when pressed
        }
    }

    // Panels: where they sit and how big they are (the ones with a section of their own, like
    // the launcher, have their size there)
    property JsonObject panels: JsonObject {
        property int gap: 8                 // from the bar
        property int edge: 8                // from the screen edges
        property int radius: 30
        property int controlWidth: 420
        property int calendarWidth: 380
        property int weatherWidth: 380
        property int mediaWidth: 460
        property int systemWidth: 580
        property int systemHeight: 720
        property int settingsWidth: 900
        property int settingsHeight: 780
        property int notesWidth: 420
        property int notesHeight: 680       // at most
        property int keybindsWidth: 920
        property int keybindsHeight: 760
        property int welcomeWidth: 640
        property int welcomeHeight: 520
        property int trayMenuWidth: 280
        property int layoutsWidth: 260
        property int snipWidth: 600
        property int screenTimeWidth: 440
        property int screenTimeHeight: 600  // at most
        property int lyricsHeight: 300      // the lyrics under the media panel's player
        property int aiWidth: 460
        property int aiHeight: 0            // 0 = the screen's full height
    }

    property JsonObject media: JsonObject {
        property bool coverColors: true     // the player's buttons and seek bar take the cover's colors
        property bool coverBackdrop: true   // the cover, blurred, behind the media panel
    }

    property JsonObject lyrics: JsonObject {
        property bool enabled: true         // look songs up on lrclib.net
        property bool panel: false          // show them under the media panel's player (its lyrics button)
        property int offset: 0              // ms: + shows each line sooner
        property int barWidth: 320          // the lyrics bar module at its widest
    }

    property JsonObject ai: JsonObject {
        property string provider: "anthropic" // anthropic | openai | gemini | openrouter | ollama | custom
        property string model: ""           // "" = the provider's default (Claude: claude-opus-5-5)
        property string baseUrl: ""         // "" = the provider's own address (needed for custom)
        property string system: "You're a helpful assistant in a sidebar on the user's desktop. Keep answers short and use Markdown."
        property bool keepChat: true        // keep the conversation across restarts
        property int maxTokens: 64000       // Claude: the longest answer, thinking included
    }

    property JsonObject osk: JsonObject {
        property bool reserve: true         // push windows up (else it floats over them)
        property int height: 300            // px
        property int width: 1100            // px, at most
    }

    property JsonObject recognize: JsonObject {
        property string source: "system"    // system (what the computer plays) | mic
        property int seconds: 10            // how long it listens
    }

    property JsonObject bar: JsonObject {
        property string position: "top"     // top | bottom | left | right
        property string style: "islands"    // islands | floating | solid
        property int height: 40
        property int margin: 6              // gap around the bar (islands / floating)
        property list<string> screens: []   // monitor names; empty = every monitor
        // Per-monitor changes, by monitor name, over the settings here: any of enabled, position,
        // style, height, margin, left, center, right. E.g. { "DP-3": { "right": ["clock"] } }
        property var monitors: ({})
        // Per-widget settings, by the widget's id in the layout ("clock", "cpu", "clock#2" for a
        // second clock): { "actions": { "left", "middle", "right", "scrollUp", "scrollDown" } },
        // each "default", "none", an action id (services/Actions.qml) or "cmd:<shell command>".
        property var widgets: ({})
        property list<string> left: ["launcher", "workspaces", "window"]
        property list<string> center: ["clock"]
        property list<string> right: ["media", "tray", "weather", "privacy", "notifications", "status", "power"]

        // look
        property real radius: -1            // corner radius of islands / floating bar; -1 = fully round
        property int padding: 4             // space between an island's edge and its modules
        property int spacing: 4             // space between modules
        property bool pills: false          // each module in a pill of its own
        property int pillGap: 6             // space between those pills
        property string pillColor: ""       // their color role or #rrggbb; "" follows the bar
        property real pillOpacity: 1.0      // their opacity (0 hides them)
        property string iconColor: ""       // the icons' color role or #rrggbb; "" keeps them neutral
        property int chipInset: 4           // space above and below each module's pill
        property string background: "surface"  // any matugen color role: surface, surfaceContainer, primaryContainer, ... or #rrggbb
        property real opacity: 1.0          // background opacity
        property int iconSize: 18
        property real fontScale: 1.0
        property int iconGap: 4             // inside a module: its icon to its text
        property int modulePadding: 6       // at each end of a module with text
        property int iconPadding: 6         // at each end of an icon-only module
        property int widePadding: 6         // clock, weather, status icons, system usage
        property int tooltipDelay: 600      // ms the pointer rests on a module before its tooltip

        property JsonObject border: JsonObject {
            property int width: 0
            property string color: ""       // empty = outlineVariant; a role name or "#rrggbb"
        }

        // modules
        property int windowTitleWidth: 320
        property int windowGap: 4           // window title: icon to title
        property int windowPadding: 12
        property int mediaWidth: 220
        property int mediaGap: 8            // now playing: cover to title
        property int clockGap: 8            // clock: time to date
        property int trayGap: 0             // between tray icons
        property int trayPadding: 4
        property int taskbarGap: 2          // between taskbar apps
        property int avatarPadding: 3       // around your picture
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
            property int gap: 8             // between the icons
        }

        property JsonObject system: JsonObject {
            property bool cpu: true
            property bool memory: true
            property int gap: 12            // CPU to memory
        }

        property JsonObject taskbar: JsonObject {
            property string scope: "monitor" // monitor | workspace | all: which windows show
            property bool group: true       // one icon per app instead of one per window
        }

        property JsonObject netSpeed: JsonObject {
            property bool download: true
            property bool upload: true
            property bool bits: false       // Mb/s instead of MB/s
            property int gap: 8             // download to upload
        }

        property JsonObject lockKeys: JsonObject {
            property bool caps: true
            property bool num: false
            property bool hideWhenOff: true // only show a key while it's on
            property int gap: 8             // between the keys
        }

        property JsonObject visualizer: JsonObject {
            property int bars: 8
            property bool onlyWhilePlaying: true
            property int gap: 2             // between the bars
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
            property int slotWidth: 0       // 0 = as wide as the bar's modules are tall
            property real inset: 3          // room around the active pill inside its slot
            property int dotSize: 8         // dots style
            property int pillWidth: 14      // pills style
            property int pillHeight: 6
            property int activeHeight: 10   // pills style: the active pill
            property int overshoot: 6       // how far the active pill may swing past the workspace it lands on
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
        property bool perMonitor: false     // the picker sets the picture on the screen it's open on
        // for one screen: {monitor} is its name
        property string monitorCommand: "awww img -o {monitor} {path} --transition-type grow --transition-fps 120 || swww img -o {monitor} {path} --transition-type grow"
        property int columns: 4
        property int pickerWidth: 980
        property int pickerHeight: 720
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
        property string ocrLanguages: ""    // tesseract languages, "eng+deu" ("" = the installed ones)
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
        // base sizes (each placed widget also has its own scale)
        property int noteWidth: 300
        property int todoWidth: 300
        property int weatherWidth: 300
        property int mediaWidth: 380
        property int visualizerWidth: 420
        property int visualizerHeight: 140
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
    // The control center's quick-settings tiles, in order: each `size` quarters of the panel wide
    // (1 = just the icon). Tiles left out are hidden; arranged from the panel's pencil button.
    property JsonObject controlCenter: JsonObject {
        property var tiles: [
            {
                id: "network",
                size: 2
            },
            {
                id: "vpn",
                size: 2
            },
            {
                id: "tailscale",
                size: 2
            },
            {
                id: "bluetooth",
                size: 2
            },
            {
                id: "dnd",
                size: 2
            },
            {
                id: "awake",
                size: 2
            },
            {
                id: "nightLight",
                size: 2
            },
            {
                id: "darkTheme",
                size: 2
            },
            {
                id: "power",
                size: 2
            }
        ]
    }
    property JsonObject dock: JsonObject {
        property bool enabled: false
        property bool autoHide: true        // hide while windows are open; touch the bottom edge to show
        property list<string> pinned: []    // desktop entry ids, e.g. "kitty", "org.kde.dolphin"
        property int iconSize: 48
        property int padding: 8             // around the icons
        property int gap: 4                 // between icons
        property int margin: 8              // from the screen edge
        property int dotWidth: 5            // open-window dots
        property int focusedDotWidth: 14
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
        property int panelWidth: 420
        property int panelHeight: 660       // at most
    }

    // Replay buffer: the last few seconds always recorded (in memory), saved on demand
    // (`mochi ipc call replay save`), like ShadowPlay. Uses gpu-screen-recorder.
    property JsonObject replay: JsonObject {
        property bool enabled: false        // keep the buffer running (from login)
        property int seconds: 30            // how much it keeps
        // what it records: "portal" (pick a screen once, it's remembered) or a monitor's name
        // (DP-1...: needs NixOS's programs.gpu-screen-recorder.enable)
        property string capture: "portal"
        property int fps: 60
        property string quality: "very_high" // medium | high | very_high | ultra
        property string audio: "default_output" // what's heard: default_output, default_input, "" for none (several: a|b)
        property string codec: "auto"       // auto | h264 | hevc | av1
        property string dir: "~/Videos/Replays"
        property bool notify: true          // a notification for each saved replay
        property bool showInBar: true       // a replay icon in the privacy module while it runs (click it to save)
        property string command: "gpu-screen-recorder" // the recorder itself
    }

    // Screen time: how long each app had the focus, per day (kept on this computer only:
    // ~/.local/state/mochi-shell/screentime.json)
    property JsonObject screenTime: JsonObject {
        property bool enabled: true
        property int idleAfter: 5           // minutes without input that stop the count
        property int keepDays: 30           // days kept
        property list<string> ignore: []    // app ids not counted
    }

    // The window switcher (Alt + Tab: bind it to `mochi ipc call switcher next` / `prev`)
    property JsonObject switcher: JsonObject {
        property string style: "cards"      // cards (window previews) | icons
        property string order: "recent"     // recent (last used first) | workspace (by workspace, left to right)
        property string scope: "all"        // all | monitor (this monitor's) | workspace (the one on screen)
        property int cardWidth: 260         // a preview card's width
        property bool showTitles: true      // window titles under the cards
        property bool releaseToSwitch: true // letting go of Alt (or Super) switches to the selected window
    }

    // Resting the pointer in a screen corner runs something: each corner an action id
    // (services/Actions.qml: "panel:overview", "toggle:dnd", "cmd:<command>"...) or "none"
    property JsonObject hotCorners: JsonObject {
        property bool enabled: false
        property string topLeft: "panel:overview"
        property string topRight: "none"
        property string bottomLeft: "none"
        property string bottomRight: "none"
        property int delay: 150             // ms the pointer rests there first
        property int size: 2                // px of the corner that counts
        property bool ignoreFullscreen: true // not over a fullscreen window (games)
        property bool outerOnly: true       // not where two monitors meet (the pointer crosses those)
    }

    property JsonObject bluetooth: JsonObject {
        property int lowBattery: 20         // percent a connected device's battery warns at (a notification); 0 = never
        property bool barBattery: true      // the bar's Bluetooth module shows the device's battery
    }

    // Clipboard history (the launcher's ";" list, cliphist underneath)
    property JsonObject clipboard: JsonObject {
        property bool autoPaste: true       // choosing an entry also pastes it into the app you were in
        property int pasteDelay: 150        // ms after the launcher closes, before pasting
        // apps that paste with Ctrl+Shift+V (app ids or window classes, any case)
        property list<string> terminals: ["kitty", "foot", "alacritty", "wezterm", "org.wezfurlong.wezterm", "ghostty", "com.mitchellh.ghostty", "konsole", "org.kde.konsole", "xterm", "st", "st-256color", "urxvt", "terminator", "tilix", "gnome-terminal", "org.gnome.Terminal", "kgx", "org.gnome.Console", "com.raggesilver.BlackBox"]
        property int maxItems: 200          // history entries listed
    }

    property JsonObject launcher: JsonObject {
        property int maxResults: 7
        property string terminal: "kitty"
        property bool calculator: true
        property bool windows: true         // open windows show up as results
        property bool actions: true         // lock / reboot / settings / ... as results
        property bool webSearch: true       // last result searches the web
        property string searchUrl: "https://www.google.com/search?q=%s"
        property bool files: true           // "/" searches your files
        property list<string> fileFolders: ["~"] // where it looks
        property int width: 600
        property int rowHeight: 56
    }

    property JsonObject notifications: JsonObject {
        property bool dnd: false
        property bool persist: true         // keep the history across restarts
        property int timeout: 6000          // ms, when the app doesn't ask for one
        property int maxPopups: 4
        property int width: 400             // popups
        property int gap: 8                 // between popups
        property int panelWidth: 400        // the notification center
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
        // switching these on or off, from anywhere (the control center, keys, a rule)
        property bool wifi: true
        property bool bluetooth: true
        property bool keepAwake: true
        property bool nightLight: true
        property bool powerProfile: true
        property bool dnd: true
        property string position: "bottom"  // bottom | top
        property int width: 300
        property int height: 60
        property int bottom: 12             // from its edge of the screen (or a bar / dock there)
    }

    property JsonObject audio: JsonObject {
        property real step: 0.05
        property real maxVolume: 1.0
    }

    property JsonObject session: JsonObject {
        property string lock: "hyprlock || loginctl lock-session" // or "mochi" for the built-in lock screen
        property string lockPam: "login"    // PAM service the built-in lock screen authenticates with
        property int lockFieldWidth: 340    // built-in lock screen: the password field
        property int lockFieldHeight: 56
        property int lockMediaWidth: 380    // its now-playing card
        property string suspend: "systemctl suspend"
        property string logout: ""          // empty = exit Hyprland
        property string reboot: "systemctl reboot"
        property string poweroff: "systemctl poweroff"
        property string firmware: "systemctl reboot --firmware-setup" // restart into the firmware (UEFI) setup
        // the power menu's buttons, in order: lock, sleep, logout, restart, shutdown, firmware
        property list<string> buttons: ["lock", "sleep", "logout", "restart", "shutdown"]
        property int countdown: 0           // seconds log out / restart / shut down wait (press again to go now); 0 = off
        property bool showShortcuts: false  // each button's number key on it (the keys work either way)
        // leave your colors, wallpaper and picture for mochi's login screen (services/GreeterSync.qml;
        // only when the NixOS greeter module is on)
        property bool greeterSync: true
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

    // Rules that change things by themselves, and commands to run on events (Settings ->
    // Automation). See services/Rules.qml and services/Hooks.qml for what they can say.
    property JsonObject automation: JsonObject {
        property var rules: []
        property var hooks: ({})
        property int batteryLow: 15 // percent: the "batteryLow" hook fires when it drops under it
    }

    // Password prompts for apps that need admin rights (polkit). If another agent such as
    // polkit-gnome runs, it keeps them and mochi stays out of the way.
    property JsonObject plugins: JsonObject {
        // the list Settings > Plugins offers to install from: {"plugins": [{ id, name, icon,
        // description, author, repo: "owner/name", ref, path, version }]}
        property string catalog: "https://raw.githubusercontent.com/shalevc1098/mochi-shell/main/plugins/index.json"
    }

    property JsonObject polkit: JsonObject {
        property bool enabled: true
        property int width: 460
    }
}
