# mochi-shell: notes for AI assistants and contributors

A custom desktop shell built with Quickshell (QtQuick/QML) for Hyprland (Niri and Sway too),
packaged with Nix. Command name: `mochi`. This file is the one source of the project's working
knowledge: Claude (`CLAUDE.md`), Gemini (`GEMINI.md`), Codex, Cursor, Copilot and others all read
it. Keep it current when you learn something the hard way, and keep it tool-neutral.

The repo is public: keep this file about the project. Notes about your own machine (its monitors,
services, paths, what to put back after a test) go in `AGENTS.local.md`, which git ignores; read it
if it's there.

## Rules
- Keep it simple. No library or framework for a small problem.
- A question gets an answer, not an edit: change code only when asked to.
- Never commit, push or open a PR unless asked. Point out glaring problems you notice on the way.
- One change per commit (and per PR): an unrelated fix, a cleanup or a changed default goes in a
  commit of its own, so each can be reviewed and reverted alone.
- The shell runs all day: check every change for idle CPU, timers, extra processes and memory that
  stays. Long-running helpers go through `Session.tied([...])` so they die with mochi. Follow change
  signals instead of polling; poll only what has none, and only while something shows it (the
  Tailscale tile, lyrics). Make what a setting turns off, or nothing shows, only when it's needed
  (a `Loader`, as `PanelSlot` does for panels).
- mochi never puts the user's location (the weather's place or coordinates) on the bar, panels,
  tooltips or widgets, or in its log: screens end up in screenshots and shares, logs in bug reports.
- No hardcoded colors, sizes or timings: use `Colors`, `Style` and `Motion`, and make any size that
  could be a setting a real setting (see "New option" below). Animate with `Anim` / `CAnim`.
- Every Settings row has a plain-words label and a one-line description; presets up front, exact
  values behind Advanced.
- Comments say why (a trap, a workaround, what went wrong before) in plain words, not what the next
  line does.
- Don't edit generated files by hand: `shell/assets/emoji.tsv` (scripts/gen-emoji.py, from
  nixpkgs#unicode-emoji and nixpkgs#cldr-annotations), `shell/assets/beep.wav`
  (scripts/gen-beep.py) and `shell/assets/fonts/GoogleSansFlex-*.ttf` (scripts/gen-fonts.py, from
  Google's variable font).
- Prove a change in the running shell (screenshot, recording, log, a measured pixel) before calling
  it done, and put back whatever the test changed.
- Commit messages: a short imperative summary in sentence case ("Keep the workspace numbers on one
  baseline"), then, only when a reader would miss it, a few plain sentences on why (never a list
  of what the diff shows). Commits and PRs carry no AI attribution lines or session links.
- The shell's font is Google Sans Flex, shipped in `shell/assets/fonts` (SIL OFL, its license
  beside it) and loaded by `Style`, with FreeSans (installed by the package) for the symbols it
  lacks; keep it.

## Goals
- First priority: a working shell that is fully usable as a daily driver. Unique "signature"
  features come later, only after the basics are solid.
- Very customizable: a user settings file controls layout, modules, colors and how animations feel.
- Material 3 / Material You look; colors generated from the wallpaper via matugen.
- Bouncy, spring-based animations everywhere (Material 3 Expressive motion feel).

## Environment
- Developed on NixOS + Hyprland (Lua config). Package everything as a Nix flake that a system
  config can import. mochi never writes the user's Hyprland or system config.
- Quickshell 0.3.x. Lua Hyprland changes dispatcher syntax (`hl.dsp.focus({ workspace = "3" })`);
  use the helpers in `services/Hypr.qml`, which handle both syntaxes.

## Layout (`shell/` is the Quickshell config root; modules import as `qs.<dir>`)
- `config/Config.qml`: JSON settings (FileView + JsonAdapter), hot-reloads, debounced writes.
- `theme/`: `Colors` (M3 roles from matugen, cached in ~/.cache/mochi-shell), `Style` (fonts,
  radii, spacing), `Motion` (durations + bezier springs scaled by `animation.bounce/speed`).
- `services/`: singletons wrapping system state (Ui panel state, Hypr, Audio, Players, Net, Bt,
  Notifs, Apps, Time, Session, SysStats, Kb, Clip, Wall, Weather, Binds, Tools, Brightness,
  Privacy, Lock, Procs, LockKeys, Visualizer, Idle, Polkit, Desktop, Timers, Agenda, Notes, Displays, Snip,
  Actions, Rules, Hooks, Plugins, Profiles, Switcher, ScreenTime, Replay, AppColors, Files,
  Greeter, GreeterSync, Lyrics, Recognize, Osk, Ai, Wm, Tailscale, PowerMode).
- `theme/Presets.js`: the ready-made themes (`theme.source: "preset"`) and the terminal colors
  (color0..15) derived for any palette. `services/AppColors.qml` writes the shell's colors for
  GTK / Qt / terminals and `theme.templates` into ~/.local/state/mochi-shell/colors.
