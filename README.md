# Dropfish

Blood-native drop-down terminal for macOS 26+ Apple Silicon. Bundle ID:
`com.pylotlight.dropfish`.
The goal is a daily-driver iTerm-style global terminal with fast native rendering,
true glass, and searchable vertical sessions, built on Blood's own Bterm.

## Install with Homebrew

Dropfish ships from the shared [PylotLight/tap](https://github.com/PylotLight/homebrew-tap) cask:

```bash
brew tap PylotLight/tap
brew install dropfish
```

The cask installs `Dropfish.app` into `~/Applications/Dropfish.app` and requires
macOS 26 or later on Apple silicon. Release builds are produced by GitHub Actions
(`.github/workflows/release.yml`) and are not notarized; the cask's
`postflight_steps` clears the quarantine flag so `brew install` leaves a
launchable app. If you install the zip manually and macOS reports the app is
damaged or refuses to open it, run `xattr -cr ~/Applications/Dropfish.app`.
See [docs/RELEASING.md](docs/RELEASING.md) for how releases are cut.

## Build from source (local dev builds)

Local dev builds stay on your Mac: `scripts/build.sh` writes `out/Dropfish` and
`out/Dropfish.app` and never publishes, tags, or touches the Homebrew tap. That
keeps day-to-day work separate from the release pipeline in
`.github/workflows/release.yml`.

You need Git, Xcode command-line tools, and Blood **0.0.25** on your Apple Silicon Mac.
See [Blood installation](https://github.com/anomalyco/blood/tree/v0.0.25#install)
and [Bterm build instructions](https://github.com/anomalyco/blood/blob/v0.0.25/apps/bterm/README.md).

```bash
./scripts/build.sh
./scripts/run.sh
```

Dropfish is a standalone Blood package: `package.blood` declares the app and its
dependencies, and `package.lock` pins the exact commits and package hashes.
`scripts/build.sh` runs `blood pkg fetch` to populate the package cache, builds
`dropfish.main` with `blood build`, and packages `out/Dropfish.app`
(`com.pylotlight.dropfish`), signing it with `SIGN_IDENTITY` or the
`Fish Apps Release Signing` identity when available (ad-hoc otherwise). The app
sources live in `src/` (`namespace dropfish`). The UI host packages (`pkg/ui`
and its dependency closure) come from
[PylotLight/blood-ui](https://github.com/PylotLight/blood-ui), a fork of Blood
v0.0.25 with Dropfish's `pkg/ui` changes committed on top and tagged
`v0.0.25-dropfish.2`. There is no upstream checkout and no patch stack. The
build produces `out/Dropfish` and a minimal `out/Dropfish.app` bundle carrying
the Dropfish app icon (`assets/icons/Dropfish.icns`, rendered with Bloodshot;
see [assets/icons/README.md](assets/icons/README.md)).
The launcher seeds an isolated config with glass enabled, opacity 0.85 and
Control+` hotkey. When launched without `--config` (including the installed
`Dropfish.app`), Dropfish resolves its default config to
`$XDG_CONFIG_HOME/dropfish/config.toml`, `~/.config/dropfish/config.toml`, or
`%APPDATA%\dropfish\config.toml` on Windows. Launching Dropfish opens the wide top-attached Quick Terminal
as the primary window; `Cmd+N` still opens a normal window. While the process is
running, toggle the Quick Terminal from another app with Control+` (configurable).
The quick window defaults to 96% of the pointer display's visible width and 70%
of its visible height, top-aligned under the menu bar. It slides down from the
top edge while fading in on show and reverses on hide (150 ms, display-synced
ease-out/ease-in curves, reversible mid-flight, instant when macOS Reduce Motion
is enabled); the terminal grid does not resize during the animation. Drag its
bottom edge to resize the height live, or drag its left/right edges and bottom
corners to resize width and height (width clamped to 50–100%, height to 30–95%
of the visible display); the geometry is persisted as `quick_terminal_width` /
`quick_terminal_height` and the PTY resizes once on release. Hiding the quick
terminal dismisses any open command palette, find bar, or confirm overlay inside
it and stops an in-progress shortcut recording, so the next show starts clean;
the separate Settings window stays open. Launching Dropfish again while an
instance is already running exits the new process and asks the existing
instance to show its quick window; it never opens a second window.

Dropfish is a hidden/accessory app by default: no Dock icon and no Cmd+Tab entry
(`LSUIElement` plus accessory activation policy), while the quick window still
shows and takes keyboard focus. To make it a regular Dock app again, set
`show_dock_icon = true` in `~/.config/dropfish/config.toml` and restart, or turn
on **Show Dock icon** in Settings → Behavior. The quick window's gear button and
`Cmd+Q` while it is focused remain available for settings and quitting.

Open Settings with `Cmd+,`, the gear button in the quick window's top-right
corner, the command palette, or the menu bar's **Settings…** item. Settings
opens in its own standard macOS window titled **Dropfish Settings** with normal
traffic lights, centered on the active display at a normal window size (default
900×640, resizable), raised above the floating quick terminal; it is
independent of the quick terminal's size and position, hiding the quick
terminal leaves it open, closing it with the close button (or Escape) closes
only Settings, and reopening Settings raises the single existing window
(menu-bar update and Settings → Behavior entries switch to the requested tab).
Opening or focusing Settings does not auto-hide the quick terminal, and hiding
the quick terminal (hotkey, toggle, or clicking away) hides only the quick
window without hiding the app or Settings while Settings is visible. Once
Settings closes or focus moves off it, normal quick-terminal blur auto-hide
resumes; closing Settings returns focus to the quick terminal if it is still
visible. Its size is remembered as `settings_window_width` /
`settings_window_height`. The quick window's top-right gear and command-palette
buttons are clickable and open Settings and the command palette. The panel
exposes the hotkey, quick width/height, background opacity, glass on/off, glass
style (Regular/Clear), glass opacity, frost opacity, tint opacity, tint hex,
corner radius, the Liquid Glass and Frosted presets, theme, font size,
scrollback, confirm-close, Dock-icon, notification and activity, **Launch at
login**, update, and clickable-link settings; changes apply live and persist to
`~/.config/dropfish/config.toml` (or the XDG equivalent). **Launch at login**
uses macOS `SMAppService.mainApp` and reflects the real Login Items status
(including a hint and **Open** button when macOS requires approval, or a
`/Applications` hint when the app is not in a supported location). The
**Updates** section checks GitHub Releases against the bundle version, shows
**Update available: vX.Y.Z** with an **Install** button (Homebrew cask upgrade,
or opens the release page when Homebrew is missing), and offers **Check for
updates**. Automatic checks run once a day on launch when `auto_check_updates =
true` (the default); `last_update_check` stores the last check time.
Existing iTerm/Bterm configuration is untouched. If Control+` is taken, try
`opt+space`, `cmd+shift+grave`, or `double-opt` (double-tap Option). Double-tap
Option uses a listen-only macOS event tap and needs **Input Monitoring**
permission (System Settings → Privacy & Security → Input Monitoring). The
shortcut row shows the current shortcut (`⌥⌥` for double-tap Option) with
Record/Clear; Quick picks offer Off, `^``, `⌥Space`, and `⇧⌘``. When double-tap
Option is selected without permission, a compact inline hint offers Grant and
Dropfish keeps the previous working chord active until permission is granted;
permission is polled every second so double-tap Option starts working without a
restart. Chord triggers keep working without that permission.

Settings → **Diagnostics** shows the app version (from the bundle's
`CFBundleShortVersionString`), config path, crash log path, Input Monitoring
status, config status (including safe mode), a log-level cycle
(`off`/`error`/`warn`/`info`/`debug`/`trace`, applied on next launch), and
**Reset Dropfish** (deletes `config.toml` and cached app data after
confirmation, then restores defaults). The app version also appears in the
footer of every Settings tab. A crash handler appends signal and uncaught
exception backtraces to `~/Library/Logs/Dropfish/crash.log`. Config edits are
picked up immediately through a kqueue file watch (with a slow fallback poll),
hidden or occluded windows stop rendering and poll slowly, and scrollback is
capped at 250,000 lines per pane in memory. If `config.toml` fails to parse,
Dropfish starts in safe mode with defaults and a warning toast.

Dropfish also installs a macOS menu bar status item with **Settings…**,
**Show/Hide Quick Terminal**, and **Quit Dropfish**. When a newer release is
found, the status item tooltip and menu show **Update available: vX.Y.Z**;
choosing it opens the Settings window at the Behavior tab. Reopening the app while it
is running (Spotlight/Finder/`open -a`) shows or toggles the Quick Terminal
instead of opening a normal window; normal windows stay `Cmd+N` only. If
double-tap Option is selected at launch without Input Monitoring permission,
Dropfish requests permission once, falls back to Control+` and shows a toast
until permission is granted. The command palette pins **Quit Dropfish** at the
top and supports mouse-wheel/trackpad scrolling through the full list. To run a
static showcase: `./scripts/run.sh --demo`.

Dropfish posts macOS notifications for `OSC 9` and `OSC 777;notify` (and
`OSC 99`) program notifications when the app or quick terminal is not focused;
clicking a notification shows the quick terminal and focuses the originating
tab and pane. `notifications_enabled` (default `true`) toggles desktop
notifications. Background tabs that produce output or ring the bell show an
activity dot, and the tab bar shows a needs-attention indicator; when
`show_dock_icon = true` the Dock badge shows the number of tabs needing
attention. `activity_badges` (default `true`) toggles tab badges. With shell
integration, a command running longer than `long_command_seconds` (default
`10`; `0` disables) shows a running dot in its tab and a done mark when it
finishes. Command-finish notifications are controlled separately by
`notify_on_command_finish` (`"unfocused"` default, `"always"`, or `"never"`)
and `notify_on_command_finish_after` (seconds threshold, default `10`; `0`
notifies for any command); the legacy booleans `true`/`false` still parse as
`"unfocused"`/`"never"`. Settings live in Settings → Behavior and persist to
`config.toml`.

Dropfish saves its session so quitting or restarting it (including after a
Homebrew upgrade or relaunch) brings back the quick terminal's tabs, splits,
active tab/focus and each pane's working directory. `window_save_state`
(`"always"` default, `"never"`, or `"on-quit"`) controls saving; state is kept
in `session.toml` beside `config.toml` (`~/.config/dropfish/session.toml` by
default), written on quit and shortly after tab/layout/cwd changes so a crash
does not lose it, and restored by spawning fresh shells in the saved folders
(no stale processes). `undo_timeout` (default `5` seconds; `0` disables) parks
a closed tab with its running shells for `Cmd+Z` / `Cmd+Shift+T` (or the
command palette's **Undo Close Tab**) until the timeout expires.

`OSC 9;4` ConEmu progress reports (clear, normal, error, indeterminate, paused,
with an optional percentage) draw a thin line at the top of the pane using the
theme accent/error color; indeterminate progress animates, and the line clears
when the command finishes. `progress_style` (`"line"` default or `"off"`)
toggles it in Settings → Terminal → New panes.

Clickable links and file paths open with the configured modifier (default
`Cmd`) and open files in the configured editor (default) or reveal them in
Finder; `link_clicks` (default `true`), `link_modifier` (`cmd`/`opt`/`ctrl`),
and `link_open_mode` (`editor`/`finder`) live in Settings → Terminal under
Links and persist to `config.toml`. The find bar (`Cmd+F`) adds whole-word
(`Alt+W`) and regular-expression (`Alt+R`) toggles, an invalid-regex
indicator, and Up/Down query history; plain substring search keeps the fast
path.

`Alt+click` (`Option+click`) or right-click in a terminal pane opens a context
menu at the pointer with Copy (when text is selected), Paste, Select All, Copy
Path or Copy URL and Open File or Open URL when the click lands on a path or
link, New Tab, Split Right, Split Down, Close Tab, Close Pane, Clear Scrollback,
Find, Open Settings, Toggle Quick Terminal, and Quit Dropfish. Each row shows
its shortcut; Up/Down and Enter navigate, Esc closes, and clicking outside
dismisses. Plain clicks and drags keep selecting text, and Option-as-Alt input
is unchanged. Right-clicks pass through to mouse-tracking terminal apps; hold
Shift while right-clicking to open the menu there.

## Structure

```
package.blood                  # Dropfish Blood package: deps, grants, FFI, batches
package.lock                   # pinned Blood package commits and hashes
src/                           # Dropfish app sources (namespace dropfish)
upstream.lock                  # upstream Blood tag/commit and blood-ui fork tag
config/config.toml             # first-run defaults
config/Info.plist              # Dropfish.app bundle metadata
scripts/bootstrap.sh           # blood pkg fetch for the locked packages
scripts/build.sh               # blood build + app bundle + signing
scripts/run.sh                 # safe isolated config and launch
scripts/install-blood.sh       # download + verify Blood 0.0.25 for CI/release
scripts/render-cask.sh         # render Casks/dropfish.rb.tmpl
scripts/update-tap.sh          # push the rendered cask to PylotLight/homebrew-tap
scripts/release.sh             # build, zip, publish release, update tap
scripts/bench.sh               # headless PTY/paste benchmarks; live probes opt-in
scripts/bench/measure.swift    # opt-in cold-start and idle CPU probe
scripts/live-guard.sh          # opt-in + no-running-instance guard for live probes
scripts/check-headless.sh      # CI check: headless tests/bench, no GUI or config writes
Casks/dropfish.rb.tmpl         # Homebrew cask template
.github/workflows/ci.yml       # Blood check/test/build + app artifact
.github/workflows/release.yml  # manual release build + tap update
docs/DESIGN.md                 # product spec and prior engine research
docs/WORKING_MAP.md            # source map + implementation sequence
docs/ACCEPTANCE.md             # first real Mac test checklist
docs/M0-STATUS.md              # M0 build and validation evidence
docs/RELEASING.md              # release pipeline, secrets, and brew install
licenses/Blood-MIT.txt
LICENSE
NOTICE.md
```

The generated `out` directory is not part of the Git repository. Blood packages
are cached outside the checkout (`~/.cache/blood/v1/pkgs` by default, or
`BLOOD_PKG_CACHE`). Do not fork `pkg/vt`, `pkg/pty` or the renderer merely for
styling.

## Upgrading Blood

Dropfish pins Blood through `package.lock`, not through a patch stack:

1. Pick the new Blood release tag and commit (for example `v0.0.26`).
2. Update [PylotLight/blood-ui](https://github.com/PylotLight/blood-ui): copy the
   new tag's package closure (`pkg/ui` plus the packages listed in its
   `workspace.blood`) over `pkg/`, reapply the Dropfish `pkg/ui` commit
   (`git log v0.0.25-dropfish.2` shows the exact files), resolve any conflicts,
   and tag the result (for example `v0.0.26-dropfish.1`). Push the tag.
3. In this repo, update the `tag` in `package.blood` (and any changed `path`s),
   run `blood pkg lock`, and commit `package.lock`.
4. Update `upstream.lock`, `scripts/install-blood.sh`, and the docs to the new
   Blood version.
5. Run `blood check`, `blood test`, and `./scripts/build.sh`, then smoke-test
   the packaged app.

`blood pkg update` refreshes the lock when a fork tag moves; `blood pkg fetch`
only reads the locked commit.

## Status

M0 is built and validated on Apple Silicon macOS 27.3.1 with Blood 0.0.25.
See [docs/M0-STATUS.md](docs/M0-STATUS.md) for the PASS/FAIL/UNVERIFIED table,
build log tail, and exact commands. The vertical sidebar, resident menu bar,
full app packaging and remaining M1+ polish are planned work, not implemented
features.

## Testing and benchmarks

The test suite is headless by default: tests use `ui.Window.headless`, the
in-memory `ui.desktop.Host.Memory` host, `std.sys.Process.Test`, and temporary
directories for config/state. They never launch `Dropfish.app`/`out/Dropfish`,
open real windows, inject input, write the real clipboard, or touch
`~/.config/dropfish`.

`./scripts/check-headless.sh` is the CI gate: it statically audits
`src/*_tests.blood` (no `ui.Window.open`, live desktop host, process spawn,
clipboard calls, or real config paths), runs `blood test` with
`DROPFISH_LIVE_TESTS` unset and an isolated `XDG_CONFIG_HOME`, runs the default
benchmark, and fails if either writes Dropfish config/state or launches a new
Dropfish process. It also checks that `scripts/live-guard.sh` and
`scripts/bench/measure.swift` refuse a live run without opt-in, with the real
config path, or while another Dropfish instance is running.

`./scripts/bench.sh` is headless by default (synthetic PTY key-to-echo latency
and paste throughput). Live cold-start/idle probes are opt-in only with
`--live-app`; they require no running Dropfish instance, run with an isolated
temporary `HOME`/`XDG_CONFIG_HOME`/`TMPDIR` and `/bin/sh`, and never pass
`--cmd` (the default shell is fish). Future live tests must follow the same
rules via `scripts/live-guard.sh` and `DROPFISH_LIVE_TESTS=1`, and should skip
with a clear message when opt-in is missing.

CI (`.github/workflows/ci.yml`) runs `blood check`,
`./scripts/check-headless.sh`, and `scripts/build.sh` for every push to `main`
and every pull request, preferring an online self-hosted ARM64 Mac runner and
falling back to GitHub-hosted `macos-26`. Releases are cut manually from
`.github/workflows/release.yml` (same runner preference); see
[docs/RELEASING.md](docs/RELEASING.md).
