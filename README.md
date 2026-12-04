# mochi-shell

A soft, bouncy Material 3 desktop shell for Hyprland, built on [Quickshell](https://quickshell.org).

- **Bar**: launcher button, workspaces (numbers, dots or pills; occupied ones melt into one
  capsule, the active pill stretches as it travels, and past the last slot the strip slides
  along), focused window, clock, now playing, tray, CPU & RAM, keyboard layout, clipboard,
  keep awake, status icons, power. Optional modules: running apps (taskbar), network speed,
  volume, brightness, Bluetooth, notification bell, battery, Caps / Num Lock, audio visualizer
  (cava), one-tap night light / dark-light / power mode / screenshot / color picker / wallpaper /
  settings buttons, spacers and separators, and your own **custom modules** (icon, text, click and
  scroll commands, live command output). Rest the pointer on a module for a tooltip. Three styles
  (islands / floating / solid), top or bottom, and nearly every size, color, spacing and shadow is adjustable.
- **Panels** grow out of the chip that opened them and bounce into place:
  - **Launcher**: apps (fuzzy, with desktop actions like "New private window"), open windows,
    shell actions (lock, reboot, settings, ...), `=` calculator, `>` run a command,
    `;` clipboard history with image previews, `:` emoji and symbols (Enter copies), `?` web search.
  - **Control center**: quick actions (area / screen / annotated screenshots, color picker,
    text from the screen, screen recording, wallpaper), volume and mic with device pickers and per-app volume,
    monitor brightness over DDC, Wi-Fi, Bluetooth, do not disturb, keep awake, night light,
    dark theme, power mode, media.
  - **Notifications** (click the bell): history with do not disturb and "clear all".
  - **System** (click the CPU or memory pill): CPU / memory / GPU / disk cards with live graphs,
    and a live process list (search, sort by CPU or memory, end or force-kill).
  - **Keyboard layouts** (click the layout pill; right click cycles).
  - Clicking the network / Bluetooth / volume icon opens the control center on that page.
  - **Calendar** with weather (now, next hours, next days), **media player**, **tray menus**,
    **power menu**, **wallpaper picker**, **keybind cheatsheet** (read from your Hyprland config),
    **window overview** with live previews, and **settings** with pages for everything.
- **Lock screen** (opt-in): blurred wallpaper, clock, weather, password dots that pop in, a
  shake on a wrong password, media and power buttons. `mochi ipc call lock preview` to try it safely.
- **Dock** (opt-in): pinned + running apps, magnify wave, launch bounce, window dots, auto-hide.
- **Notifications**: full daemon with popups you can fling away, actions, images, quick reply
  for chat apps, a bell with the unread count that opens the history (grouped by app, survives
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
- **Calendar events** from Google Calendar (its secret iCal address), any iCal link, or a folder
  of .ics files (CalDAV synced with vdirsyncer): dots on busy days and the day's agenda in the
  calendar panel, the next event in At a glance, and a reminder before each one.
- **Alarms, timers and a stopwatch** like Google Clock (right click the bar clock): several
  timers with rings, laps, repeating alarms with snooze; it rings with a popup and a soft beep
  that swells in, and the bar clock shows a countdown pill while something runs.
- **Screen recording** of an area you pick or the whole screen, with a timer on the bar.
- **VPN**: NetworkManager VPNs and WireGuard (and Tailscale if you want) in the control center
  and the bar.
- **Privacy chip** while the mic, camera or screen share is in use, or a recording runs (hover it to see which app).
- **Popups** for volume, mic, brightness, Caps / Num Lock and the keyboard layout,
  **rounded screen corners**, **weather** in the bar.
- **Material You colors** from your wallpaper via matugen, cross-faded on change.
- **One knob for motion**: `animation.bounce` goes from calm to jelly, `animation.speed` scales it all.

## Install (flake + home-manager)

```nix
# flake.nix inputs
mochi-shell = {
  url = "path:/home/you/dev/mochi-shell"; # or a git URL
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.quickshell.follows = "quickshell"; # reuse the Quickshell you already build
};

# home-manager module
imports = [ inputs.mochi-shell.homeManagerModules.default ];
programs.mochi-shell.enable = true;
# programs.mochi-shell.systemd.enable = true; # or start it from Hyprland (below)
# programs.mochi-shell.ocrLanguages = [ "eng" "heb" ]; # what the screen tools read (default English)
```

Only one notification daemon can run at a time, so stop any other shell or daemon
(mako, dunst, swaync, ...) before switching.

## Hyprland (Lua config)

```lua
hl.exec_cmd("mochi")                                   -- at startup
hl.bind("SUPER + Space", hl.dsp.exec_cmd("mochi ipc call launcher toggle"))
hl.bind("SUPER + N", hl.dsp.exec_cmd("mochi ipc call panel toggle control"))
hl.bind("SUPER + Escape", hl.dsp.exec_cmd("mochi ipc call session toggle"))
hl.bind("SUPER + Tab", hl.dsp.exec_cmd("mochi ipc call overview toggle"))
hl.bind("SUPER + V", hl.dsp.exec_cmd("mochi ipc call launcher clipboard"))
hl.bind("SUPER + slash", hl.dsp.exec_cmd("mochi ipc call keybinds toggle"))
hl.bind("SUPER + W", hl.dsp.exec_cmd("mochi ipc call wallpaper toggle"))
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("mochi ipc call snip text"))   -- read / translate / search an area
```

The volume popup reacts to PipeWire directly, so your existing `wpctl` volume keys keep working.

To use the built-in lock screen, set `session.lock` to `mochi` (Settings > System) and point
hypridle at it: `lock_cmd = mochi ipc call lock lock`. Try it first with
`mochi ipc call lock preview`, which doesn't lock anything.

## Configure

Everything lives in `~/.config/mochi-shell/config.json` (created on first run with every
default filled in). In settings, every changed option gets a reset arrow, and there are
"Reset section", "Reset page" and (System page) "Reset everything" buttons. Edit it by hand and the shell updates instantly, or use the settings panel
(palette button in the control center, or `mochi ipc call settings open bar`), which has pages
for Look, Motion, Bar, Layout (add / remove / move bar modules) and Alerts.

| key | what it does |
| --- | --- |
| `theme.mode` | `dark` / `light` |
| `theme.palette` | `crisp` (neutral surfaces, solid accents, outlines, solid hover) or `tonal` (Material 3 tinted containers) |
| `theme.source` | `wallpaper` (matugen on your wallpaper) or `color` (`theme.seedColor`) |
| `theme.scheme` | matugen scheme: `scheme-tonal-spot`, `scheme-expressive`, `scheme-vibrant`, ... |
| `theme.wallpaperFile` | file containing the current wallpaper path (else `awww`/`swww query` is used) |
| `animation.bounce` | 0 = no overshoot, 1 = Material 3 Expressive, 2+ = jelly; drives every bounce: panels, the workspace pill, bar islands, tiles, the dock's launch hop, the ringing bell, the lock screen's shake |
| `animation.speed` | multiplies animation speed |
| `bar.style` / `bar.position` / `bar.height` / `bar.margin` | `islands` `floating` `solid` / `top` `bottom` / px / gap to the screen edge |
| `bar.left` / `bar.center` / `bar.right` | modules: `launcher` `workspaces` `window` `clock` `media` `tray` `system` `keyboard` `clipboard` `caffeine` `status` `power` |
| `bar.radius` / `bar.padding` / `bar.spacing` / `bar.chipInset` | corner radius (-1 = fully round), island padding, gap between modules, pill inset |
| `bar.background` / `bar.opacity` / `bar.border.*` | color role (`surface`, `surfaceContainer`, `primaryContainer`, ... or `#rrggbb`), opacity, border width / color |
| `bar.iconSize` / `bar.fontScale` | icon size and text scale inside the bar |
| `bar.shadow.*` | `enabled`, `blur`, `opacity`, `offsetY`, `spread` |
| `bar.workspaces.*` | `style` (`numbers` `dots` `pills`), `shown` (min slots), `max` (max slots, then it slides) |
| `bar.status.*` / `bar.system.*` | which status icons show (`network` `vpn` `bluetooth` `volume` `microphone` `dnd` `badge`) / CPU and memory toggles |
| `bar.windowTitleWidth` / `bar.mediaWidth` / `bar.systemMonitor` | title widths, app opened by the CPU & RAM module |
| `bar.launcherIcon` / `bar.launcherSymbol` / `bar.launcherImage` / `bar.launcherTint` | the launcher button: `mochi` (default), `distro` (your distro's logo), `symbol` (a Material Symbols name), `image` (a png / svg file); logo and image in the theme color |
| `bar.screens` | monitors that get a bar (empty = all) |
| `bar.left/center/right` extra modules | `weather` `privacy` `avatar` `cpu` `memory` `gpu` `temperature` `disk` `taskbar` `netspeed` `vpn` `volume` `brightness` `bluetooth` `notifications` `notes` `battery` `lockkeys` `visualizer` `nightlight` `theme` `powerprofile` `screenshot` `colorpicker` `wallpaper` `settings` `spacer` `separator` `custom:N` |
| `bar.taskbar.*` | `scope` (`monitor` `workspace` `all`), `group` (one icon per app) |
| `bar.netSpeed.*` / `bar.lockKeys.*` | `download`, `upload`, `bits` / `caps`, `num`, `hideWhenOff` |
| `bar.visualizer.*` / `bar.spacerWidth` | `bars`, `onlyWhilePlaying` (needs cava) / width of `spacer` |
| `bar.custom` | list of your own modules, placed as `custom:0`, `custom:1`, ...: `{ name, icon, text, command, rightCommand, middleCommand, scrollUpCommand, scrollDownCommand, textCommand, interval }` |
| `appearance.*` | font, roundness, spacing, `panelOpacity` (whole shell), `blur`, shadows, `screenCorners`, `avatar` |
| `theme.modeCommand` | run on every dark / light switch so apps follow (`{mode}` = dark / light), e.g. your own `theme {mode}` script |
| `theme.modeFile` | follow dark / light from a file your theme script writes (changes from it don't re-run `modeCommand`) |
| `session.*` | `lock` (a command, or `mochi` for the built-in lock screen), `lockPam`, suspend, logout, reboot, poweroff |
| `launcher.*` | `maxResults`, `terminal`, `windows`, `actions`, `calculator`, `webSearch`, `searchUrl` |
| `weather.*` | `enabled`, `location` (city; empty = from IP), `fahrenheit`, `refreshMinutes` |
| `wallpaper.*` | `dir`, `command` (`{path}` = the picture), `columns` |
| `tools.*` | screenshot / annotate / color picker commands, `recordDir`, `recordAudio`, `recordMode` (`area` `screen`) |
| `tools.ocrLanguages` | pins the tesseract languages the screen tools read, `eng+heb` (`""` = the installed ones, each tried alone and together, best read kept; which are installed: the home-manager `ocrLanguages` option) |
| `tools.translateTo` / `tools.translateFrom` | language codes to translate into (`""` = the system's language) and from (`""` = detect it); pick from all ~250 of Google Translate's languages in the screen-text panel or Settings |
| `tools.translateRecent` | the last picked target languages, shown first in the picker |
| `nightLight.temperature` / `brightness.*` | night light kelvin / DDC brightness `enabled`, `linked`, `step` |
| `displays.keep` / `displays.monitors` | re-apply the kept monitor settings after every Hyprland start / reload / what's kept (set from Settings > Displays) |
| `calendar.sources` | `[{ "name": "Work", "url": "https://...ics" }, { "name": "Home", "path": "~/calendars/home" }]` (Settings > System > Calendars) |
| `calendar.remind` / `calendar.refresh` | minutes before a timed event for a reminder (0 = none) / minutes between fetches |
| `clock.alarmSound` / `clock.volume` / `clock.snooze` / `clock.ringMinutes` | alarm and timer sound file (empty = mochi's soft beeping) / how loud it gets, in % (it starts at a third and swells over 15 s) / snooze minutes / stop ringing after (minutes) |
| `osd.*` | popups: `enabled`, `timeout` (ms), and which ones besides volume and mic: `lockKeys`, `keyboardLayout`, `brightness` |
| `dock.*` | `enabled`, `autoHide`, `pinned`, `iconSize`, `magnify`, `showRunning` |
| `notifications.*` | `dnd`, `timeout`, `maxPopups`, `width`, `persist` |
| `notifications.rules` | per-app: `{ "app name": "quiet" or "mute" }` (Settings > Alerts > Apps) |
| `idle.enabled` / `idle.lockAfter` / `idle.screenOffAfter` / `idle.suspendAfter` | lock, turn the screens off and sleep after that many idle minutes (0 = never); off by default, leave it off if hypridle does this |
| `polkit.enabled` | mochi answers admin password prompts (when no other polkit agent runs) |
| `desktop.enabled` / `desktop.grid` | desktop widgets on or off / snap step while arranging (px) |
| `desktop.widgets` | placed widgets: `{ id, type, screen, x, y, scale, ...options }`; types `clock` (`style`: `stacked` `digital` `metro` `words` with `background` `solid`/`transparent`; dials `analog` (scallop, `date: true` adds the weekday and date on the rim) `numeral` `day` `clover` `dots`, with `seconds`), `glance`, `weather`, `calendar`, `media`, `sysmon`, `photo` (`dir`, `minutes`, `shape`: `rounded` `circle` `arch` `pill` `clover`), `note` (`text`), `todo`, `countdown` (`title`, `date`), `visualizer`. Easier from Settings > Look or "Arrange" |
| `vpn.tailscale` | list Tailscale next to NetworkManager VPNs |

## Blur

With `appearance.blur` on, mochi registers its own Hyprland layer rule at startup (and again
after every Hyprland config reload): blur behind its see-through surfaces, and no compositor
open / close animation (mochi animates itself). Lower Settings > Look > Shell opacity to see it.

## IPC

`mochi ipc show` lists everything. Common calls:

```
mochi ipc call launcher toggle
mochi ipc call launcher clipboard
mochi ipc call panel toggle control|notifications|calendar|media|session|settings
mochi ipc call settings open look|motion|bar|layout|alerts
mochi ipc call notifs toggle | toggleDnd | clear | clearApp "app" | test "title" "body"
mochi ipc call volume up | down | mute | micMute
mochi ipc call brightness up | down | set 60     # focused monitor (DDC), with the popup
mochi ipc call displays identify
mochi ipc call notes toggle todo|notes | add "buy milk" | note "text"
mochi ipc call clock toggle alarms|timers|stopwatch | timer 25m | alarm 07:30 | stopwatch | stop | snooze
mochi ipc call theme toggleMode | setMode light | regenerate
mochi ipc call keepAwake toggle
mochi ipc call overview toggle
mochi ipc call wallpaper toggle | random | set /path/to/image
mochi ipc call keybinds toggle
mochi ipc call system toggle cpu|memory
mochi ipc call lock lock | preview
mochi ipc call record toggle area|screen     # again to stop
mochi ipc call snip text | copy | translate | search | lens   # pick an area, then read / copy / translate / web-search its text, or Google Lens it
mochi ipc call desktop edit | done | toggle | undo | redo   # arrange desktop widgets (Ctrl+Z / Ctrl+Shift+Z while arranging)
```

## Develop

```
nix develop
qs -p ./shell        # hot reloads on every save
```
