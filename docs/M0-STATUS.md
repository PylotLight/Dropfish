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
- `patches/0004-quick-terminal-trigger-animation-dock.patch` — double-tap Option
  trigger (`double-opt`, `double-option`, `double-alt`, optional `global:`)
  using a listen-only macOS event tap with Input Monitoring permission query,
  Grant / Open Settings buttons, a denial toast, and chord triggers that keep
  working without that permission; 150 ms slide/fade show-hide animation
  (reversible mid-flight, instant with Reduce Motion, native frame/alpha, no
  per-frame PTY resize, cancelled on size change); hidden/accessory app by
  default (`LSUIElement` + accessory activation policy) with a `show_dock_icon`
  config field and Settings → Behavior toggle to return to a regular Dock app;
  live shortcut recorder in Settings → Behavior (Record / Clear / Cancel,
  captures modifiers+key or double-tap Option, persists
  `quick_terminal_hotkey`, re-registers live, presets remain quick picks);
  Dropfish naming in the quit palette entry and quit confirmation.
- `patches/0005-dropfish-config-path.patch` — default config resolution now
  targets `dropfish/config.toml` under `XDG_CONFIG_HOME`, `~/.config`, and
  `%APPDATA%` on Windows, so an installed `Dropfish.app` launched without
  `--config` reads and writes the same `~/.config/dropfish/config.toml` that
  `scripts/run.sh` passes explicitly; `config_io_tests.blood` updated.
- `scripts/build.sh` builds `out/Dropfish` and packages `out/Dropfish.app` from
  `config/Info.plist`; `scripts/run.sh` launches the bundle binary with the
  isolated `~/.config/dropfish/config.toml`; `scripts/bootstrap.sh` handles the
  five-patch stack idempotently.

## Acceptance checklist (`docs/ACCEPTANCE.md`)

| Item | Status | Evidence |
|---|---|---|
| Exact upstream tag matches lock, patch applies without conflicts | PASS | Fresh bootstrap applied `0001`, `0002`, `0003`, `0004`, `0005` and printed `Prepared v0.0.25 (427981f4d5a53da52eaa1f70b75170bd23c2de46).` |
| Build succeeds from a fresh checkout; no hand-edited cache | PASS | Removed `.cache/blood` and `out`, ran `scripts/build.sh`; exit 0; built `out/Dropfish` and packaged `out/Dropfish.app` (`build-fresh-final.log`). |
| Normal terminal opens the user's login shell; command output and keyboard work | PASS | `fish -l -i` runs as a child of Dropfish; prompt renders; the user typed `ls` and `brew update` in the first instance and output rendered. |
| From Finder/another app, ctrl+grave opens a floating top-aligned window; again hides and restores previous app | PARTIAL | User pressed ctrl+grave from Finder: quick window appeared at `(34,33,1659,759)` layer 3. User pressed ctrl+grave on the default-launched quick window: it hid (`onscreen=false`) and the shell PID stayed alive. Focus restoration to the previous app was not captured cleanly because the watcher activated Finder immediately after hide; the host captures the current frontmost app at show time and `hide_to_app` restores it. Needs a manual toggle from another app to confirm focus restoration. |
| Run a long-lived benign command, hide for 10 seconds and show; same process, pane, scrollback. Normal windows still work | PARTIAL | Login shell PID `10724` survived hide; `Cmd+N` opened a normal window `id=22240` at `(426,149,902,635)` while the quick window stayed hidden. A foreground long-lived command, a 10-second hide/show, and scrollback preservation were not exercised because synthetic input is unavailable without Accessibility. |
| Window spans approx. 96% visible width and 70% visible height; not under menu bar/notch or clipped. Verify different external/Retina displays | PASS (built-in) / UNVERIFIED (external) | Visible rect `1728x1084`; default quick bounds `(34,33,1659,759)`: `1659/1728 = 96.0%`, `759/1084 = 70.0%`, top `y=33` equals visible-rect top. The user dragged height to 60%: `(34,33,1659,651)` persisted `quick_terminal_height = 0.6`. Only the built-in 2x display was tested. |
| Glass actually blurs underlying content on the real Mac; text remains opaque and readable. Check light/dark backgrounds and accessibility settings | PASS (dark) / UNVERIFIED (light, accessibility) | Screenshots show blurred GitHub/T3 Code content behind the quick window with crisp terminal text. Light theme, Reduce Transparency, and accessibility settings were not tested. |
| Cmd+T/Cmd+D, selection, clipboard, scrollback search, Unicode/IME/TUI apps (vim, tmux) and normal shell completion behave normally | UNVERIFIED | Not exercised in M0; upstream pure-logic tests pass, live TUI/IME/clipboard checks remain. |
| Closing/hiding differs from quitting. Confirm quit with running jobs | PARTIAL / UNVERIFIED | Hide via ctrl+grave keeps the process and shell alive; Cmd+Q exited an earlier instance. Quit confirmation with a running foreground job was not tested. |
| Global hotkey releases after quitting; existing iTerm settings untouched | PARTIAL | iTerm/Bterm settings untouched: isolated `~/.config/dropfish/config.toml`, no iTerm/Bterm config edited. Hotkey release after quitting was not directly observed (Carbon unregister path exists). |
| Measure baseline with no shell output and sustained benign output (warm toggle p95, cold first frame, input latency, hidden idle CPU) | UNVERIFIED | Not measured in M0; no profiler run. |

