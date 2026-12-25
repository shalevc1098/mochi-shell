<p align="center">
  <img src="docs/assets/hero.webp" alt="A Hyprland desktop with mochi: a bar of rounded islands along the top, a scallop clock and a countdown widget on the wallpaper, and the control center open on the right">
</p>

<h1 align="center">mochi</h1>

<p align="center">
  A soft, bouncy Material 3 desktop shell for Hyprland (Niri and Sway too), built on <a href="https://quickshell.org">Quickshell</a>.<br>
  Colors come from your wallpaper, and everything springs into place.
</p>

<p align="center">
  <a href="https://shalevc1098.github.io/mochi-shell/">Website</a> ·
  <a href="#install-flake--home-manager">Install</a> ·
  <a href="#configure">Configure</a> ·
  <a href="#ipc">IPC</a>
</p>

<p align="center">
  <img alt="Hyprland" src="https://img.shields.io/badge/Hyprland-Lua%20or%20classic-58e1ff?style=flat-square">
  <img alt="Niri and Sway" src="https://img.shields.io/badge/Niri%20%7C%20Sway-supported-c9a7f5?style=flat-square">
  <img alt="Quickshell" src="https://img.shields.io/badge/Quickshell-0.3-8bd6b5?style=flat-square">
  <img alt="NixOS" src="https://img.shields.io/badge/NixOS-flake%20%2B%20home--manager-5277c3?style=flat-square&logo=nixos&logoColor=white">
  <img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-a7f2d1?style=flat-square">
</p>

<p align="center">
  <img src="docs/assets/panel.gif" width="460" alt="The control center growing out of the bar and bouncing into place">
  <img src="docs/assets/pill.gif" width="380" alt="The workspace pill jumping across the bar and landing with a small bounce">
</p>

| | |
| --- | --- |
| ![The launcher searching emoji](docs/assets/launcher.webp) | ![The calendar](docs/assets/calendar.webp) |
| ![The power menu](docs/assets/power.webp) | ![The settings window](docs/assets/settings.webp) |

## Features

- **Bar**: launcher button, workspaces (numbers, dots or pills; occupied ones melt into one
  capsule, the active pill stretches as it travels, and past the last slot the strip slides
  along), focused window, clock, now playing, tray, CPU & RAM, keyboard layout, clipboard,
  keep awake, status icons, power. Optional modules: running apps (taskbar), network speed,
  volume, brightness, Bluetooth, notification bell, battery, Caps / Num Lock, Hyprland key mode (submap), audio visualizer
  (cava), one-tap night light / dark-light / power mode / screenshot / color picker / wallpaper /
  settings buttons, spacers and separators, your own **custom modules** (icon, text, click and
  scroll commands, live command output) and **plugins** (your own QML widgets, or ones from the catalog in Settings, below). Rest the pointer on a module for a tooltip. Three styles
  (islands / floating / solid), top or bottom, and nearly every size, color, spacing and shadow is adjustable.
- **Panels** grow out of the chip that opened them and bounce into place:
  - **Launcher**: apps (fuzzy, with desktop actions like "New private window"), open windows,
    shell actions (lock, reboot, settings, ...), `=` calculator, `>` run a command,
    `;` clipboard history with image previews and pins (Ctrl+P keeps an entry on top for good;
    choosing one pastes it into the app you were in, or only copies it if you turn that off),
    `:` emoji and symbols (Enter copies), `/` files and folders, `?` web search.
  - **Control center**: quick actions (area / screen / annotated screenshots, color picker,
    text from the screen, screen recording, wallpaper), volume and mic with device pickers and per-app volume,
    monitor brightness over DDC, Wi-Fi, Bluetooth, Tailscale, do not disturb, keep awake, night light,
    dark theme, power mode, media. The pencil arranges the tiles: drag to move, drag an edge to
    make one a quarter to all of the width (a quarter shows just the icon), hide and add them back.
  - **Notifications** (click the bell): history with do not disturb and "clear all".
  - **Window switcher** (Alt + Tab): live window previews (or icons), most recent first; let go
    of Alt to switch.
  - **Screen time**: time per app today or over the last 3, 7 or 14 days (`screentime` bar module
    or `mochi ipc call screentime toggle`); idle time doesn't count, and it all stays on your computer.
  - **System** (click the CPU or memory pill): CPU / memory / GPU / disk cards with live graphs,
    and a live process list (search, sort by CPU or memory, end or force-kill).
  - **Keyboard layouts** (click the layout pill; right click cycles).
  - Clicking the network / Bluetooth / volume icon opens the control center on that page.
  - **Calendar** with weather (now, next hours, next days), **media player** (with the song's
    lyrics from lrclib.net, timed to the music; click a line to jump there, and a **what's this
    song?** button that names the music playing, or around you, through Shazam), **tray menus**,
    **power menu** (pick and order its buttons, restart into the firmware setup, an optional
    countdown before logout / restart / shutdown, number keys 1-9), **wallpaper picker**, **keybind cheatsheet** (read from your Hyprland config),
    **window overview** with live previews, an **on-screen keyboard** (types into whatever has
    the keyboard; sticky Shift / Ctrl / Alt / Super, keys repeat while held), an **AI chat**
    sidebar (Claude, OpenAI, Gemini, OpenRouter, Ollama on your own computer, or any
    OpenAI-compatible service; your key stays in your keyring), and **settings**
    with pages for everything.
  - **Welcome steps** the first time mochi runs: colors (wallpaper or a ready-made theme), the
    bar's place and style, and how bouncy things are. Again any time from Settings > System.
