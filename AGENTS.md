# mochi-shell: notes for AI assistants and contributors

A custom desktop shell built with Quickshell (QtQuick/QML) for Hyprland on NixOS.
Command name: `mochi`. This file is the one source of the project's working knowledge: Claude
(`CLAUDE.md`), Gemini (`GEMINI.md`), Codex, Cursor, Copilot and others all read it. Keep it current
when you learn something the hard way, and keep it tool-neutral.

## Rules
- Keep it simple. No library or framework for a small problem.
- A question gets an answer, not an edit: change code only when asked to.
- Never commit, push or open a PR unless asked. Point out glaring problems you notice on the way.
- The shell runs all day: check every change for idle CPU, timers, extra processes and memory that
  stays. Long-running helpers go through `Session.tied([...])` so they die with mochi.
- No hardcoded colors, sizes or timings: use `Colors`, `Style` and `Motion`, and make any size that
  could be a setting a real setting (see "New option" below). Animate with `Anim` / `CAnim`.
- Every Settings row has a plain-words label and a one-line description; presets up front, exact
  values behind Advanced.
- Comments say why (a trap, a workaround, what went wrong before) in plain words, not what the next
  line does.
- Don't edit generated files by hand: `shell/assets/emoji.tsv` (scripts/gen-emoji.py) and
  `shell/assets/beep.wav` (scripts/gen-beep.py).
- Prove a change in the running shell (screenshot, recording, log, a measured pixel) before calling
  it done, and put back whatever the test changed.