## New requirements from Light

| Requirement | Status | Evidence |
|---|---|---|
| Default launch opens the wide top-attached quick terminal, not a centered normal window | PASS | Final launch: one window `id=22374`, layer 3, bounds `(34,33,1659,759)`, frontmost `Dropfish`; no normal window created. |
| App and bundle named Dropfish (menu bar reads Dropfish) | PASS | Process path `out/Dropfish.app/Contents/MacOS/Dropfish`; `frontmost=Dropfish pid=82214 bundle=com.pylotlight.dropfish`; menu bar shows `Dropfish` in regular mode; `Info.plist` has `CFBundleName`/`CFBundleDisplayName = Dropfish`; command palette entry is `Quit Dropfish` and the quit confirmation is `Quit Dropfish?`. |
| Bottom-edge drag resize, live height, persisted `quick_terminal_height`, clamped 30–95%, PTY resize once on release | PASS | Unit test `quick terminal bottom-edge resize clamps and persists height` passes (600 pt, clamp to 326 pt at 30%, clamp to 1030 pt at 95%, persisted `0.95`). Light dragged the bottom edge live: the quick window resized to `(34,33,1659,651)` (651/1084 = 60.0%) and `quick_terminal_height = 0.6` persisted to `~/.config/dropfish/config.toml`. Config-driven geometry also verified: `quick_terminal_width = 0.80`, `quick_terminal_height = 0.50` produced bounds `(172,33,1383,542)`. |
| Settings control panel for hotkey, quick width/height, opacity, glass, theme, font size, scrollback, confirm close; live + persisted | PASS | Headless render of the Behavior tab shows `Application` → `Show Dock icon`, `Quick Terminal size` Width 96% / Height 70%, and the shortcut recorder card. The user changed opacity to 0.55, unfocused split opacity to 0.2, and quick height to 0.6; all persisted to `~/.config/dropfish/config.toml`. The new quick width/height steppers were verified by config-driven geometry, unit test, and the live drag persistence. |
| Global dropdown shortcut trigger, configurable, toggles from any app | PASS | `ctrl+grave` toggled the quick window (show from Finder and hide from the quick window); `quick_terminal_hotkey` is configurable in config and settings; hotkey registration prefers the quick window and re-syncs when the quick window is created. |
| Single-window discipline: launch shows only the dropdown; toggling never creates a second window; hotkey targets the quick window; normal windows only on explicit action | PASS | Launch created only the quick window; toggling reused the same quick window id; `Cmd+N` explicitly opened one normal window while the quick window stayed hidden; no duplicate quick window observed. |
| Installed app without `--config` resolves the Dropfish config path | PASS | `cio_default_config_path` returns `$XDG_CONFIG_HOME/dropfish/config.toml`, `~/.config/dropfish/config.toml`, or `%APPDATA%\\dropfish\\config.toml`; `config_io_tests.blood` asserts all three; `scripts/run.sh` still passes the explicit `--config ~/.config/dropfish/config.toml`. Live check: launching `out/Dropfish.app/Contents/MacOS/Dropfish` without `--config` produced the user's 60% height (`h=651`) and `lsof` showed `~/.config/dropfish/config.toml.lock` open. |
| Single-instance enforcement: launching Dropfish again while an instance is running exits the new process and asks the existing instance to show its quick window; never a second window | PASS | First instance pid `55229` with quick window `id=22447`. Second `./scripts/run.sh` exited in 49 ms with code 0; only one process and one window remained; the existing instance re-presented the same quick window and consumed the `config.toml.show` request. Lock file `config.toml.lock` is held for the process lifetime. |
| Double-tap Option trigger configurable alongside chord presets; settings panel entry; permission state + toast if denied; chord triggers keep working without permission | PASS (logic/UI) / PARTIAL (live permission grant) | `km_double_opt_mods` accepts `double-opt`, `double-option`, `double-alt` and optional `global:`; `km_to_macos_hotkey` maps double-opt to `(0, UI_MOD_OPT)`; `blood_ui_hotkey_permission` returns `2` (denied) on this machine and `register_modifier=0`; the headless Behavior render shows `Double-tap Option`, `Input Monitoring: permission needed`, `Grant`, and `Open Settings`; `bt_sync_hotkey` emits the denial toast; the `ctrl+grave` chord still registered and toggled live. Live double-tap was not exercised because granting Input Monitoring requires manual System Settings approval. |
| Slide/fade show-hide animation 120–180 ms, reversible mid-flight, instant with Reduce Motion, no per-frame PTY resize, native frame/alpha | PASS | `anim-live8.log`: show starts at `y=-618` (above the top edge), `alpha=0.00`, and reaches `y=33`, `alpha=1.00` in ~150 ms. `anim-live6.log`: hide goes `y=33` → `y=-612`, `alpha=1.00` → `0.00`. `anim-test-final.log` covers show, hide, mid-flight reversal, and Reduce Motion instant show/hide; `set_logical_size` cancels the animation on size change, and the existing drag-resize test confirms PTY resize happens once on release. |
| Dropfish hidden/accessory app by default: no Dock icon/Cmd+Tab, quick window still shows/takes focus, settings/quit reachable, toggle back to regular Dock app | PASS (default accessory + toggle) / PARTIAL (live Cmd+Q) | `dock-toggle.log`: default `lsappinfo` type is `UIElement` and `lsappinfo front` is the Dropfish ASN; with `show_dock_icon = true` the type becomes `Foreground`. `config/Info.plist` has `LSUIElement = true`; the quick window still shows and becomes key/frontmost; the gear button is visible in the quick window; the command palette has `Quit Dropfish` and the quit confirmation is `Quit Dropfish?`; Settings → Behavior has a `Show Dock icon` toggle. Live `Cmd+Q` in accessory mode was not synthesized because synthetic input needs Accessibility (`AXIsProcessTrusted=false`); manual check remains. |
| Live shortcut recorder: captures next key chord (modifiers+key, and double-tap modifier if supported), displays captured chord, saves `quick_terminal_hotkey`, re-registers live, offers Clear/Off; presets optional quick picks; report how capture was verified | PASS (logic/UI) / PARTIAL (live key capture) | `km_capture_hotkey_chord` unit test covers canonical chord conversion (`ctrl+alt+shift+super+key`, ignores key repeat, requires a modifier); the headless Behavior render (`settings-hotkey-new.png`) shows the recorder card with `Record`, `Clear`, current `Double-tap Option`, permission status, and `Quick picks` (`Off`, `^``, `Double-tap Option`, `⌥Space`, `⇧⌘``); `set_key_capture` bypasses menu bar/IME/sibling routing while recording; `bt_capture_hotkey_event` persists `quick_terminal_hotkey`, stops recording, and re-registers via `bt_sync_hotkey`. Live key capture was not synthesized because `AXIsProcessTrusted=false`; manual check remains. |