- **Lock screen** (opt-in): blurred wallpaper, clock, weather, password dots that pop in, a
  shake on a wrong password, media and power buttons. `mochi ipc call lock preview` to try it safely.
- **Login screen** (opt-in, NixOS + greetd): the lock screen's look in the colors, wallpaper and
  picture of whoever's picked, with a user and session picker and power buttons.
- **Dock** (opt-in): pinned + running apps, magnify wave, launch bounce, window dots, auto-hide.
- **Notifications**: full daemon with popups you can fling away, actions, images, quick reply
  for chat apps, a bell with a dot for unread ones that opens the history (grouped by app, survives
  restarts), DND, and per-app rules (quiet = history only, muted = dropped).
- **Screen tools**: freeze the screen, drag an area (or click a window), then copy the text in
  it (OCR with tesseract, on your computer), translate it (Google Translate) or search for it
  (the text on the web, the picture with Google Lens). Reading never leaves your computer;
  translating and searching send the text or picture only when you ask.
- **Admin password prompts** (polkit agent) in mochi's style. If another agent like polkit-gnome
  runs, it keeps answering until it stops.
- **When idle** (opt-in): lock, screens off and sleep after the minutes you pick; videos and
  keep awake hold it off.
- **Desktop widgets** on the wallpaper, Google Clock / Pixel style: clocks (stacked and digital
  on a tinted card or bare, Google's four analog dials: scallop, numeral, day and clover, plus
  minimal, Metro and word clock), a one-line At a glance, weather, calendar, now playing (Android's media player: cover behind, squiggly seek bar),
  system rings, photo frame (rounded, circle, arch, pill or clover), sticky note, countdown and
  an audio visualizer. "Arrange" lifts them above your windows: drag (lines up with other widgets'
  edges and centers and the screen's center, else snaps to a grid), scroll to resize, add, remove, per monitor.
- **Display settings** (Settings > Displays): drag monitors to arrange them (they snap to each
  other), resolution, refresh rate, scale, rotation, VRR, turning one off, Identify; every change
  applies right away, with a centered 15 s "keep these settings?" dialog that reverts on its own. Optionally kept across restarts by re-applying them, or copied as
  Nix / Lua lines for a declarative config.
- **To-do and notes** like Google Keep: add and tick off tasks (done ones fold away), tinted
  notes you edit in place and can pin; a bar chip with the open count (`notes` module) and a
  to-do desktop widget you can tick off right on the wallpaper.
- **Calendar events** from a CalDAV account you sign in to (iCloud, Fastmail, Nextcloud, Yahoo,
  mailbox.org, Radicale... with an app password, kept in your keyring), Google Calendar (its
  secret iCal address), any iCal link, or a folder of .ics files: dots on busy days and the day's
  agenda in the calendar panel, the next event in At a glance, and a reminder before each one.
- **Alarms, timers and a stopwatch** like Google Clock (right click the bar clock): several
  timers with rings, laps, repeating alarms with snooze; it rings with a popup and a soft beep
  that swells in, and the bar clock shows a countdown pill while something runs.
- **Screen recording** of an area you pick or the whole screen, with a timer on the bar.
- **Replay buffer** (opt-in, gpu-screen-recorder): keeps the last 30 s (or however long you like)
  in memory and saves them when you press your key, like ShadowPlay.
- **VPN**: NetworkManager VPNs and WireGuard in the control center and the bar.
- **Tailscale**: a control center tile that switches it on and off, with a page for the exit node
  (and LAN access through it) and the tailnet's devices, online or all; tap one to copy its address.
  Switching needs you to be Tailscale's operator (`sudo tailscale set --operator=$USER`).
- **Privacy chip** while the mic, camera or screen share is in use, or a recording runs (hover it to see which app).
- **On-screen display** for volume, mic, brightness, Caps / Num Lock, the keyboard layout, and switching
  Wi-Fi, Bluetooth, keep awake, night light, power mode or do not disturb on and off.
- **Hot corners** (opt-in): rest the pointer in a screen corner to open the overview, the
  launcher, or run any action or command.
- **Bluetooth battery** of connected headphones and the like, in the bar and the control center,
  with a warning when it runs low.
- **Rounded screen corners**, **weather** in the bar.
- **Material You colors** from your wallpaper via matugen, cross-faded on change, or a
  ready-made theme (Catppuccin, Gruvbox, Nord, Tokyo Night, Rosé Pine, Dracula, Everforest).
- **Other apps match the shell**: GTK 3 / 4 (libadwaita), Qt (qt5ct / qt6ct), kitty, foot,
  Alacritty and Ghostty get color files to include, plus your own templates.
- **One knob for motion**: `animation.bounce` goes from calm to jelly, `animation.speed` scales it all.
- **Hyprland, Niri and Sway**: the everyday parts work on all three; blur, the window overview,
  the dock and Alt + Tab need Hyprland ([more](#niri-and-sway)).

## Install (flake + home-manager)

```nix
# flake.nix inputs
mochi-shell = {
  url = "github:shalevc1098/mochi-shell";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.quickshell.follows = "quickshell"; # reuse the Quickshell you already build
};

# home-manager module
imports = [ inputs.mochi-shell.homeManagerModules.default ];
programs.mochi-shell.enable = true;
# programs.mochi-shell.systemd.enable = true; # or start it from your compositor's config (below)
# programs.mochi-shell.ocrLanguages = [ "eng" "deu" ]; # what the screen tools read (default English)
```

### Settings from Nix

`programs.mochi-shell.settings` takes the same keys as `config.json` (the table under
[Configure](#configure)):

```nix
programs.mochi-shell.settings = {
  theme.mode = "light";
  animation.bounce = 2;
  bar = {
    position = "left";
    workspaces.style = "dots";
  };
  dock.enabled = true;
};
```

What you set there always wins: mochi applies it over `config.json` as soon as home-manager
switches, and the Settings window locks those rows ("Set in your Nix config"). Everything you leave
out stays editable in Settings and is saved in `config.json`, and a key you remove from Nix goes
back to its default. Maps like `bar.widgets` merge with what Settings has.

Only one notification daemon can run at a time, so stop any other shell or daemon
(mako, dunst, swaync, ...) before switching.

### Login screen (NixOS)

mochi can also be your login screen: greetd runs a small Hyprland with a screen that looks like
mochi's lock screen. In your NixOS config (not home-manager):

```nix
imports = [ inputs.mochi-shell.nixosModules.greeter ];
programs.mochi-shell.greeter.enable = true; # turns on greetd
```

Each user's mochi leaves their colors, a copy of their wallpaper and their picture in
`/var/lib/mochi-greeter/users/<name>` (turn that off with `session.greeterSync`), since the login
screen can't read anyone's home. It remembers who logged in last and with which session. For the
same reason it only sees fonts installed for the whole system, besides the Google Sans Flex that
comes with mochi: if you chose another font for your shell, put it in `fonts.packages` too, or it
falls back to the default sans-serif.

## Hyprland (Lua config)

```lua
hl.exec_cmd("mochi")                                   -- at startup
hl.bind("SUPER + Space", hl.dsp.exec_cmd("mochi ipc call launcher toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("mochi ipc call panel toggle control"))
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("mochi ipc call session toggle"))
hl.bind("SUPER + Tab", hl.dsp.exec_cmd("mochi ipc call overview toggle"))
hl.bind("SUPER + V", hl.dsp.exec_cmd("mochi ipc call launcher clipboard"))
hl.bind("SUPER + F", hl.dsp.exec_cmd("mochi ipc call launcher search /"))       -- find files
hl.bind("SUPER + slash", hl.dsp.exec_cmd("mochi ipc call keybinds toggle"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("mochi ipc call wallpaper toggle"))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("mochi ipc call snip text"))   -- read / translate / search an area
hl.bind("ALT + Tab", hl.dsp.exec_cmd("mochi ipc call switcher next"))         -- window switcher
hl.bind("ALT + SHIFT + Tab", hl.dsp.exec_cmd("mochi ipc call switcher prev"))
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("mochi ipc call replay save"))      -- save the replay buffer
hl.bind("SUPER + ALT + S", hl.dsp.exec_cmd("mochi ipc call recognize start"))  -- what's this song?
```

The volume popup reacts to PipeWire directly, so your existing `wpctl` volume keys keep working.

To use the built-in lock screen, set `session.lock` to `mochi` (Settings > Lock and idle > Lock screen). If an idle
daemon such as hypridle locks your screen, have it run `mochi ipc call lock lock` (in hypridle:
`lock_cmd = mochi ipc call lock lock`); or let mochi handle idle itself (`idle.*`). Try the lock
screen first with `mochi ipc call lock preview`, which doesn't lock anything.

### Niri and Sway

mochi is made for Hyprland, but it runs under Niri and Sway (or i3) too: the bar's workspaces
and window title, launching apps, logging out and turning the screens off follow whichever one
you run (Niri through `niri msg --json event-stream`, Sway through its IPC). Start it and bind
keys to the same `mochi ipc call ...` commands in their config:

```kdl
// Niri (~/.config/niri/config.kdl)
spawn-at-startup "mochi"
binds {
    Mod+Space { spawn "mochi" "ipc" "call" "launcher" "toggle"; }
    Mod+N { spawn "mochi" "ipc" "call" "panel" "toggle" "control"; }
}
```

```
# Sway (~/.config/sway/config)
exec mochi
bindsym $mod+space exec mochi ipc call launcher toggle
bindsym $mod+n exec mochi ipc call panel toggle control
```

Hyprland-only parts stay Hyprland-only: blur, the window overview, the keybind cheatsheet, the
key mode, the keyboard layout pill, monitor settings and the taskbar, dock and window switcher
(they read Hyprland's window list).

## Configure

Everything lives in `~/.config/mochi-shell/config.json` (created on first run with every
default filled in). Edit it by hand and the shell updates instantly, or use the settings panel
(palette button in the control center, `mochi ipc call settings open bar`, or
`mochi ipc call settings search "gap"`): pages in groups with sub-pages, a search that shows the
matching settings right in the results, ready to change, named presets up front (bounce, speed,
bar and interface density) with a live motion preview, a search that knows other words for things
("transparency", "alt tab"), notes where something else decides a setting (an automation rule, a
monitor's own bar), and an **Advanced** switch (or a page's own "Advanced options") for the exact
sizes, gaps and timings. Profiles can be compared with what you have before switching. Every changed option gets a reset arrow, and there are "Reset
section", "Reset page" and (System page) "Reset everything" buttons.

| key | what it does |
| --- | --- |
| `theme.mode` | `dark` / `light` |
| `theme.palette` | `crisp` (neutral surfaces, solid accents, outlines, solid hover) or `tonal` (Material 3 tinted containers) |
| `theme.source` | `wallpaper` (matugen on your wallpaper), `color` (`theme.seedColor`) or `preset` (`theme.preset`) |
| `theme.preset` | a ready-made theme: `catppuccin` `gruvbox` `nord` `tokyonight` `rosepine` `dracula` `everforest` (dark or light by `theme.mode`) |
| `theme.apps` | apps that get the shell's colors: `gtk` `gtk3` `qt` `kitty` `foot` `alacritty` `ghostty`. Each is a file in `~/.local/state/mochi-shell/colors` that you include once from the app's config (Settings → Colors → Other apps shows the line); kitty reloads by itself |
| `theme.templates` | your own: `[{ "input": "~/x.tmpl", "output": "~/.config/x/colors" }]`, with `{{primary}}`, `{{on_primary}}`, `{{color0}}`..`{{color15}}`, `{{mode}}` filled in (`.strip` drops the `#`, `.rgb` gives `r, g, b`) |
| `theme.scheme` | matugen scheme: `scheme-tonal-spot`, `scheme-expressive`, `scheme-vibrant`, ... |
| `theme.wallpaperFile` | file containing the current wallpaper path (else `awww`/`swww query` is used) |
| `animation.bounce` | 0 = no overshoot, 1 = Material 3 Expressive, 2+ = jelly; drives every bounce: panels, the workspace pill, bar islands, tiles, the dock's launch hop, the ringing bell, the lock screen's shake |
| `animation.speed` | multiplies animation speed |
| `animation.overshoot` | px: the farthest anything swings past where it stops; a long move gets a smaller bounce instead of a bigger, faster one |
| `animation.scrollStep` | px a list moves for each notch of the mouse wheel (it glides there with the motion settings) |
| `bar.style` / `bar.position` / `bar.height` / `bar.margin` | `islands` `floating` `solid` / `top` `bottom` `left` `right` (left / right: a bar down the side, modules stacked) / px / gap to the screen edge |
| `bar.left` / `bar.center` / `bar.right` | modules: `launcher` `workspaces` `window` `clock` `media` `tray` `system` `keyboard` `clipboard` `caffeine` `status` `power` |
| `bar.radius` / `bar.padding` / `bar.spacing` / `bar.chipInset` | corner radius (-1 = fully round), island padding, gap between modules, pill inset |
| `bar.pills` / `bar.pillGap` / `bar.pillColor` / `bar.pillOpacity` | each module in a pill of its own (a small island each on an islands bar, a pill on a floating or solid one) / the gap between them / their color role or `#rrggbb` (`""` follows the bar) / their opacity (0 hides them; `bar.opacity` 0 hides the bar's own background) |
| `bar.widgets.<id>.group` | with `bar.pills`: neighbouring modules with the same group name share one pill (e.g. `cpu`, `memory` and `gpu` all `"stats"`); set by the links in Settings > Bar > Layout |
| `bar.background` / `bar.opacity` / `bar.border.*` | color role (`surface`, `surfaceContainer`, `primaryContainer`, ... or `#rrggbb`), opacity, border width / color |
| `bar.iconSize` / `bar.fontScale` | icon size and text scale inside the bar |
| `bar.iconColor` | every bar icon's color role or `#rrggbb` (`""` keeps them neutral; warnings stay red, switched-on ones accent) |
| `bar.iconGap` / `bar.modulePadding` / `bar.iconPadding` / `bar.widePadding` | inside a module: icon to text / padding of modules with text / of icon-only ones / of the clock, weather, status icons and system usage |
| `bar.clockGap` `bar.windowGap` `bar.windowPadding` `bar.mediaGap` `bar.trayGap` `bar.trayPadding` `bar.taskbarGap` `bar.avatarPadding` `bar.status.gap` `bar.system.gap` `bar.netSpeed.gap` `bar.lockKeys.gap` `bar.visualizer.gap` | the gaps and padding inside each module (px) |
| `bar.tooltipDelay` | ms the pointer rests on a module before its tooltip |
| `bar.shadow.*` | `enabled`, `blur`, `opacity`, `offsetY`, `spread` |
| `bar.workspaces.*` | `style` (`numbers` `dots` `pills`), `shown` (min slots), `max` (max slots, then it slides), `slotWidth` (0 = as tall as the modules), `inset`, `dotSize`, `pillWidth`, `pillHeight`, `activeHeight`, `overshoot` (px the active pill may swing past the workspace it lands on) |
| `bar.status.*` / `bar.system.*` | which status icons show (`network` `vpn` `bluetooth` `volume` `microphone` `dnd` `badge`) / CPU and memory toggles |
| `bar.windowTitleWidth` / `bar.mediaWidth` / `bar.systemMonitor` | title widths, app opened by the CPU & RAM module |
| `bar.launcherIcon` / `bar.launcherSymbol` / `bar.launcherImage` / `bar.launcherTint` | the launcher button: `mochi` (default), `distro` (your distro's logo), `symbol` (a Material Symbols name), `image` (a png / svg file); logo and image in the theme color |
| `bar.screens` | monitors that get a bar (empty = all) |
| `bar.widgets` | per-widget settings by the widget's id (`clock`, or `clock#2` for a second one): `actions` for `left` / `middle` / `right` / `scrollUp` / `scrollDown`, each `default`, `none`, an action (`panel:calendar`, `toggle:dnd`, `media:next`, `volume:up`, `workspace:next`, `tool:screenshot`, …) or `cmd:<command>`; its own `padding`, `gap`, `iconSize`, `textScale` over the bar's; and what it shows (clock `timeFormat` / `dateFormat` / `showDate`, `showValue`, workspaces `style`, a plugin's options) (Settings → Bar → Layout → the tune button on a widget) |
| `bar.monitors` | per-monitor changes by monitor name: `enabled`, `position`, `style`, `height`, `margin`, `left` / `center` / `right` (Settings → Layout → Monitors) |
| `bar.left/center/right` extra modules | `weather` `privacy` `avatar` `cpu` `memory` `gpu` `temperature` `disk` `taskbar` `netspeed` `vpn` `volume` `brightness` `bluetooth` `notifications` `notes` `screentime` `battery` `lockkeys` `submap` `lyrics` `visualizer` `nightlight` `theme` `powerprofile` `screenshot` `colorpicker` `wallpaper` `recognize` `osk` `ai` `settings` `spacer` `separator` `custom:N` `plugin:<folder>` |
| `bar.taskbar.*` | `scope` (`monitor` `workspace` `all`), `group` (one icon per app) |
| `bar.netSpeed.*` / `bar.lockKeys.*` | `download`, `upload`, `bits` / `caps`, `num`, `hideWhenOff` |
| `bar.visualizer.*` / `bar.spacerWidth` | `bars`, `onlyWhilePlaying` (needs cava) / width of `spacer` |
| `bar.custom` | list of your own modules, placed as `custom:0`, `custom:1`, ...: `{ name, icon, text, command, rightCommand, middleCommand, scrollUpCommand, scrollDownCommand, textCommand, interval }` |
| `appearance.*` | font, roundness, spacing, `panelOpacity` (whole shell), `blur`, shadows, `screenCorners`, `avatar` |
| `appearance.text.*` / `appearance.gaps.*` / `appearance.corners.*` | the sizes everything is built from (the scales above multiply them): text `xs` `sm` `md` `lg` `xl` `xxl` `huge`; gaps `xs` … `xl`, `buttonIcon`, `titleIcon`, `appIcon`, `tileIcon`, `launcherIcon`; corners `xs` … `xl` |
| `appearance.advancedSettings` | Settings also shows its advanced sections |
| `animation.timing.*` | ms (at speed 1) of `fast`, `normal`, `slow`, `fadeFast`, `fade`, `fadeSlow`, `exit`, `close`, `emphasized`, `press` |
| `panels.*` | `gap` (from the bar), `edge` (from the screen edges), `radius`, and the width / height of the control center, calendar, weather, media player (and `lyricsHeight`), AI chat (`aiHeight` 0: full height), system monitor, settings, notes, keybinds, welcome steps, tray menu, keyboard layouts, screen text and screen time |
| `launcher.width` / `launcher.rowHeight`, `notifications.panelWidth` / `notifications.gap`, `osd.width` / `osd.height` / `osd.bottom`, `clock.panelWidth` / `clock.panelHeight`, `wallpaper.pickerWidth` / `wallpaper.pickerHeight`, `polkit.width`, `session.lockFieldWidth` / `lockFieldHeight` / `lockMediaWidth` | sizes of those panels and popups |
| `dock.padding` / `dock.gap` / `dock.margin` / `dock.dotWidth` / `dock.focusedDotWidth` | the dock's padding, icon gap, distance from the edge, window dots |
| `desktop.noteWidth` `todoWidth` `weatherWidth` `mediaWidth` `visualizerWidth` `visualizerHeight` | base sizes of those desktop widgets (each placed one has its own scale too) |
| `theme.modeCommand` | run on every dark / light switch so apps follow (`{mode}` = dark / light), e.g. your own `theme {mode}` script |
| `theme.modeFile` | follow dark / light from a file your theme script writes (changes from it don't re-run `modeCommand`) |
| `session.*` | `lock` (a command, or `mochi` for the built-in lock screen), `lockPam`, suspend, logout, reboot, poweroff, `firmware` (restart into the UEFI setup) |
| `plugins.catalog` | where Settings' plugin catalog comes from (a URL to a JSON list like [`plugins/index.json`](plugins/index.json)) |
| `session.greeterSync` | leave your colors, wallpaper and picture for mochi's login screen (only when the NixOS greeter module is on) |
| `session.buttons` / `session.countdown` / `session.showShortcuts` | the power menu's buttons in order (`lock` `sleep` `logout` `restart` `shutdown` `firmware`) / seconds logout, restart and shutdown wait (press again to go now; 0 = off) / each button's number key on it (the keys work either way) |
| `launcher.*` | `maxResults`, `terminal`, `windows`, `actions`, `calculator`, `webSearch`, `searchUrl` |
| `launcher.files` / `launcher.fileFolders` | `/` in the launcher finds files and folders by name (Enter opens one, Shift+Enter the folder it's in) / where it looks (`["~"]`; hidden folders, and with `fd` what git ignores, are skipped) |
| `weather.*` | `enabled`, `location` (city; empty = from IP), `fahrenheit`, `refreshMinutes` |
| `wallpaper.*` | `dir`, `command` (`{path}` = the picture), `columns` |
| `wallpaper.perMonitor` / `wallpaper.monitorCommand` | each screen its own picture: the picker sets it on the screen it's open on (also `mochi ipc call wallpaper setOn <path> <monitor>`) / the command for one screen (`{monitor}` = its name; colors follow the last one picked) |
| `tools.*` | screenshot / annotate / color picker commands, `recordDir`, `recordAudio`, `recordMode` (`area` `screen`) |
| `tools.ocrLanguages` | pins the tesseract languages the screen tools read, `eng+deu` (`""` = the installed ones, each tried alone and together, best read kept; which are installed: the home-manager `ocrLanguages` option) |
| `tools.translateTo` / `tools.translateFrom` | language codes to translate into (`""` = the system's language) and from (`""` = detect it); pick from all ~250 of Google Translate's languages in the screen-text panel or Settings |
| `tools.translateRecent` | the last picked target languages, shown first in the picker |
| `media.*` | `coverColors` (the media panel's buttons, seek bar and lyrics, and the desktop media widget's play button and seek bar, take the song's cover colors; a black and white cover turns them grey), `coverBackdrop` (the cover, blurred, behind the media panel) |
| `lyrics.*` | `enabled` (look songs up on lrclib.net), `panel` (under the media panel's player; off until its lyrics button turns them on), `offset` (ms; + shows each line sooner), `barWidth` (the widest the `lyrics` bar module gets: it shows the line being sung at that line's width, and slides a longer one along); lyrics are kept in `~/.cache/mochi-shell/lyrics` |
| `recognize.*` | `source` (`system`: what the computer plays, or `mic`), `seconds` (how long it listens); "what's this song?" records that long with pw-record, asks Shazam through songrec and deletes the recording |
| `osk.*` | the on-screen keyboard: `reserve` (push windows up; off, it floats over them), `height`, `width` (at most); it sends keys with wtype |
| `ai.*` | the AI chat: `provider` (`anthropic` `openai` `gemini` `openrouter` `ollama` `custom`), `model` (empty: the provider's default, Claude Opus 5.5 for Anthropic), `baseUrl` (needed for `custom`), `system` (what the model is told first), `keepChat` (saved in `~/.local/state/mochi-shell/ai-chat.json`), `maxTokens` (Claude); keys are set in Settings > AI chat and kept in your keyring (else a private file), or read from `ANTHROPIC_API_KEY` / `OPENAI_API_KEY` / `GEMINI_API_KEY` / `OPENROUTER_API_KEY` |
| `nightLight.temperature` / `brightness.*` | night light kelvin / DDC brightness `enabled`, `linked`, `step` |
| `displays.keep` / `displays.monitors` | re-apply the kept monitor settings after every Hyprland start / reload / what's kept (set from Settings > Displays) |
| `calendar.sources` | `[{ "name": "Work", "url": "https://...ics" }, { "name": "Home", "path": "~/calendars/home" }, { "name": "iCloud", "kind": "caldav", "caldav": "caldav.icloud.com", "user": "me@icloud.com", "account": "<id>", "hidden": [] }]`; sign in to an account from Settings > System > Calendars (the password goes to the keyring through `secret-tool`, or without one to `~/.local/state/mochi-shell/calendar-secrets.json`, readable only by you; `hidden`: its calendars switched off) |
| `calendar.remind` / `calendar.refresh` | minutes before a timed event for a reminder (0 = none) / minutes between fetches |
| `clock.alarmSound` / `clock.volume` / `clock.snooze` / `clock.ringMinutes` | alarm and timer sound file (empty = mochi's soft beeping) / how loud it gets, in % (it starts at a third and swells over 15 s) / snooze minutes / stop ringing after (minutes) |
| `osd.*` | the on-screen display: `enabled`, `timeout` (ms), `position` (`bottom` `top`), and which ones besides volume and mic: `lockKeys`, `keyboardLayout`, `brightness`, and switching `wifi`, `bluetooth`, `keepAwake`, `nightLight`, `powerProfile`, `dnd` |
| `clipboard.*` | `autoPaste` (choosing an entry pastes it into the app you were in), `pasteDelay` (ms), `terminals` (apps that paste with Ctrl+Shift+V), `maxItems`; pins are kept in `~/.local/state/mochi-shell/clipboard-pins.json` |
| `bluetooth.lowBattery` / `bluetooth.barBattery` | percent a connected device warns at (0 = never) / the bar's Bluetooth module shows its battery |
| `hotCorners.*` | `enabled`, `topLeft` / `topRight` / `bottomLeft` / `bottomRight` (an action like `panel:overview`, `panel:launcher`, `toggle:dnd`, or `cmd:<command>`; `none`), `delay` (ms), `size` (px), `ignoreFullscreen`, `outerOnly` (not where two monitors meet) |
| `switcher.*` | `style` (`cards` `icons`), `order` (`recent` `workspace`), `scope` (`all` `monitor` `workspace`), `cardWidth`, `showTitles`, `releaseToSwitch` (letting go of Alt switches) |
| `screenTime.*` | `enabled`, `idleAfter` (minutes without input that stop the count), `keepDays`, `ignore` (app ids); kept in `~/.local/state/mochi-shell/screentime.json` |
| `replay.*` | `enabled` (keep it running from login), `seconds`, `capture` (`portal`: pick a screen once, it's remembered; or a monitor name, which needs NixOS's `programs.gpu-screen-recorder.enable`), `fps`, `quality`, `audio` (`default_output`, `default_input`, `""`), `codec`, `dir`, `notify`, `showInBar` (an icon in the privacy module; click it to save), `command` |
| `dock.*` | `enabled`, `autoHide`, `pinned`, `iconSize`, `magnify`, `showRunning` |
| `notifications.*` | `dnd`, `timeout`, `maxPopups`, `width`, `persist` |
| `notifications.rules` | per-app: `{ "app name": "quiet" or "mute" }` (Settings > Notifications > Per app) |
| `idle.enabled` / `idle.lockAfter` / `idle.screenOffAfter` / `idle.suspendAfter` | lock, turn the screens off and sleep after that many idle minutes (0 = never); off by default, leave it off if hypridle does this |
| `polkit.enabled` | mochi answers admin password prompts (when no other polkit agent runs) |
| `automation.rules` | rules that change things by themselves while their conditions hold (Settings → Automation): `when` any of `fullscreen`, `app` (regex), `battery` (`battery` / `plugged` / `below:20`), `media` (`playing` / `stopped`), `time` (`22:00-07:00`), `sun` (`day` / `night`), `workspace`; `then` any of `gameMode`, `dnd`, `keepAwake`, `nightLight`, `hideBar`, `theme`, `powerProfile`, `onEnter` / `onExit` commands |
| `automation.hooks` | commands on events (`startup`, `lock`, `unlock`, `wallpaper`, `colors`, `theme`, `battery`, `plugged`, `batteryLow`, `monitorAdded`, `monitorRemoved`, `workspace`, `dnd`), with `$MOCHI_EVENT` and `$MOCHI_VALUE` set |
| `automation.batteryLow` | percent under which the `batteryLow` hook fires |
| `desktop.enabled` / `desktop.grid` | desktop widgets on or off / snap step while arranging (px) |
| `desktop.widgets` | placed widgets: `{ id, type, screen, x, y, scale, ...options }`; types `clock` (`style`: `stacked` `digital` `metro` `words` with `background` `solid`/`transparent`, stacked and digital with `shape` `pill`/`rounded`; dials `analog` (scallop, `date: true` adds the weekday and date on the rim) `numeral` `day` `clover` `dots`, with `seconds`), `glance`, `weather` (`city: true` shows the place's name), `calendar`, `media`, `sysmon`, `photo` (`dir`, `minutes`, `shape`: `rounded` `circle` `arch` `pill` `clover`), `note` (`text`), `todo`, `countdown` (`title`, `date`), `visualizer`. Each can set its own colors: `accent` (`primary` `secondary` `tertiary` or a `#rrggbb`; a note's paper), `cardColor` (`bar`, the default: the bar's color and opacity; `dark` `tinted` `neutral`) and `opacity` (0.1-1) for the card behind it. Easier from Settings > Look or "Arrange" |
| `controlCenter.tiles` | the control center's tiles in order, each `{ id, size }` (`size` 1-4 quarters of the width; 1 shows just the icon, right-click opens its page); ids `network` `vpn` `tailscale` `bluetooth` `dnd` `awake` `nightLight` `darkTheme` `power`, the ones left out hidden. Easier with the panel's pencil button |

## Profiles

Settings → System → Profiles saves everything you have (bar, colors, widgets, every setting)
under a name and switches between them; a switch keeps what you had, so "Undo the switch" brings
it back. Each profile is a file in `~/.config/mochi-shell/profiles`: copy one to share it, drop
one in to add it. From scripts or hooks: `mochi ipc call profiles apply "Gaming"`.

## Plugins

A plugin is a folder in `~/.config/mochi-shell/plugins` with a `plugin.json` and QML files. It can
add a bar widget, a desktop widget or both; they show up in Settings (Layout's Add list, Look >
Desktop widgets) like mochi's own, and Settings > Bar > Plugins lists what was found and why one
doesn't load. Saving `plugin.json` or a widget's file updates it on screen right away; for other
files in the folder, press "Reload mochi" there (or `mochi ipc call plugins reload`).

```json
{
  "name": "Uptime",
  "icon": "timer",
  "description": "How long this computer has been on",
  "bar": "Bar.qml",
  "desktop": "Desktop.qml",
  "options": [
    { "key": "long", "label": "Wording", "choices": [["", "3h 12m"], [true, "3 hours, 12 minutes"]] },
    { "key": "label", "label": "Label", "placeholder": "Up" }
  ]
}
```

- `icon` is a [Material Symbols](https://fonts.google.com/icons) name. `options` become controls
  in Settings: a text field, or buttons when `choices` lists `[value, label]` pairs (`""` = not set).
- A **bar widget** is placed as `plugin:<folder>` (more than once as `plugin:<folder>#2`). Its root
  must declare `bar` and `widgetId`; the bar's `Chip` (`import qs.modules.bar`) has both and gives
  it the bar's look, a tooltip (`tip`) and the click / scroll actions set in Settings. It may also
  declare `plugin` (its plugin.json plus `dir`) and `options` (its settings, `bar.widgets.<id>`).
  Handy: `bar.iconSize`, `bar.textSmall`, `bar.toggle("system", item)` (open a panel from it).
- A **desktop widget** is placed with type `plugin:<folder>`. Its root must declare `widget` (its
  settings in `desktop.widgets`, options included); it may declare `editing` and `plugin`, and set
  `shown: false` to hide while it has nothing to show. `WCard` (`import qs.modules.desktop`) is
  the card mochi's own widgets sit on.
- mochi's pieces are all importable: `qs.theme` (`Colors`, `Style`, `Motion`), `qs.components`
  (`MText`, `Icon`, `IconLabel`, `MButton`, `Anim`...), `qs.services` (`Audio`, `Players`,
  `SysStats`, `Weather`, `Hypr`, `Apps.run(command)`...) and `qs.config` (`Config`).
- Other QML files in the folder are used by their file name (`Uptime.qml` -> `Uptime { }`).

`examples/plugins/uptime` is the plugin above, ready to copy into the plugins folder.

### The catalog

Settings > Bar > Plugins > Get plugins lists plugins people share, with an Install / Update /
Remove button each. The list is [`plugins/index.json`](plugins/index.json) in this repo (another
one can be set in `plugins.catalog`); add yours there in a pull request:

```json
{ "id": "uptime", "name": "Uptime", "icon": "timer", "description": "How long this computer has been on",
  "author": "you", "repo": "you/your-repo", "ref": "main", "path": "uptime", "version": "1" }
```

`id` is the folder it's installed as (lowercase letters, digits, `-` and `_`), `path` the folder
in your repo that holds its `plugin.json`, `ref` a branch or tag. Raise `version` when you change
it, and people see an Update button. A plugin runs inside the shell with all of its rights:
only plugins whose code was read get in.

## Blur

With `appearance.blur` on, mochi registers its own Hyprland layer rule at startup (and again
after every Hyprland config reload): blur behind its see-through surfaces, and no compositor
open / close animation (mochi animates itself). Lower Settings > Appearance > Shape and size > Panel opacity to see it.

## IPC

`mochi ipc show` lists everything. Common calls:

```
mochi ipc call launcher toggle
mochi ipc call launcher clipboard
mochi ipc call launcher search "/notes"        # opened with this typed (/ files, : emoji, = math)
mochi ipc call panel toggle control|notifications|calendar|media|session|settings
mochi ipc call settings open colors|bar|barSpacing|layout|dock|... # any page id (Settings.qml `pages`)
mochi ipc call settings search "text"           # Settings with this search
mochi ipc call notifs toggle | toggleDnd | clear | clearApp "app" | test "title" "body"
mochi ipc call volume up | down | mute | micMute
mochi ipc call brightness up | down | set 60     # focused monitor (DDC), with the popup
mochi ipc call displays identify
mochi ipc call notes toggle todo|notes | add "buy milk" | note "text"
mochi ipc call clock toggle alarms|timers|stopwatch | timer 25m | alarm 07:30 | stopwatch | stop | snooze
mochi ipc call theme toggleMode | setMode light | regenerate
mochi ipc call keepAwake toggle
mochi ipc call rules active                     # the automation rules applying right now
mochi ipc call profiles list | apply "name" | save "name" | undo
mochi ipc call plugins list | reload            # the plugins found / restart mochi to load every file again
mochi ipc call overview toggle
mochi ipc call switcher next | prev | commit | cancel   # Alt + Tab (letting go of Alt commits)
mochi ipc call replay save | start | stop | toggle | isRunning
mochi ipc call recognize start | mic | isBusy   # what's this song? (the answer comes as a notification)
mochi ipc call osk toggle | open | hide | isOpen   # the on-screen keyboard, on the focused screen
mochi ipc call ai toggle | ask "question" | stop | newChat   # the AI chat
mochi ipc call screentime toggle | today        # the panel / today's time per app
mochi ipc call calendar refresh | today | next | errors   # fetch now / today's events / the next one within a day
mochi ipc call wallpaper toggle | random | set /path/to/image
mochi ipc call wallpaper setOn /path/to/image DP-1   # on one screen
mochi ipc call keybinds toggle
mochi ipc call system toggle cpu|memory
mochi ipc call lock lock | preview | endPreview
mochi ipc call record toggle area|screen     # again to stop
mochi ipc call snip text | copy | translate | search | lens   # pick an area, then read / copy / translate / web-search its text, or Google Lens it
mochi ipc call desktop edit | done | toggle | undo | redo   # arrange desktop widgets (Ctrl+Z / Ctrl+Shift+Z while arranging)
```

## Develop

```
nix develop
qs -p ./shell        # hot reloads on every save
scripts/dev/run      # or: restart it and show new warnings (also ipc, log, cfgset, click, shot)
```

`AGENTS.md` has the project's layout, conventions and the gotchas learned so far, for people and
AI assistants alike (`CLAUDE.md` and `GEMINI.md` point to it).

## License

[MIT](LICENSE). The emoji list (`shell/assets/emoji.tsv`) is built from Unicode's emoji data and
CLDR annotations (© Unicode, Inc., [Unicode License v3](https://www.unicode.org/license.txt)).
The shell's font, [Google Sans Flex](https://github.com/googlefonts/googlesans-flex)
(`shell/assets/fonts`), is © 2015 The Google Sans Flex Authors, under the
[SIL Open Font License 1.1](shell/assets/fonts/GoogleSansFlex-OFL.txt). Symbols it lacks come from
GNU FreeFont's FreeSans (GPL 3 with the font exception), which the package installs from nixpkgs
and this repo doesn't include.
The pull request review workflow (`.github/workflows/claude-review.yml`) is adapted from
[DankMaterialShell](https://github.com/duxlabs-dev/dux-shell)'s (© 2025 Avenge Media LLC,
[MIT](https://github.com/duxlabs-dev/dux-shell/blob/master/LICENSE)).