- Commit messages: a short imperative summary in sentence case ("Keep the workspace numbers on one
  baseline"), then a few plain sentences on why, if needed.

## Goals
- First priority: a working shell that is fully usable as a daily driver. Unique "signature"
  features come later, only after the basics are solid.
- Very customizable: a user settings file controls layout, modules, colors and how animations feel.
- Material 3 / Material You look; colors generated from the wallpaper via matugen.
- Bouncy, spring-based animations everywhere (Material 3 Expressive motion feel).

## Environment
- NixOS + Hyprland (Lua config, managed by home-manager in `~/dotfiles`). Package everything as a
  Nix flake that the system config can import. Don't edit `~/dotfiles` without asking.
- Quickshell 0.3.x. Lua Hyprland changes dispatcher syntax (`hl.dsp.focus({ workspace = "3" })`);
  use the helpers in `services/Hypr.qml`, which handle both syntaxes.
- The user currently runs another shell. While it runs, it owns the notification D-Bus name, so
  mochi's notification server can't register during side-by-side testing.

## Layout (`shell/` is the Quickshell config root; modules import as `qs.<dir>`)
- `config/Config.qml`: JSON settings (FileView + JsonAdapter), hot-reloads, debounced writes.
- `theme/`: `Colors` (M3 roles from matugen, cached in ~/.cache/mochi-shell), `Style` (fonts,
  radii, spacing), `Motion` (durations + bezier springs scaled by `animation.bounce/speed`).
- `services/`: singletons wrapping system state (Ui panel state, Hypr, Audio, Players, Net, Bt,
  Notifs, Apps, Time, Session, SysStats, Kb, Clip, Wall, Weather, Binds, Tools, Brightness,
  Privacy, Lock, Procs, LockKeys, Visualizer, Idle, Polkit, Desktop, Timers, Agenda, Notes, Displays, Snip,
  Actions, Rules, Hooks, Plugins, Profiles, Switcher, ScreenTime, Replay).
- `components/`: shared widgets. `Popout` is the base of every panel (grows out of the chip
  that opened it). Use `Anim`/`CAnim` for all animations so the motion settings apply. Bar chips
  get a hover `Tooltip` by setting `tip` (a PopupWindow, since the bar window is only bar-tall).
- `modules/`: `Shell.qml` creates per monitor a bar window + an overlay window (only visible
  while a panel is open; full screen so a dimming panel's scrim covers the bars too, with the panels
  kept out of Hyprland's reserved space). Popups (`notifications/`, `osd/`) are
  their own Overlay-layer windows. `lock/` (session lock + preview), `corners/`, `dock/` too.
  `desktop/`: desktop widgets (`DesktopWidgets` window per monitor, `Frame` = placement/drag,
  `W*.qml` = the widgets; catalog + edit state in `services/Desktop.qml`). `clock/`: the alarms /
  timers / stopwatch panel and the ringing popup (state in `services/Timers.qml`, saved in
  ~/.local/state/mochi-shell/clock.json). `notes/`: the to-do / notes panel (state in
  `services/Notes.qml`, saved in ~/.local/state/mochi-shell/notes.json). `displays/`: the
  Identify overlay (monitor settings: `services/Displays.qml` + `settings/DisplaysPage.qml`).
  `snip/`: the screen tools (area picker = per-monitor still frame, result panel; logic in
  `services/Snip.qml`: tesseract OCR via `helpers/ocr.py`, Google Translate over XHR, Lens via a
  self-posting page). `switcher/`: Alt + Tab (MRU list in `services/Switcher.qml`; the panel
  commits on the Alt key's release). `screentime/`: the panel (`services/ScreenTime.qml` counts
  the focused app every 10 s, saved in ~/.local/state/mochi-shell/screentime.json).
  `corners/HotCorners.qml`: one small Overlay window per screen corner, running an `Actions` id.
- Monitor changes go live through `hyprctl eval 'hl.monitor({...})'` (Lua) or `keyword monitor`;
  Hyprland drops them on config reload. The user's monitors are declared in Nix (`hostMonitors`),
  so mochi never writes Hyprland config; "Copy for Nix" mirrors that format.
- `helpers/`: scripts mochi runs (`agenda.py`: iCal fetch + repeat expansion, CalDAV sign-in /
  discovery / calendar-query, standard library only; run it with `python3 -I`, and never name a
  helper like a stdlib module).
- Settings from Nix: the home-manager module writes `programs.mochi-shell.settings` to
  ~/.config/mochi-shell/nix.json (a store link; mochi only reads it). `Config.applyNixNow()` lays
  it over config.json on every load, on changes and every 5 s (home-manager swaps the link, which
  a watch can miss); maps merge. The keys applied last are kept in
  ~/.local/state/mochi-shell/nix-applied.json, so one removed from Nix goes back to its default.
  `Config.fromNix(keys)` locks a SettingRow and hides its reset arrow.
- Secrets (CalDAV passwords) never go in config.json or on a command line (every user can read
  argv): the helper gets one in its environment and keeps it with `secret-tool` (keyring), else in
  a 0600 file. Here gnome-keyring runs without `org.freedesktop.secrets`, so it's the file.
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
- A changing number on the bar (CPU %, memory, volume, temperature...) is a `BarNumber` with a
  `room` like "88%" or "88.8 GiB": it starts that wide, so the first two-digit value doesn't widen
  the pill and shove its whole island over (it did, once per session, in the README's GIF).
- The bar's sections share its length in `Bar.qml`'s lane: the first and last get their room
  first, the middle one stays centered unless a neighbour would touch it, and an island given
  less than its modules need (`Island.maxLength`) clips them and scrolls, with arrows at its ends.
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
  Speed, the bar's Density); exact px / ms values and jargon go in an `advanced: true` section.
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
- Icons must use `Text.NativeRendering`; the default distance-field renderer breaks the
  Material Symbols FILL axis (hollow / half-filled glyphs).
- `Hyprland.usingLua` is false until the Hyprland IPC initializes; only dispatch on user action.
- Never give a component an id that matches a property it uses (`id: text` shadowed `text`).
- `Column`/`Row` hide children that are 0 px wide or tall: a holder for floating things (menus) needs a size of at least 1x1.
- Launch apps through `Hypr.exec` (Hyprland's env), not from the shell process.
- `Repeater` can't create windows (PanelWindow isn't an Item); use `Variants`.
- A brand-new module directory isn't picked up by hot reload; restart the dev instance.
- Hot reload can keep stale state (e.g. a property stuck undefined after edits). If something
  looks impossible, restart the dev instance before debugging further.
- Hot reload can also miss edits entirely (`sed -i`, which swaps in a new file, is a sure way):
  check the log for a fresh "Reloading configuration..." after each edit, `touch` the file if
  there's none.
- Never reparent items that can be hovered just to change how they're drawn (e.g. into a
  ClippingRectangle while animating): reparenting resets hover, so the hovered thing flickers.
- Hover-to-select lists must change selection only via `Ui.pointerMoved(...)` in
  `onPositionChanged`, never `onEntered`: rows moving under a resting cursor fire `entered`.
- `WheelHandler` needs `acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad`, or some
  mice's wheel events are ignored.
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
- `NotificationAction.invoke()` already dismisses a non-resident notification; dismissing it again
  logs "Cannot close destroyed notification".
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
- Hot reload drops the tray's items while another shell owns the
  StatusNotifierWatcher; restart the dev instance before calling the tray broken.
- mochi's own notifications use `symbol:<material name>` icons (`Notifs.notify(app, "symbol:alarm", ...)`).
- The alarm / timer sound (`shell/assets/beep.wav`) is generated by `scripts/gen-beep.py`.
- Never test alarms or timers at full volume: the ring is loud through the user's speakers.
- Emoji data (`shell/assets/emoji.tsv`) is generated by `scripts/gen-emoji.py` from
  nixpkgs#unicode-emoji and nixpkgs#cldr-annotations.
- `Popout` draws a panel's content through one layer for as long as it's shown (switching to direct
  drawing at the end moved icons a pixel) and moves it with the frame at sub-pixel positions;
  the frame rounds each edge on its own (rounding position and size separately jumped the panel
  a pixel). A panel's own motions wait for `ready` (open and done growing); resets of what it
  shows (a page, an editor) go in `onHidden`, not `onClosed`, or they show while it shrinks.
- `Motion` springs overshoot once and glide back; never let a curve dip short of its target
  after the overshoot (on small things that second swing reads as a wiggle). The workspace pill
  drives both its ends from one spring (`Workspaces.qml`) so it lands as a whole.
- A window that draws a shadow needs room for all of it (blur + offset) around the shape, or the
  window's edge cuts the shadow off in a hard band.
- Hyprland gives an opening panel the keyboard only on the monitor the pointer is on, and an
  overlay that unmaps under the pointer hands the keyboard back to that monitor's last window.
- A polkit request can end with neither a cancel nor a success signal (the app that asked gives
  up after ~25 s): its flow just completes and goes null, so `Polkit` closes the dialog then too.
- A scroll area inside a panel runs to the panel's bottom edge, with the margin inside its
  content; stopping short cuts the content off in a hard line that looks like an overflow.
- `Config` puts a key that's missing from config.json back to its default on every load
  (`fillMissing`): JsonAdapter alone only sets what the file has, so a deleted key kept its old
  value and the next save wrote it back.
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
- `MText { optical: true }` centers a short label by its ink: across by its own glyphs, up and down
  by all ten digits' ink for numbers (each digit's own ink put the workspace 2 a pixel low).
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
- Polkit prompt: only one agent can register (polkit-gnome runs here as a user service); stop it,
  restart mochi, trigger with `timedatectl set-ntp true` (pkexec isn't setuid here), then stop
  mochi, start polkit-gnome again and restart mochi.
- Clicking things: `hyprctl dispatch 'hl.dsp.cursor.move({ x = X, y = Y })'` (logical px) then
  `ydotool click 0xC0`; put the cursor back afterwards.
- Package check: `nix build` (pinned to the dotfiles' nixpkgs/quickshell revisions in flake.lock).
  Flakes skip untracked files: `git add` new files first, or the package ships without them.
- `session.lock` can be an external command (here `hyprlock || loginctl lock-session`): an idle or
  session lock then doesn't show in `ipc call lock isLocked`; check for the locker process.
- IPC functions with parameters need every argument: `ipc call record toggle ""` (not `toggle`).
- `grim` hangs while the monitors are DPMS-off: hypridle locks (hyprlock) after 5 idle minutes and
  turns the screens off a minute later. Check `pgrep -a hyprlock` / `dpmsStatus` before screenshots
  or clicks; while locked, test through IPC only. Never kill a PID without checking its name
  (`ps -p PID -o comm=`): an unlabeled pgrep line once killed the user's hyprlock, leaving
  Hyprland's "lockscreen app died" screen (`allow_session_lock_restore` is on here: starting
  `hyprlock` again through `hl.dsp.exec_cmd` restores the lock).
- Test CalDAV against a throwaway Radicale (`nix build nixpkgs#radicale`, htpasswd plain auth on
  127.0.0.1); `agenda.py --forget <account>` deletes a test account's saved password.
- `pgrep -f`/`pkill -f` patterns also match the shell running them (its command line contains
  the pattern): kill by exact name (`pkill -x`) or an anchored full path.

## Working with the maintainer
- Answer in one sentence when asked to ("in one sentence", "short response"); otherwise keep it
  brief and lead with the answer.
- Don't edit `~/dotfiles` without asking (reading is fine). mochi never writes Hyprland config.
- Commit and push only when asked. The remote is SSH (`git@github.com:...`; HTTPS has no
  credentials here). Commits and PRs carry no AI attribution lines or session links.
- Tests change real state: back up `~/.config/mochi-shell/config.json` first and put back
  everything a test touched (config, clipboard and cliphist history, notes, clock state,
  notifications, wallpaper, volume and mic at 1.00, power profile balanced, monitors, workspace 1 on
  DP-2 and 2 on DP-3, the pointer's position, the polkit-gnome service).
- Never test alarms or timers at full volume.
- Type with ydotool only when a mochi panel surely has the keyboard (type one character and check
  it arrived first); never send Escape or Ctrl+Z otherwise, and don't open keyboard-grabbing panels
  while the maintainer may be typing.
- Before screenshots or clicks, check the session isn't locked (`pgrep -a hyprlock`) and the
  screens are on (`hyprctl -j monitors`, `dpmsStatus`). Never unlock it unless asked.
- Anything published (README, website, GIFs) shows nothing personal: no home city in the weather
  (set a stand-in like Kyoto for the shot, then put it back), no notifications, no private window
  titles.
- Keep the SF Pro Rounded font.

## Publishing
- Public repo: github.com/shalevc1098/mochi-shell (MIT). The website is `docs/index.html`, served by
  GitHub Pages from `main` /docs at shalevc1098.github.io/mochi-shell; README and site share the
  media in `docs/assets/`.
- `.github/workflows/claude-review.yml` reviews pull requests with Claude
  (the owner's and collaborators' PRs on open and every push, others on a `/claude review` comment).
  It skips itself until the `CLAUDE_CODE_OAUTH_TOKEN` secret exists.
- Re-recording the media: on DP-3's empty workspace 2 with no popups, set `weather.location` to a
  stand-in ("Kyoto") so the calendar shows no home city, focus DP-3 with the pointer on it, then
  record `wf-recorder -g "2560,49 2560x1391" -r 60 -c libx264` (y=49 leaves out the other shell's bar)
  while opening the control center, calendar and launcher (1.4 s open, 0.9 s apart) and switching
  to workspace 4 and back. Restart mochi first if the workspace strip doesn't start at 1. Then:
  - `demo.mp4`: `scale=1280:-2`, libx264 crf 27, `+faststart`, no audio.
  - `panel.gif`: the control center opening, `crop=1500:900:2340:0`, 600 px wide, 128 colors.
  - `pill.gif`: `crop=480:105:0:0`, 720 px wide, cut from shortly before the pill leaves 2 to as long
    after it lands back as it rested on 4, so the loop rests evenly; check the moves frame by frame.
  Put the weather, workspaces and pointer back afterwards.

## Open items (2026-12-05)
- Not yet looked at on screen: Settings rows locked by `programs.mochi-shell.settings`.
- Untested on real hardware or services: Bluetooth device battery (no device), the
  gpu-screen-recorder portal flow (the replay buffer was tested with a stub recorder), CalDAV against
  real providers (tested against Radicale).
- The maintainer still runs another shell; mochi isn't wired into `~/dotfiles` yet.
- Deferred: theming other apps from mochi's colors (GTK, Qt, terminals).