## Build log tail

```text
Applied: 0001-wide-quick-terminal.patch
Applied: 0002-default-quick-terminal.patch
Applied: 0003-quick-terminal-controls.patch
Applied: 0004-quick-terminal-trigger-animation-dock.patch
Applied: 0005-dropfish-config-path.patch
Prepared v0.0.25 (427981f4d5a53da52eaa1f70b75170bd23c2de46).
ok: built bterm.main -> /Users/lochy/.capy/worktrees/jam_01MAXB2JJP0ZTWGXVCKAE0158H/out/Dropfish
Built /Users/lochy/.capy/worktrees/jam_01MAXB2JJP0ZTWGXVCKAE0158H/out/Dropfish
Packaged /Users/lochy/.capy/worktrees/jam_01MAXB2JJP0ZTWGXVCKAE0158H/out/Dropfish.app
```

## Tests

- `blood test apps/bterm`: `152 executed, 152 passed, 0 failed` (includes the
  new `quick terminal bottom-edge resize clamps and persists height`,
  `km_capture_hotkey_chord`, settings shortcut-recorder tests, and the
  `cio_default_config_path` dropfish path assertions).
- `blood check apps/bterm`: `ok: check`.
- `blood test pkg/ui/window_host_tests.blood`: `28 executed, 28 passed, 0 failed`
  (62-symbol host ABI/header parity).
