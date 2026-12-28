# Dropfish

Blood-native drop-down terminal for macOS 26+ Apple Silicon. Bundle ID:
`com.pylotlight.dropfish`.
The goal is a daily-driver iTerm-style global terminal with fast native rendering,
true glass, and searchable vertical sessions, built on Blood's own Bterm.

## Try the first slice

You need Git, Xcode command-line tools, and Blood **0.0.25** on your Apple Silicon Mac.
See [Blood installation](https://github.com/anomalyco/blood/tree/v0.0.25#install)
and [Bterm build instructions](https://github.com/anomalyco/blood/blob/v0.0.25/apps/bterm/README.md).

```bash
./scripts/build.sh
./scripts/run.sh
```

This clones the pinned source locally, applies four small Blood patches, and
builds the actual upstream native terminal, not a mock UI. The build produces
`out/Dropfish` and a minimal `out/Dropfish.app` bundle (`com.pylotlight.dropfish`).
The launcher seeds an isolated config with glass enabled, opacity 0.85 and
Control+` hotkey. Launching Dropfish opens the wide top-attached Quick Terminal
as the primary window; `Cmd+N` still opens a normal window. While the process is
running, toggle the Quick Terminal from another app with Control+` (configurable).
The quick window defaults to 96% of the pointer display's visible width and 70%
of its visible height, top-aligned under the menu bar. It slides down from the
top edge while fading in on show and reverses on hide (150 ms, reversible
mid-flight, instant when macOS Reduce Motion is enabled); the terminal grid does
not resize during the animation. Drag its bottom edge to resize the height live
(clamped to 30–95% of visible height); the height is persisted as
`quick_terminal_height` and the PTY resizes once on release. Launching Dropfish
again while an instance is already running exits the new process and asks the
existing instance to show its quick window; it never opens a second window.

Dropfish is a hidden/accessory app by default: no Dock icon and no Cmd+Tab entry
(`LSUIElement` plus accessory activation policy), while the quick window still
shows and takes keyboard focus. To make it a regular Dock app again, set
`show_dock_icon = true` in `~/.config/dropfish/config.toml` and restart, or turn
on **Show Dock icon** in Settings → Behavior. The quick window's gear button and
`Cmd+Q` while it is focused remain available for settings and quitting.

Open the native settings panel with `Cmd+,` or the gear button in the quick
window's top-right corner. It exposes the hotkey, quick width/height, background
opacity, glass on/off, theme, font size, scrollback, confirm-close and Dock-icon
settings; changes apply live and persist to `~/.config/dropfish/config.toml` (or
the XDG equivalent). Existing iTerm/Bterm configuration is untouched. If Control+`
is taken, try `opt+space`, `cmd+shift+grave`, or `double-opt` (double-tap Option).
Double-tap Option uses a listen-only macOS event tap and needs **Input
Monitoring** permission (System Settings → Privacy & Security → Input
Monitoring); the settings panel shows the permission state and offers Grant /
Open Settings buttons, and a toast appears if it is denied. Chord triggers keep
working without that permission. To run a static showcase: `./scripts/run.sh --demo`.

## Structure

```
upstream.lock                  # exact Blood release/commit
patches/0001-wide-quick-terminal.patch
patches/0002-default-quick-terminal.patch
patches/0003-quick-terminal-controls.patch
patches/0004-quick-terminal-trigger-animation-dock.patch
config/config.toml             # first-run defaults
config/Info.plist              # Dropfish.app bundle metadata
scripts/bootstrap.sh           # reproducible source checkout and patch application
scripts/build.sh               # documented upstream compilation + app bundle
scripts/run.sh                 # safe isolated config and launch
docs/DESIGN.md                 # product spec and prior engine research
docs/WORKING_MAP.md            # source map + implementation sequence
docs/ACCEPTANCE.md             # first real Mac test checklist
docs/M0-STATUS.md              # M0 build and validation evidence
licenses/Blood-MIT.txt
NOTICE.md
```

The generated `.cache/blood` and `out` are not part of the Git repository.
Start with a thin patch stack, then decide whether to extract app code into
a dedicated Blood workspace after validating packaging and dependency APIs.
Do not fork `pkg/vt`, `pkg/pty` or the renderer merely for styling.

## Status

M0 is built and validated on Apple Silicon macOS 27.3.1 with Blood 0.0.25.
See [docs/M0-STATUS.md](docs/M0-STATUS.md) for the PASS/FAIL/UNVERIFIED table,
build log tail, and exact commands. The vertical sidebar, resident menu bar,
full app packaging and remaining M1+ polish are planned work, not implemented
features.

Do not add CI or replace iTerm until the actual first slice is verified.
