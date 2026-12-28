# M0 status — Dropfish

Date: 2026-12-28 (Australia/Melbourne)
Machine: Apple Silicon arm64, macOS 27.3.1 (26C91), host `AU_KPXY60649J`
Compiler: Apple clang 21.0.0 (clang-2100.5.3.3), target `arm64-apple-darwin27.3.0`
Blood: 0.0.25 at `/Users/lochy/.blood/toolchains/v0.0.25/blood`
Upstream pin: `anomalyco/blood` `v0.0.25`, commit `427981f4d5a53da52eaa1f70b75170bd23c2de46`
Bundle: `out/Dropfish.app`, `CFBundleIdentifier = com.pylotlight.dropfish`

## What shipped

- `patches/0001-wide-quick-terminal.patch` — quick window is 96% of the pointer
  display's visible width and 70% of its visible height, top-aligned under the
  menu bar.
- `patches/0002-default-quick-terminal.patch` — default launch opens the quick
  terminal as the primary window (no centered normal window); the quick panel
  activates; the default title is `Dropfish`; the macOS host captures the
  current frontmost app when showing the quick window so hiding restores the
  app that was active before the toggle.
- `patches/0003-quick-terminal-controls.patch` — `quick_terminal_width` /
  `quick_terminal_height` config fields (clamped 50–100% / 30–95%), Quick
  Terminal size controls in the native settings panel, bottom-edge drag resize
  (live height, PTY resize once on release, persisted `quick_terminal_height`),
  top-right command-palette/settings buttons on the quick window, hotkey
  targeting the quick window, single-instance enforcement (a second launch
  exits and asks the running instance to show its quick window), and tests.
- `scripts/build.sh` builds `out/Dropfish` and packages `out/Dropfish.app` from
  `config/Info.plist`; `scripts/run.sh` launches the bundle binary with the
  isolated `~/.config/dropfish/config.toml`; `scripts/bootstrap.sh` handles the
  three-patch stack idempotently.

## Acceptance checklist (`docs/ACCEPTANCE.md`)

| Item | Status | Evidence |
|---|---|---|
| Exact upstream tag matches lock, patch applies without conflicts | PASS | Fresh bootstrap applied `0001`, `0002`, `0003` and printed `Prepared v0.0.25 (427981f4d5a53da52eaa1f70b75170bd23c2de46).` |
| Build succeeds from a fresh checkout; no hand-edited cache | PASS | Removed `.cache/blood` and `out`, ran `scripts/build.sh`; exit 0; built `out/Dropfish` and packaged `out/Dropfish.app`. |
| Normal terminal opens the user's login shell; command output and keyboard work | PASS | `fish -l -i` runs as a child of Dropfish; prompt renders; the user typed `ls` and `brew update` in the first instance and output rendered. |
| From Finder/another app, ctrl+grave opens a floating top-aligned window; again hides and restores previous app | PARTIAL | User pressed ctrl+grave from Finder: quick window appeared at `(34,33,1659,759)` layer 3. User pressed ctrl+grave on the default-launched quick window: it hid (`onscreen=false`) and the shell PID stayed alive. Focus restoration to the previous app was not captured cleanly because the watcher activated Finder immediately after hide; the host now captures the current frontmost app at show time and `hide_to_app` restores it. Needs a manual toggle from another app to confirm focus restoration. |
| Run a long-lived benign command, hide for 10 seconds and show; same process, pane, scrollback. Normal windows still work | PARTIAL | Login shell PID `10724` survived hide; `Cmd+N` opened a normal window `id=22240` at `(426,149,902,635)` while the quick window stayed hidden. A foreground long-lived command, a 10-second hide/show, and scrollback preservation were not exercised because synthetic input is unavailable without Accessibility. |
| Window spans approx. 96% visible width and 70% visible height; not under menu bar/notch or clipped. Verify different external/Retina displays | PASS (built-in) / UNVERIFIED (external) | Visible rect `1728x1084`; quick bounds `(34,33,1659,759)`: `1659/1728 = 96.0%`, `759/1084 = 70.0%`, top `y=33` equals visible-rect top. Only the built-in 2x display was tested. |
| Glass actually blurs underlying content on the real Mac; text remains opaque and readable. Check light/dark backgrounds and accessibility settings | PASS (dark) / UNVERIFIED (light, accessibility) | Screenshots show blurred GitHub/T3 Code content behind the quick window with crisp terminal text. Light theme, Reduce Transparency, and accessibility settings were not tested. |
| Cmd+T/Cmd+D, selection, clipboard, scrollback search, Unicode/IME/TUI apps (vim, tmux) and normal shell completion behave normally | UNVERIFIED | Not exercised in M0; upstream pure-logic tests pass, live TUI/IME/clipboard checks remain. |
| Closing/hiding differs from quitting. Confirm quit with running jobs | PARTIAL / UNVERIFIED | Hide via ctrl+grave keeps the process and shell alive; Cmd+Q exited an earlier instance. Quit confirmation with a running foreground job was not tested. |
| Global hotkey releases after quitting; existing iTerm settings untouched | PARTIAL | iTerm/Bterm settings untouched: isolated `~/.config/dropfish/config.toml`, no iTerm/Bterm config edited. Hotkey release after quitting was not directly observed (Carbon unregister path exists). |
| Measure baseline with no shell output and sustained benign output (warm toggle p95, cold first frame, input latency, hidden idle CPU) | UNVERIFIED | Not measured in M0; no profiler run. |