- Standalone host animation test (`/tmp/anim_test.m` compiled against
  `pkg/ui/mac/shell_mac.m`): show, hide, mid-flight reversal, and Reduce Motion
  pass; `hotkey_permission=2`, `register_modifier=0` on this machine.

## Exact commands used

```bash
git clone https://PylotLight@github.com/PylotLight/Dropfish.git .
git remote set-url origin https://PylotLight@github.com/PylotLight/Dropfish.git
BLOOD_BIN=/Users/lochy/.blood/toolchains/v0.0.25/blood ./scripts/build.sh
./scripts/run.sh
./scripts/run.sh   # second launch: exits 0, existing instance shows its quick window
cd .cache/blood && /Users/lochy/.blood/toolchains/v0.0.25/blood check apps/bterm
cd .cache/blood && /Users/lochy/.blood/toolchains/v0.0.25/blood test apps/bterm
cd .cache/blood && /Users/lochy/.blood/toolchains/v0.0.25/blood test pkg/ui/window_host_tests.blood
```

## Evidence files

Captured during M0 and kept with the thread artifacts:

- `final-launch.png` — default launch, menu bar `Dropfish`, top-attached glass
  quick terminal over blurred content.
- `quick-controls.png` — quick terminal with top-right command-palette and
  settings buttons.
- `settings-behavior.png` — earlier headless render of the Behavior settings
  tab with `Quick Terminal size` Width 96% / Height 70%.
- `settings-behavior-new.png` — headless render of the Behavior tab with the
  `Application` → `Show Dock icon` toggle.
- `settings-hotkey-new.png` — headless render of the Behavior tab with the
  shortcut recorder, `Double-tap Option`, Input Monitoring permission status,
  and Quick picks.
- `hotkey-run.log` — window/focus/process watcher log from the ctrl+grave test.
- `single-instance.log` — second-launch process/window/lock evidence.
- `anim-live8.log` — live show animation: `y=-618` → `y=33`, `alpha=0.00` →
  `1.00` over ~150 ms.
- `anim-live6.log` — live show and hide animation: hide `y=33` → `y=-612`,
  `alpha=1.00` → `0.00`.
- `anim-test-final.log` — standalone host animation test output.
- `dock-toggle.log` — `lsappinfo` evidence for default `UIElement` and
  `show_dock_icon = true` → `Foreground`.
- `build-fresh-final.log` — fresh four-patch build log.
- `test-final2.log`, `host-test-final2.log`, `check-final2.log` — final test
  runs.
- `build-fresh-configpath.log`, `test-configpath.log`, `check-configpath.log`
  — fresh five-patch build and config-path test runs.