- `components/`: shared widgets. `Popout` is the base of every panel (grows out of the chip
  that opened it); its `backdrop` is a panel's own background, drawn inside the frame so it
  follows the frame's bounce (the media panel's blurred cover). Use `Anim`/`CAnim` for all
  animations so the motion settings apply. Bar chips
  get a hover `Tooltip` by setting `tip` (a PopupWindow, since the bar window is only bar-tall);
  `tipBody` draws a card there instead (the weather's `WeatherTip`), made only while it shows.
  `CoverColors` gives a player the song's cover colors (`media.coverColors`): the media panel's
  card and the desktop media widget.
- `modules/`: `Shell.qml` creates per monitor a bar window + an overlay window (only visible
  while a panel is open; full screen so a dimming panel's scrim covers the bars too, with the panels
  kept out of Hyprland's reserved space). Each panel sits in a `PanelSlot`: made when it opens and
  let go a minute after it's gone (all of them made at startup held ~220 MB of ~430). `always:
  true` keeps the launcher, control center, overview and settings (made late, their first opening
  dropped frames as pictures came in, or started ~80 ms later). A panel whose content loads when
  it's made holds its growing with `preparing` until that's in (the wallpaper picker's pictures),
  so it reaches the GPU before the panel moves. A panel can't open itself or follow a service while closed:
  open it from a service with `Ui.open`, and read what it shows in `onOpened` / on creation. Popups (`notifications/`, `osd/`) are
  their own Overlay-layer windows. `lock/` (session lock + preview), `corners/`, `dock/` too.
  `desktop/`: desktop widgets (`DesktopWidgets`: one window per monitor for the quiet ones, see
  `Desktop.quiet`, and one each for those that move or take clicks; `Frame` = placement/drag,
  `W*.qml` = the widgets; catalog + edit state in `services/Desktop.qml`). A widget takes its accent
  and card colors from its own `Look` (`root.look.accent*` / `root.look.card`), never
  `Colors.primary*` / `Colors.widget`, so its per-widget `accent` / `cardColor` / `opacity` apply.
  `weather/`: the weather panel (the weather chip opens it; the clock opens the calendar).
  `clock/`: the alarms / timers / stopwatch panel and the ringing popup (state in
  `services/Timers.qml`, saved in ~/.local/state/mochi-shell/clock.json). `notes/`: the to-do /
  notes panel (state in `services/Notes.qml`, saved in ~/.local/state/mochi-shell/notes.json).
  `displays/`: the Identify overlay (monitor settings: `services/Displays.qml` +
  `settings/DisplaysPage.qml`).
  `snip/`: the screen tools (area picker = per-monitor still frame, result panel; logic in
  `services/Snip.qml`: tesseract OCR via `helpers/ocr.py`, Google Translate over XHR, Lens via a
  self-posting page). `switcher/`: Alt + Tab (MRU list in `services/Switcher.qml`; the panel
  commits on the Alt key's release). `screentime/`: the panel (`services/ScreenTime.qml` counts
  the focused app every 10 s, saved in ~/.local/state/mochi-shell/screentime.json).
  `corners/HotCorners.qml`: one small Overlay window per screen corner, running an `Actions` id.
  `welcome/`: the first-run steps (open on their own when there was no config.json).
  `media/`: the player panel with `LyricsView` under it (`services/Lyrics.qml`: lrclib.net,
  looked up only while `watchers` > 0, cached in ~/.cache/mochi-shell/lyrics).
  `services/Recognize.qml`: "what's this song?" (pw-record of the default sink's monitor or the
  mic, then songrec; the answer is a notification with actions).
  `ai/`: the AI chat sidebar (`services/Ai.qml`: the conversation as a ListModel, saved in
  ~/.local/state/mochi-shell/ai-chat.json; `helpers/ai.py` talks to the provider and streams JSON
  lines; the request goes in on stdin, keys stay in the keyring or a 0600 file). Claude requests
  use API version 2026-10-21 and `fallbacks: "default"` (beta `server-side-fallback-2026-07-01`)
  for the models that support it; a refusal's partial answer is dropped, and a declined question
  isn't sent again with the next one.
  `control/`: the control center; its tiles are `tiles.defs` in `ControlCenter.qml`, laid out
  in `controlCenter.tiles` order on a four-column grid (the pencil drags, resizes and hides them;
  a new tile needs an id in `tiles.ids`, `avail` and `defs`, and a line in the README row).
  `services/Tailscale.qml` reads `tailscale status --json` only while the control center is open
  (VPNs in `Vpn` are NetworkManager's only).
  `osk/`: the on-screen keyboard (state and key sending in `services/Osk.qml`: wtype, one run at
  a time, keys tapped meanwhile queued). Its window takes no keyboard focus; the panel overlay
  keeps its dim and clicks out of the keyboard's strip (`Osk.space`).
- `greeter.qml` is a second entry point (`mochi-greeter`): the greetd login screen
  (`modules/greeter/`, `services/Greeter.qml`), run by `nix/greeter-module.nix` in its own
  Hyprland. It sets `Colors.frozen` and shows each user's look from
  /var/lib/mochi-greeter/users/<name>, which their mochi writes (`services/GreeterSync.qml`).
- Plugin catalog: `plugins/index.json` (served raw from GitHub, `plugins.catalog`), installed by
  `helpers/catalog.py` (GitHub archive, one folder kept, `.catalog.json` notes the version).
- Compositors: `services/Wm.qml` says which one runs (Hyprland, Niri, Sway / i3) and gives the
  everyday parts one shape: workspaces, the focused screen, launching, logout, screens off.
  `Hypr.exec` / `exit` / `dpms` hand over to it off Hyprland. Workspaces and the window title read
  Wm; Hyprland-only features (blur rules, overview, keybinds, submap, monitors, taskbar, dock,
  switcher, layout pill) still read Quickshell.Hyprland. New everyday features read Wm.
- Monitor changes go live through `hyprctl eval 'hl.monitor({...})'` (Lua) or `keyword monitor`;
  Hyprland drops them on config reload. mochi never writes Hyprland config (monitors are often
  declared in Nix); "Copy for Nix" gives the settings as a Nix monitor list.
- `helpers/`: scripts mochi runs (`agenda.py`: iCal fetch + repeat expansion, CalDAV sign-in /
  discovery / calendar-query, standard library only; run it with `python3 -I`, and never name a
  helper like a stdlib module).
- Settings from Nix: the home-manager module writes `programs.mochi-shell.settings` to
  ~/.config/mochi-shell/nix.json (a store link; mochi only reads it). `Config.applyNixNow()` lays
  it over config.json on every load, on changes and every 5 s (home-manager swaps the link, which
  a watch can miss); maps merge. The keys applied last are kept in
  ~/.local/state/mochi-shell/nix-applied.json, so one removed from Nix goes back to its default.
  `Config.fromNix(keys)` locks a SettingRow and hides its reset arrow.
- Secrets (CalDAV passwords, AI keys) never go in config.json or on a command line (every user
  can read argv): the helper gets one in its environment and keeps it with `secret-tool`
  (keyring), else in a 0600 file.
- A monitor's bar settings come from `Config.barFor(name)` (bar.monitors over the shared ones):
  read position / style / height / margin / modules from it, never `Config.bar.*` directly.
- Bars can run down the left / right edge (`bar.position`): `Bar.side` / `Bar.vertical`, islands
  become columns, `Popout` opens panels beside a side bar (it reads `barSide` from the overlay's
  root item), `Tooltip.side`. A chip module lays its items out in `ChipLayout` (no anchors on
  them: it places them like a middle-anchored Row, or stacked down a side bar) and says it has
  nothing to show with `available: false` instead of setting its width to 0. Never move items
  between a Row and a Column to switch: an item hidden when it moved and shown later was never
  drawn. Sizes in a module that follow the bar use `bar.chipHeight`, not the module's own height
  (that follows its content down a side bar, and loops).
- A changing number on the bar (CPU %, memory, volume, temperature...) is a `BarNumber`: tabular
  digits, and only as wide as the number, so the pill grows a digit at 10% (as Noctalia's does).
  Keeping room for the widest value ("88%") held the island still but left an uneven gap beside
  the pill whenever the number was shorter, which looked worse.
- The bar's sections share its length in `Bar.qml`'s lane: the first and last get their room
  first, the middle one stays centered unless a neighbour would touch it, and an island given
  less than its modules need (`Island.maxLength`) clips them and scrolls, with arrows at its ends.
- Separate pills (`bar.pills`): `Island.groups` gives each module, or each run of neighbours with
  the same `bar.widgets.<id>.group`, a pill of its own (the layout editor's links set the names).
  A group shows while its modules have a size: never read their `visible`, which is false while
  the group itself is hidden, so it would never show again.
- Bar widgets can be on the bar more than once (`clock#2`): the bar loads the module before the
  `#` and sets `widgetId` to the whole id. `Chip` runs the widget's configured actions
  (`bar.widgets.<id>.actions`, see `services/Actions.qml`) before its own click/scroll handling.
- Automation: `services/Rules.qml` turns `automation.rules` into effects that its consumers OR
  in (`Notifs.dnd`, the idle inhibitor, night light, the bar, `Config.modeOverride` for the theme,
  which isn't saved) and undoes stateful ones (power profile, game mode); `services/Hooks.qml`
  runs `automation.hooks` (startup waits for Hyprland's IPC). A rule's theme must never reach
  `Config.theme.mode`: the theme-mode file only echoes it while an override applies.
- Plugins (`services/Plugins.qml`): folders in ~/.config/mochi-shell/plugins, loaded by
  `components/PluginLoader.qml` (only `initial` properties are passed at creation: undeclared
  ones warn; the rest are set if the plugin declares them). Bar: `PluginWidget` (`plugin:<folder>`);
  desktop: `modules/desktop/WPlugin.qml`. `Plugins.revision` busts the component cache when a
  watched file changes; files that aren't watched need `Plugins.reload()` (a full reload).
- Settings (`modules/settings/Settings.qml`): `pages` lists every page in sidebar order (a
  `parent` makes it a sub-page, `advanced` hides it behind the Advanced switch); each page is a
  `<id>Page` Component of `Section`s. A Section with `advanced: true` only shows with the switch
  on. Sizes in px use `Stepper` rows, not sliders. The search reads Settings.qml's own text, so
  keep a row's `label:` / `description:` string literals within 3 lines of `SettingRow {` and a
  section's `title:` right under `Section {` (indent 16); in the results, `Section` keeps only
  its matching rows (it finds the query on an ancestor's `searchQuery`).
- Every row gets a plain-words label and a one-line `description:` on the line right after
  `label:` (the search only reads it there). Up front: choices and named presets (Motion's Bounce /
  Speed, the bar's size); exact px / ms values and jargon go in an `advanced: true` section.
  A page's advanced sections also show from its own "Advanced options" button (`pageAdvanced`,
  read through `showAdvanced` on the page Loader). `note:` on a row says when something else
  decides it right now (`barOwn()` / `widgetOwn()` / `Rules`). The search also matches the words
  people use (`SearchWords.js`: groups of stand-ins, matched at word starts so "space" isn't
  found in "monospace"); test it with node against the index before adding broad words.
- Every size that can be a setting is one, in its own section (`bar.iconGap`, `dock.padding`,
  `appearance.gaps.md`...); `Style` / `Motion` read them. Bar modules get padding and gaps
  through `bar.padFor` / `bar.gapFor` / `bar.iconFor` / `bar.textFor` (a widget's own value in
  `bar.widgets.<id>` wins).
- New option: add it to `Config.qml` (and an alias if it's a new top-level section), a control in
  `modules/settings/Settings.qml`, and a row in the README table. New bar module: register it in
  `Bar.component()` and the catalog in `modules/settings/LayoutEditor.qml`.

## Gotchas learned the hard way
- QML treats properties named `onXxx` as signal handlers: M3 "on" roles are named
  `primaryContent`, `surfaceVariantContent`, etc. (`Colors.apply` maps matugen keys).
- `Item` has FINAL `top`, `left`, `right`... properties in Qt 6.11 (don't declare your own with those names); Behaviors can't target `readonly` properties.
- Text 40px and up uses `Text.CurveRendering` plus a same-color `Text.Outline` (set in `MText`):
  the default renderer smears thin glyph details into gray lines and leaves ragged edges at clock
  sizes, and without the outline SF Pro Rounded's needle-thin 6/9 apertures leave a stray dot.
- QML can't give a font a fallback (Qt 6.11's QML has no `font.families`, and a comma-separated
  family is read as one unknown name): a character Google Sans Flex lacks came from the system's
  first sans-serif (DejaVu Sans drew a title's ◑ 2 px low). `assets/fonts/fonts.conf` (the
  system's fontconfig plus a rule putting FreeSans right after it) is read only at
  startup, so the package's wrappers and `scripts/dev/run` set `FONTCONFIG_FILE` to it; a dev
  instance started with a bare `qs -p shell` goes without.
- Icons must use `Text.NativeRendering`; the default distance-field renderer breaks the
  Material Symbols FILL axis (hollow / half-filled glyphs).
- Quickshell's `PowerProfiles` calls its daemon the first time anything reads it, and the whole shell
  waits for the answer (~4 s without a bar when logging in before the boot had finished): read
  `PowerMode` instead, which starts the daemon in the background first.
- Every window holds the whole shell for ~40 ms as it opens (its OpenGL context, all of it in NVIDIA's
  driver, which stops the other windows' drawing too, so an Animator stutters beside it as well):
  never open one while something animates, and share windows where it's cheap. At startup the bars'
  and the shared widget windows open empty, then the islands and widgets grow in together
  (`Ui.grow`), then the rest opens (`Ui.started`).
- At startup the bar goes first: whatever can come after it waits for `Ui.started` (the lively
  widgets' windows, the monitors' brightness), and the panels made ahead for `Ui.panelsAhead`,
  a second later. Together they held the bar back for over two seconds. The widgets also wait for
  Hyprland's reserved area to be read again: placed before that, they moved when it came.
- On NVIDIA no window opens while `ddcutil` runs, or while a monitor's EDID is read over I2C (a panel
  opened then froze for 1.3 s); plain DDC requests don't do that. `helpers/brightness.py` sends
  those itself and keeps which bus is which monitor in ~/.cache/mochi-shell/ddc.json.
- Quickshell never sends `Hyprland.usingLuaChanged`: bind to `Hypr.lua` instead of listening for it.
- `Hyprland.usingLua` is false until the Hyprland IPC initializes; only dispatch on user action.
- `onXChanged` runs for a binding's first value too, when that isn't the type's default (a panel made
  already open): counting there and again in `Component.onCompleted` counted twice.
- When mochi quits, only the root's `Component.onDestruction` runs, not the singletons': a service with
  a delayed save gets a `flush()`, called from `shell.qml`.
- `Config` reads its file a moment after the services start: something that must not run when a setting
  is off (the polkit agent registered anyway) waits for `Config.ready` too.
- A `Process` stopped to start again with new settings still ends with a failure code, and setting
  `running` back to true while it stops is easy to get wrong: mark it and start it from `onExited`
  (`Replay.restart`).
- Never give a component an id that matches a property it uses (`id: text` shadowed `text`).
- `Column`/`Row` hide children that are 0 px wide or tall: a holder for floating things (menus) needs a size of at least 1x1.
- A `Grid` with more `columns` than items it shows adds one more gap after the last (`columns:
  1000` made every bar island a gap longer at its end): give a row exactly as many columns as it
  shows (`Island.qml`).
- Launch apps through `Hypr.exec` (Hyprland's env), not from the shell process.
- Look up a window's desktop entry with `Apps.entryFor(appId)`, not
  `DesktopEntries.heuristicLookup`: Steam games run as `steam_app_<id>`, which only the shortcut
  whose Exec has `rungameid/<id>` matches (its icon is `steam_icon_<id>`).
- `Repeater` can't create windows (PanelWindow isn't an Item); use `Variants`.
- Never reparent items that can be hovered just to change how they're drawn (e.g. into a
  ClippingRectangle while animating): reparenting resets hover, so the hovered thing flickers.
- Hover-to-select lists must change selection only via `Ui.pointerMoved(...)` in
  `onPositionChanged`, never `onEntered`: rows moving under a resting cursor fire `entered`.
- `WheelHandler` needs `acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad`, or some
  mice's wheel events are ignored.
- Qt's own wheel scrolling glides a list after each notch and counts that as moving, and a press on
  a moving list only stops it: the first click after scrolling did nothing. Every Flickable /
  ListView gets a `WheelScroll` (a notch moves it with mochi's spring; a touchpad's swipe still
  glides as Qt's fling). Every wheel says it's a touchpad here: a touchpad's events are in pixels.
  Flickable's movement signals don't fire for it: something that follows a list's end (the AI chat)
  listens to `WheelScroll.scrolled` too.
  Something in a list that takes the wheel itself (a slider, a `Stepper`) stands aside while
  `Ui.scrolling`: one that landed under the pointer stopped the list and changed its setting. And a
  row picked by the pointer isn't scrolled into view: that pulled the launcher's list back.
- QML's JavaScript has no `Array.prototype.flatMap`: use `[].concat(...a.map(f))`.
- kitty runs as `.kitty-wrapped` on NixOS: signal it with `pkill -x "kitty|\.kitty-wrapped"`.
- Hyprland 0.56 reads only Lua configs (`hl.config`, `hl.on("hyprland.start", fn)`); a config
  for another Hyprland (the greeter's) is Lua too. Check one with `Hyprland --verify-config`.
- `IconButton`: override `contentColor` for the resting icon color; hover uses `drawColor`
  (hoverContent) so the icon stays readable on the solid hover fill.
- Quickshell leaves child processes running when it is killed: start long-running helpers
  (monitors, wlsunset, recorders, cava) through `Session.tied([...])` so they die with mochi.
- Singletons are created on first use; a service that loads data (e.g. `Emoji`) gets touched
  early (`Emoji.load()` on launcher open) so the first query isn't empty.
- Run anything that should happen after a panel is gone (screenshots, locking, suspend) through
  `Ui.afterClose(fn)`: a locked or captured screen otherwise shows the half-closed panel.
- A `Process` hands its child an open stdin pipe. Tools that read stdin when it isn't a terminal
  (slurp waits for boxes there) hang forever: start them with `< /dev/null`.
- Pipewire: a node's `properties` and a link group's `state` stay empty until a `PwObjectTracker`
  binds them, so never filter unbound nodes by `media.class`. Playback streams (apps playing
  sound) have `isSink: true`; recording streams don't.
- A handler like `onSourcesChanged` can run before other bindings on the same change: a
  `Process.command` bound to that value may still hold the old one. Set the command right where
  the process is started.
- Game controllers (DualSense, DS4, Switch) and some HID mice tell their battery to the kernel, not
  BlueZ (`batteryAvailable` stays false): `Bt.level()` falls back to the power supply named after
  the device's address in /sys/class/power_supply, which appears about a second after BlueZ says
  connected.
- `NotificationAction.invoke()` already dismisses a non-resident notification; dismissing it again
  logs "Cannot close destroyed notification".
- `qs ipc call <target> show` lists the target's functions instead of calling `show()`: name
  an IPC function `open`, never `show`.
- A `LazyLoader` holds one component: put Timers / Connections beside it (in a `Scope`), not in it.
- Things on screen read once a minute (`Time.now` follows the bar clock's precision): anything
  counting seconds (recording timer) needs its own one-second Timer.
- Panels take the keyboard `OnDemand`, never `Exclusive`: when an exclusive layer lets go, Hyprland
  refocuses the window you had before and pulls you back to its workspace (switch workspace with a
  panel open, close it, and you're back). The overview also closes before it switches/focuses.
- Hyprland Lua `hl.monitor` rules applied live keep any field they leave out: always spell out
  `transform`, `vrr` and `disabled = false` (else reverting a rotation or re-enabling a monitor does
  nothing). Per-monitor `vrr` only takes effect at a later mode change, one rule behind.
- `IdleMonitor`s switched on or retimed after creation never fire: rebuild them (a `Variants`
  keyed by the timeout).
- Tray menus send icons as `image://icon/name`; Quickshell draws a magenta checkerboard for one
  the theme lacks, so `AppIcon` looks them up itself (`fallback: ""` leaves an empty slot).
- mochi's own notifications use `symbol:<material name>` icons (`Notifs.notify(app, "symbol:alarm", ...)`).
- `Popout` draws a panel's content through one layer for as long as it's shown (switching to direct
  drawing at the end moved icons a pixel) and moves it with the frame at sub-pixel positions;
  the frame rounds each edge on its own (rounding position and size separately jumped the panel
  a pixel). A panel's own motions wait for `ready` (open and done growing); resets of what it
  shows (a page, an editor) go in `onHidden`, not `onClosed`, or they show while it shrinks.
- `Motion` springs overshoot once and glide back; never let a curve dip short of its target
  after the overshoot (on small things that second swing reads as a wiggle). The workspace pill
  drives both its ends from one spring (`Workspaces.qml`) so it lands as a whole.
- A spring's overshoot grows with the distance: in the same few hundred ms a long move flew far
  past its target and snapped back fast. Anything whose moves vary in length (positions, sizes,
  scrolling, a slider's fill, a panel growing) uses `Spring on x { kind: "fast" }` instead of
  `Behavior on x { Anim {} }`, or gives a standalone `Anim` its `distance` before it starts: the
  bounce then stays within `animation.overshoot` px. Turns use `Spring` too (a degree counts as a
  px). Fixed small changes (scale, radius) keep `Anim`.
  A panel scales its bounce from its size while it grows (`Popout.shaped`): its content can still
  be sizing itself then (the control center's first opening started out 44 px tall).
- A window that draws a shadow needs room for all of it (blur + offset) around the shape, or the
  window's edge cuts the shadow off in a hard band. Panels are clipped at the bar's edge (they come
  out from under it), so `Popout` fades its shadow out before that edge (`Shadow.fadeSide`).
- Hyprland gives an opening panel the keyboard only on the monitor the pointer is on, and an
  overlay that unmaps under the pointer hands the keyboard back to that monitor's last window.
- Niri reports no focused window while a layer surface (a mochi panel) has the keyboard: the bar's
  window title keeps the last one meanwhile.
- The login screen sees only system-wide fonts and cursor themes; with no cursor theme, Hyprland
  draws its logo as the pointer (the greeter module gives its Hyprland Adwaita's).
- A polkit request can end with neither a cancel nor a success signal (the app that asked gives
  up after ~25 s): its flow just completes and goes null, so `Polkit` closes the dialog then too.
- A scroll area inside a panel runs to the panel's bottom edge, with the margin inside its
  content; stopping short cuts the content off in a hard line that looks like an overflow.
- `Config` puts a key that's missing from config.json back to its default on every load
  (`fillMissing`): JsonAdapter alone only sets what the file has, so a deleted key kept its old
  value and the next save wrote it back.
- A window that maps only when something arrives (the notification popups) draws its first frame
  a moment later: an `add` transition started in the same change played unseen and the card just
  appeared. Hold the model back until the window's `frameSwapped`.
- A `ListView` item pushed by `displaced` while its `add` transition runs loses that transition
  midway: the `displaced` transition must also finish x / opacity / scale (notification popups
  got stuck half-entered when two arrived together).
- Auto-paste (clipboard) sends `hl.dsp.send_shortcut({ mods = "CTRL", key = "V" })` (Ctrl+Shift+V
  for `clipboard.terminals`) after the launcher is gone (`Ui.afterClose` + `clipboard.pasteDelay`):
  sooner, the keys land in the closing launcher.
- urllib follows redirects only for GET: WebDAV's PROPFIND / REPORT follow them by hand
  (`agenda.py` `dav()`), keeping the method and refusing an https → http hop.
- gpu-screen-recorder saves the replay on SIGUSR1 and prints the file's path; `-w portal` asks for
  a screen once (the token file remembers it). A monitor name needs NixOS's
  `programs.gpu-screen-recorder.enable` (cap_sys_admin). It isn't on the dev instance's PATH:
  test with `replay.command` set to its store path, or a stub script.
- A save that waits for a quiet moment must not restart its timer on every change: screen time
  restarted it every 10 s tick, so it never saved. Save on a repeating timer while dirty.
- A `FileView`'s `reload()` reads in the background, and back-to-back reloads can land out of
  order (an older value after a newer one). Small files read often (/sys LEDs) use
  `blockAllReads: true` and are read on the spot.
- Hyprland announces nothing when Caps / Num Lock change. `LockKeys` adds two runtime binds that
  let the keys through (`non_consuming`) and send `hl.dsp.event("mochi-lockkeys")`, which arrives
  as `custom>>mochi-lockkeys`; the LED goes dark up to ~20 ms after the key, so it reads a few
  more times just after. Lua binds made through `hyprctl eval` are kept in a Lua global (globals
  persist between evals) so they can be unbound before binding again.
- Every `wtype` run (the on-screen keyboard's keys) makes a Wayland virtual keyboard that Hyprland
  announces as `activelayout>>hl-virtual-keyboard-wtype,<none|error>`: `Kb` ignores
  `hl-virtual-keyboard-*`, or the layout OSD popped on every key.
- `MText { optical: true }` centers a short label by its ink: across by its own glyphs, up and down
  by all ten digits' ink for numbers (each digit's own ink put the workspace 2 a pixel low).
- A list that fades out toward its edges fades each row by its own opacity (`LyricsView`): a
  MultiEffect mask as the ListView's `layer.effect` drew no soft edge and froze the list.
- A Markdown `TextEdit` indents lists by Qt's fixed 40 px a level and puts no space between
  paragraphs, and QML can't reach either setting. Switching a TextEdit from `MarkdownText` to
  `RichText` turns its document into HTML (read back through `text`), where margins can be set:
  the AI chat draws answers that way (`AiPanel.answerHtml`). Set its text in a change handler,
  not a binding: the binding also follows the converter's text and loops.
- Quickshell's `ColorQuantizer` reads only local files, and players hand over web addresses. A
  `Canvas` reads them, but draws a picture from its own copy: `drawImage` of one it hasn't
  `loadImage`d draws nothing (a new song's cover read as no cover). Load it, paint on
  `imageLoaded`, and `unloadImage` after. A closed panel's window draws no frames, so a paint asked
  for then waits until it opens.
- Put a Material Symbols icon next to its label with `IconLabel` (buttons, section titles, menu
  rows): it measures the gap from the glyph's ink (glyphs carry different side padding, so one
  spacing gave each button a different gap) and centers the icon on the label's capitals (by
  their boxes, icons sat ~1 px low). `slot:` keeps labels in a column in lists. Rows mixing app
  icons use `Style.iconGap`.

## Testing
- Helpers in `scripts/dev/` (run from the repo, inside `nix develop` or with `QS=` set to a
  Quickshell binary): `run` restarts the dev instance and prints new warnings, `ipc ...` calls its
  IPC, `log` shows what it logged since the last call, `cfgset key value ...` edits config.json,
  `click X Y` clicks and puts the pointer back, `shot NAME "x,y wxh"` takes a screenshot.
- Dev instance: `qs -p shell` (hot reload). Open panels with `qs -p shell ipc call panel toggle <name>`,
  screenshot with `grim -g "x,y wxh"`, close with `... panel close`. Fake notifications:
  `ipc call notifs test "title" "body"`.
- A brand-new module directory isn't picked up by hot reload; restart the dev instance.
- Hot reload can keep stale state (e.g. a property stuck undefined after edits). If something
  looks impossible, restart the dev instance before debugging further.
- Hot reload can also miss edits entirely (`sed -i`, which swaps in a new file, is a sure way):
  check the log for a fresh "Reloading configuration..." after each edit, `touch` the file if
  there's none.
- Hot reload drops the tray's items while another shell owns the StatusNotifierWatcher; restart
  the dev instance before calling the tray broken.
- Testing beside another shell: while it runs, it owns the notification D-Bus name, so mochi's
  notification server can't register.
- Polkit prompt: only one agent can register: stop any other (polkit-gnome...), restart mochi,
  trigger a prompt (`pkexec true`, or `timedatectl set-ntp true` where pkexec isn't setuid), then
  stop mochi, start the other agent again and restart mochi.
- Clicking things: `hyprctl dispatch 'hl.dsp.cursor.move({ x = X, y = Y })'` (logical px) then
  `ydotool click 0xC0`; put the cursor back afterwards. A warp alone may not hover a panel's
  item: nudge it with `ydotool mousemove -x 2 -y 2`.
- Screenshots of panels catch the windows around them: crop to the panel, and delete a shot
  that caught something private.
- The login screen: greetd's `fakegreet` (run it from a temporary folder: it leaves
  `greetd.sock` in the cwd, which breaks the flake eval in the repo) only lets in "user" with
  "password", then asks "7 + 2:" (9). `MOCHI_GREETER_PASSWD` points the user list at a stand-in
  passwd file, `MOCHI_GREETER_DIR` at a stand-in for /var/lib/mochi-greeter.
  The real greeter: a NixOS VM (`config.system.build.vm` of a small flake in a temporary folder
  that imports `nixosModules.greeter` from `git+file://<repo>` and adds a user with a password),
  started with `QEMU_OPTS="-display none -monitor unix:<sock>,server,nowait"`: the QEMU monitor's
  `screendump` takes shots and `sendkey` types. Delete the VM's disk image afterwards.
- Media without sound: `mpv --no-config --ao=null --no-video --loop-file=inf --script=<mpv-mpris>/share/mpv/scripts/mpris.so
  song.mp3` is an MPRIS player that plays nothing aloud (give a test file real tags for lyrics).
  Song recognition: songrec isn't on the dev instance's PATH (restart it with songrec's store
  path in PATH); a silent recording gives the "couldn't tell" path, a stand-in `songrec` script
  that prints a canned Shazam JSON gives the match path. Never play music aloud to test it.
- Sway: run it headless from a temporary folder (`WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1
  sway -c <config>`, Hyprland's variables unset): nothing shows on screen, and mochi runs in it
  with `WAYLAND_DISPLAY` / `SWAYSOCK` set and `HYPRLAND_INSTANCE_SIGNATURE` unset; `grim` with its
  `WAYLAND_DISPLAY` takes shots. Stop the dev instance meanwhile (one `qs -p shell` at a time);
  `scripts/dev/ipc` may not find that instance by its path: call it with `qs ipc --pid <pid> call ...`.
  Niri has no headless mode: nested it's a window, and on a hidden special workspace it stops
  answering, so Hyprland pops an "Application Not Responding" dialog on the screen. Ask before
  running it nested on someone's desktop. Nested, it shows nothing when it turns the screens off:
  put a `niri` on PATH that logs its arguments and runs the real one, to see what mochi sent.
- The AI chat: a stand-in server on 127.0.0.1 that speaks each provider's stream format, with
  `ai.provider` / `ai.baseUrl` pointed at it and a stand-in key in the dev instance's environment
  (`ANTHROPIC_API_KEY=...`); `mochi ipc call ai ask "..."` and ai-chat.json show the result.
  Never save a test key in the keyring without removing it (`ai.py --forget-key <provider>`).
- The plugin catalog: serve a test index.json on 127.0.0.1 (any free port) and set
  `plugins.catalog` to it; installs go to ~/.config/mochi-shell/plugins (remove it afterwards).
- Without a battery (or UPower), test the battery chip with stand-in values in a copy, then put
  the real file back. Submaps: `hyprctl eval 'hl.define_submap("resize", function() hl.bind("escape",
  hl.dsp.submap("reset")) end)'`, then `hyprctl dispatch 'hl.dsp.submap("resize")'` (and
  `"reset"`).
- Put the wallpaper back after testing the picker through `mochi ipc call wallpaper set <path>`
  (it runs your `wallpaper.command`), and remove ~/.local/state/mochi-shell/wallpapers.json after
  testing per-screen pictures.
- Package check: `nix build` (nixpkgs / quickshell pinned in flake.lock).
  Flakes skip untracked files: `git add` new files first, or the package ships without them.
- `session.lock` can be an external command (such as `hyprlock`): an idle or
  session lock then doesn't show in `ipc call lock isLocked`; check for the locker process.
- Timing what's on screen: `wf-recorder -D` at 60 fps doesn't keep real time (a run showed the OSD
  missing changes it had made). Take `grim` shots of a small area in a loop, named by
  `date +%s%3N`, and line them up with logged key presses.
- Motion: record it (`wf-recorder -r 60`), find the moment on a coarse sheet (`fps=6`), then lay
  every frame of it side by side (`ffmpeg -ss <start> -t 0.4 -i rec.mp4 -vf
  "crop=W:H:X:Y,scale=480:-1,tile=4x6" -frames:v 1 frames.png`) and read each one: where it starts,
  whether anything doubles up, blanks or wiggles, and where it lands.
- IPC functions with parameters need every argument: `ipc call record toggle ""` (not `toggle`).
- `grim` hangs while the monitors are DPMS-off. When an idle daemon locks and turns the screens
  off, check the locker (`pgrep -a hyprlock`) and `dpmsStatus` before screenshots or clicks; while
  locked, test through IPC only. Never kill a PID without checking its name (`ps -p PID -o comm=`):
  an unlabeled pgrep line once killed a running hyprlock, leaving Hyprland's "lockscreen app died"
  screen (with `allow_session_lock_restore` on, starting `hyprlock` again through
  `hl.dsp.exec_cmd` restores the lock).
- Test CalDAV against a throwaway Radicale (`nix build nixpkgs#radicale`, htpasswd plain auth on
  127.0.0.1); `agenda.py --forget <account>` deletes a test account's saved password.
- `pgrep -f`/`pkill -f` patterns also match the shell running them (its command line contains
  the pattern): kill by exact name (`pkill -x`) or an anchored full path.

## Testing on someone's desktop
- Tests change real state: back up `~/.config/mochi-shell/config.json` first and put back
  everything a test touched (config, clipboard and cliphist history, notes, clock state,
  notifications, wallpaper, volume and mic, power profile, monitors, workspaces, the pointer's
  position, any service stopped for the test, and their own shell, running once).
- Never test alarms or timers at full volume: the ring is loud through the speakers.
- Type with ydotool only when a mochi panel surely has the keyboard (type one character and check
  it arrived first); never send Escape or Ctrl+Z otherwise, and don't open keyboard-grabbing panels
  while someone may be typing.
- Before screenshots or clicks, check the session isn't locked (`pgrep -a hyprlock`) and the
  screens are on (`hyprctl -j monitors`, `dpmsStatus`). Never unlock it unless asked.
- Anything published (README, website, GIFs) shows nothing personal: no home city in the weather
  (set a stand-in like Kyoto for the shot, then put it back), no notifications, no private window
  titles.

## Publishing
- Public repo: github.com/shalevc1098/mochi-shell (MIT). The website is `docs/index.html`, served by
  GitHub Pages from `main` /docs at shalevc1098.github.io/mochi-shell; README and site share the
  media in `docs/assets/`.
- `.github/workflows/claude-review.yml` reviews pull requests with Claude
  (the owner's and collaborators' PRs on open and every push, others on a `/claude review` comment).
  It skips itself until the `CLAUDE_CODE_OAUTH_TOKEN` secret exists.
- Re-recording the media: on an empty workspace of a 2560x1440 screen with no popups, set
  `weather.location` to a stand-in ("Kyoto") so the calendar shows no home city, focus that screen
  with the pointer on it, then record it below any other bar with
  `wf-recorder -g "<x>,<y> <w>x<h>" -r 60 -c libx264` while opening the control center, calendar
  and launcher (1.4 s open, 0.9 s apart) and switching to workspace 4 and back. Restart mochi
  first if the workspace strip doesn't start at 1. Then:
  - `demo.mp4`: `scale=1280:-2`, libx264 crf 27, `+faststart`, no audio.
  - `panel.gif`: the control center opening, cropped to it (1500x900), 600 px wide, 128 colors.
  - `pill.gif`: `crop=480:105:0:0`, 720 px wide, cut from shortly before the pill leaves 2 to as long
    after it lands back as it rested on 4, so the loop rests evenly; check the moves frame by frame.
  Put the weather, workspaces and pointer back afterwards.

## Open items (2026-12-06)
- The login screen ran under real greetd in a NixOS VM (logging in started the session), not yet
  on real hardware.
- Niri was tested nested in Hyprland, not as someone's session; Sway was tested headless. The AI
  chat was tested against a stand-in server, not the real providers.
- Untested on real hardware or services: Bluetooth device battery, the battery
  tooltip's time left / power draw / health, the
  gpu-screen-recorder portal flow (the replay buffer was tested with a stub recorder), CalDAV against
  real providers (tested against Radicale).