## New requirements from Light

| Requirement | Status | Evidence |
|---|---|---|
| Default launch opens the wide top-attached quick terminal, not a centered normal window | PASS | Final launch: one window `id=22374`, layer 3, bounds `(34,33,1659,759)`, frontmost `Dropfish`; no normal window created. |
| App and bundle named Dropfish (menu bar reads Dropfish) | PASS | Process path `out/Dropfish.app/Contents/MacOS/Dropfish`; `frontmost=Dropfish pid=82214 bundle=com.pylotlight.dropfish`; menu bar shows `Dropfish`; `Info.plist` has `CFBundleName`/`CFBundleDisplayName = Dropfish`. |
| Bottom-edge drag resize, live height, persisted `quick_terminal_height`, clamped 30–95%, PTY resize once on release | PASS | Unit test `quick terminal bottom-edge resize clamps and persists height` passes (600 pt, clamp to 326 pt at 30%, clamp to 1030 pt at 95%, persisted `0.95`). Light dragged the bottom edge live: the quick window resized to `(34,33,1659,651)` (651/1084 = 60.0%) and `quick_terminal_height = 0.6` persisted to `~/.config/dropfish/config.toml`. Config-driven geometry also verified: `quick_terminal_width = 0.80`, `quick_terminal_height = 0.50` produced bounds `(172,33,1383,542)`. |
| Settings control panel for hotkey, quick width/height, opacity, glass, theme, font size, scrollback, confirm close; live + persisted | PASS | Headless render of the Behavior tab shows `Quick Terminal size` Width 96% / Height 70% plus hotkey presets. The user changed opacity to 0.55, unfocused split opacity to 0.2, and quick height to 0.6; all persisted to `~/.config/dropfish/config.toml`. The new quick width/height steppers were verified by config-driven geometry, unit test, and the live drag persistence. |
| Global dropdown shortcut trigger, configurable, toggles from any app | PASS | `ctrl+grave` toggled the quick window (show from Finder and hide from the quick window); `quick_terminal_hotkey` is configurable in config and settings; hotkey registration now prefers the quick window and re-syncs when the quick window is created. |
| Single-window discipline: launch shows only the dropdown; toggling never creates a second window; hotkey targets the quick window; normal windows only on explicit action | PASS | Launch created only the quick window; toggling reused the same quick window id; `Cmd+N` explicitly opened one normal window while the quick window stayed hidden; no duplicate quick window observed. |
| Single-instance enforcement: launching Dropfish again while an instance is running exits the new process and asks the existing instance to show its quick window; never a second window | PASS | First instance pid `55229` with quick window `id=22447`. Second `./scripts/run.sh` exited in 49 ms with code 0; only one process and one window remained; the existing instance re-presented the same quick window and consumed the `config.toml.show` request. Lock file `config.toml.lock` is held for the process lifetime. |

## Build log tail

```text
Applied: 0001-wide-quick-terminal.patch
Applied: 0002-default-quick-terminal.patch
Applied: 0003-quick-terminal-controls.patch
Prepared v0.0.25 (427981f4d5a53da52eaa1f70b75170bd23c2de46).
ok: built bterm.main -> /Users/lochy/.capy/worktrees/jam_01MAXB2JJP0ZTWGXVCKAE0158H/out/Dropfish
Built /Users/lochy/.capy/worktrees/jam_01MAXB2JJP0ZTWGXVCKAE0158H/out/Dropfish
Packaged /Users/lochy/.capy/worktrees/jam_01MAXB2JJP0ZTWGXVCKAE0158H/out/Dropfish.app
```

## Tests

- `blood test apps/bterm`: `150 executed, 150 passed, 0 failed` (includes the
  new `quick terminal bottom-edge resize clamps and persists height` test).
- `blood check apps/bterm`: `ok: check`.

## Exact commands used

```bash
git clone https://PylotLight@github.com/PylotLight/Dropfish.git .
git remote set-url origin https://PylotLight@github.com/PylotLight/Dropfish.git
BLOOD_BIN=/Users/lochy/.blood/toolchains/v0.0.25/blood ./scripts/build.sh
./scripts/run.sh
./scripts/run.sh   # second launch: exits 0, existing instance shows its quick window
cd .cache/blood && /Users/lochy/.blood/toolchains/v0.0.25/blood check apps/bterm
cd .cache/blood && /Users/lochy/.blood/toolchains/v0.0.25/blood test apps/bterm
```

## Evidence files

Captured during M0 and kept with the thread artifacts:

- `final-launch.png` — default launch, menu bar `Dropfish`, top-attached glass
  quick terminal over blurred content.
- `quick-controls.png` — quick terminal with top-right command-palette and
  settings buttons.
- `settings-behavior.png` — headless render of the Behavior settings tab with
  `Quick Terminal size` Width 96% / Height 70%.
- `hotkey-run.log` — window/focus/process watcher log from the ctrl+grave test.
- `single-instance.log` — second-launch process/window/lock evidence.
