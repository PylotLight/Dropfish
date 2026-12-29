# M0 status — Dropfish

Date: 2026-12-28 (Australia/Melbourne)
Machine: Apple Silicon arm64, macOS 27.3.1 (26C91), host `AU_KPXY60649J`
Compiler: Apple clang 21.0.0 (clang-2100.5.3.3), target `arm64-apple-darwin27.3.0`
Blood: 0.0.25 at `/Users/lochy/.blood/toolchains/v0.0.25/blood`
Upstream pin: `anomalyco/blood` `v0.0.25`, commit `427981f4d5a53da52eaa1f70b75170bd23c2de46`
Bundle: `out/Dropfish.app`, `CFBundleIdentifier = com.pylotlight.dropfish`

> **Migration note (2026-12-29):** Dropfish moved off the patch stack to a
> standalone Blood package. The app sources now live in `src/` (`namespace
> dropfish`), the UI host packages come from the `PylotLight/blood-ui` fork
> pinned in `package.lock`, and `patches/` has been removed. The patch
> references below are historical records of the M0 work; see `README.md` for
> the current build and upgrade flow.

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
- `patches/0006-shortcut-settings-and-fallback.patch` — shortcut settings
  cleanup: one current-shortcut row with Record/Clear, `⌥⌥` symbol for
  double-tap Option (plain words in accessibility labels), Quick picks without a
  duplicate Double-tap Option, and a compact inline Input Monitoring hint with
  Grant only when double-tap Option is selected or recording. When double-tap
  Option is selected without permission, the previous working chord stays
  active (or falls back to a chord preset) with a toast; permission is polled
  every second so double-tap Option registers without restart, and Grant calls
  `CGRequestListenEventAccess` and opens System Settings → Input Monitoring.
- `patches/0007-quick-actions-and-menu-bar.patch` — quick window top-right
  command-palette/settings buttons route clicks, hover, and release through the
  scene input path; macOS `NSStatusItem` menu bar item with **Settings…**,
  **Show/Hide Quick Terminal**, and **Quit Dropfish**; host menu actions are
  delivered to bterm via `EV_MENU` (`UI_MENU_ACTION_SETTINGS`,
  `UI_MENU_ACTION_TOGGLE_QUICK`); tests for quick-action hit regions, click
  routing, and menu actions.
- `patches/0008-hotkey-recorder-applies-config.patch` — the shortcut recorder
  handlers now call `bt_apply_config_all` after persisting, so the settings
  panel immediately shows the captured chord or `⌥⌥` instead of the previous
  shortcut; test covers both the double-tap and key-chord capture paths.
- `patches/0009-reopen-and-launch-fallback.patch` — reopening the app while it
  is running (macOS reopen event) shows/toggles the Quick Terminal instead of
  opening a normal window; normal windows remain `Cmd+N` only. Showing the
  Quick Terminal re-syncs the global hotkey. When double-tap Option is selected
  at launch without Input Monitoring permission, the fallback order explicitly
  prefers the saved chord, then Control+`, then the other chord presets, and
  shows the fallback toast; permission polling switches back to double-tap
  Option automatically once granted. Tests cover reopen behavior and fallback
  candidate ordering.
- `patches/0010-palette-quit-scroll-and-permission-prompt.patch` — pins
  **Quit Dropfish** as the first command-palette entry under an `App` category;
  handles mouse-wheel/trackpad scroll over the palette card to move the visible
  window and selection through all entries; requests Input Monitoring once at
  launch when double-tap Option is selected without permission; permission
  polling queries any open window so it keeps running after window changes.
  Tests cover palette quit, palette scroll, and fallback ordering.
- `patches/0011-quick-terminal-side-resize-and-smooth-slide.patch` — quick
  terminal left/right edges and bottom corners are draggable resize handles
  (6 pt hit zone, bottom edge still resizes height); width is clamped to
  50–100% and height to 30–95% of the visible display, the opposite edge stays
  anchored, and both `quick_terminal_width` / `quick_terminal_height` persist on
  release. The show/hide slide now runs on the host `CADisplayLink` with
  cubic-bezier ease-out (`0.16, 1, 0.3, 1`) for show and ease-in
  (`0.4, 0, 1, 1`) for hide, a separate alpha curve that reaches full opacity
  sooner than the slide, exact final frame/alpha, Reduce Motion instant path,
  and mid-flight reversal. Tests cover side/corner hit regions, clamping, and
  width persistence.
- `patches/0012-glass-material-controls.patch` — adds glass/material config
  fields `glass_style` (`regular`/`clear`), `glass_opacity`, `frost_opacity`,
  `glass_tint_alpha`, `glass_tint` (`#RRGGBB`, normalized lowercase; empty uses
  the theme background), and `glass_corner_radius` (0–48 pt, applied to the
  quick terminal). The Appearance settings tab gains a Glass section with
  Liquid Glass and Frosted presets, style cycle, opacity/frost/tint/radius
  steppers, and a tint cycle; every change applies live and persists. The
  `bt_apply_glass` cache now tracks all material fields, and `bt_glass_knobs`
  maps config to the host `GlassKnobs` (style, tint RGB, appearance, radius).
  Tests cover parsing/normalization/warnings/round-trip, clone independence,
  settings rendering and click routing, cache invalidation, and knob mapping.
- `patches/0013-hide-dismisses-overlays.patch` — hiding the quick terminal
  (`bt_hide_quick_terminal`, reached from the hotkey, `bt_toggle_quick_terminal`,
  `EV_REOPEN`, `EV_BLUR`, and the quit path) now dismisses any open `BtOverlay`
  (settings, command palette, confirm dialogs), cancels pane overlays (find bar,
  safe paste), clears pending clipboard confirmation, stops an in-progress
  hotkey recording via `bt_stop_hotkey_record`, clears pointer state, and marks
  the window dirty so the next show renders clean. Tests cover settings/palette/
  confirm overlays, find bar, and hotkey recording across the hide paths.
- `patches/0014-notifications-and-activity-badges.patch` — adds
  `notifications_enabled`, `notify_on_command_finish`, `activity_badges`, and
  `long_command_seconds` config fields (parsed, clamped, rendered, cloned, and
  persisted live from Settings → Behavior). `OSC 9` / `OSC 777;notify` and
  `OSC 99` notifications post through `ui.desktop.notify` only when the app or
  quick terminal is unfocused and notifications are enabled; clicking a
  notification focuses the quick terminal and its originating tab/pane.
  Background output, bells, and notifications mark per-tab activity badges
  (cleared on focus) with a tab-bar needs-attention dot and a Dock badge count
  when `show_dock_icon` is on. `OSC 133` prompt marks now surface as
  `PaneAction.PromptMark`; commands running past `long_command_seconds` show a
  running dot, a done mark on finish, and an unfocused finish notification.
  Tests cover config parsing/round-trip/persistence, notification focus gating
  and click routing, activity badges and Dock badge counts, long-command
  timing/done marks/finish notifications, OSC 133 action wiring, and tab-bar
  rendering.
- `patches/0015-launch-at-login-and-auto-update.patch` — adds `launch_at_login`
  (default false), `auto_check_updates` (default true), and `last_update_check`
  config fields; Settings → Behavior gains an Application **Launch at login**
  toggle backed by `SMAppService.mainApp` (real status, RequiresApproval hint +
  **Open** button, NotFound `/Applications` hint, failure toasts, 2 s polling to
  sync System Settings changes) and an **Updates** section (auto-check toggle,
  status/detail line, **Check for updates**, **Install**). Update checks fetch
  the GitHub `/releases/latest` JSON with a detached curl worker, compare SemVer
  against `CFBundleShortVersionString`, show `Update available: vX.Y.Z` in
  Settings, a toast, and the menu-bar tooltip/menu item (clicking opens
  Settings → Behavior), and install via `brew upgrade --cask dropfish` (or open
  the release page when Homebrew is missing). Automatic checks are throttled to
  once per day. Tests cover config parsing/round-trip, SemVer comparison,
  release JSON parsing, throttling, login-item status mapping, shell quoting,
  worker scripts, error summaries, Settings rendering/click routing, and main
  message/menu handling.
- `patches/0016-clickable-links-and-search-improvements.patch` — adds
  `link_clicks` (default `true`), `link_modifier` (`cmd`/`opt`/`ctrl`, default
  `cmd`), and `link_open_mode` (`editor`/`finder`, default `editor`) config
  fields (parsed, aliased, rendered, cloned, and persisted live from
  Settings → Terminal under Links). Link clicks honor the configured modifier
  and clickable-links toggle, hover is suppressed when disabled, `~` paths
  expand against `HOME`, and `file://`/file links open in the configured editor
  via `ui.desktop.open_file` (macOS `NSWorkspace` with `--goto` for VS Code
  family and `path:line:col` for Zed/Sublime, falling back to reveal) or reveal
  in Finder. The find bar gains whole-word (`Alt+W`) and regular-expression
  (`Alt+R`) toggles, invalid-regex feedback, and Up/Down query history while
  keeping the plain substring fast path; regex/whole-word search maps logical
  lines across soft wraps, wide characters, and scrollback. Tests cover config
  parsing/round-trip/clone, `~` expansion, desktop `open_file` validation and
  memory host, macOS editor argument mapping, link routing/fallback, pane link
  modifier/toggle behavior, find flags/history/wrapped/scrollback matches, and
  render counter/accessibility flags.
- `scripts/build.sh` builds `out/Dropfish` and packages `out/Dropfish.app` from
  `config/Info.plist`; `scripts/run.sh` launches the bundle binary with the
  isolated `~/.config/dropfish/config.toml`; `scripts/bootstrap.sh` handles the
  sixteen-patch stack idempotently.

## Acceptance checklist (`docs/ACCEPTANCE.md`)

| Item | Status | Evidence |
|---|---|---|
| Exact upstream tag matches lock, patch applies without conflicts | PASS | Fresh bootstrap applied `0001`–`0016` and printed `Prepared v0.0.25 (427981f4d5a53da52eaa1f70b75170bd23c2de46).` (`build-fresh-sixteen.log`). |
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
| Side/corner drag resize: left/right edges and bottom corners resize width and height, clamped 50–100% width / 30–95% height, persisted, PTY resize once on release | PASS (unit) / PARTIAL (live) | `quick terminal side and corner resize hit regions clamp and persist width` asserts the left/right/bottom/corner edge bitmasks, right-edge width clamp to 1728/864 pt, persisted width `0.5`, and left-edge width 1200 pt → `0.69`; the existing bottom-edge test still passes. Live synthetic drag was not delivered because `AXIsProcessTrusted=false`; manual drag remains. |
| Settings control panel for hotkey, quick width/height, opacity, glass, theme, font size, scrollback, confirm close; live + persisted | PASS | Headless render of the Behavior tab shows `Application` → `Show Dock icon`, `Quick Terminal size` Width 96% / Height 70%, and the shortcut recorder card. The user changed opacity to 0.55, unfocused split opacity to 0.2, and quick height to 0.6; all persisted to `~/.config/dropfish/config.toml`. The new quick width/height steppers were verified by config-driven geometry, unit test, and the live drag persistence. |
| Glass/material controls: `glass_style` regular/clear, `glass_opacity`, `frost_opacity`, `glass_tint_alpha`, `glass_tint` hex, `glass_corner_radius`; Liquid Glass and Frosted presets; live apply + persist | PASS (unit/UI + live config) / PARTIAL (live settings click) | `glass material fields normalize hex, warn on invalid values, and round-trip` covers parsing, clamping, lowercase normalization, invalid warnings, and TOML round-trip; `glass settings expose presets and material controls and route clicks` renders the Appearance Glass section, scrolls it into view, checks accessible labels, and clicks the Liquid Glass preset and style cycle; `bt_apply_glass refreshes its cache when material knobs change` and `bt_glass_knobs maps material config to host knobs` cover cache invalidation and knob mapping. Live `--demo` launch with `glass_style = "clear"`, `glass_opacity = 0.8`, `frost_opacity = 0.2`, `glass_tint_alpha = 0.3`, `glass_tint = "#112233"`, `glass_corner_radius = 18.0` rendered the tinted rounded glass window (`glass-live.png`). Live settings clicks remain manual because synthetic input needs Accessibility. |
| Hiding the quick terminal dismisses settings/palette/find/confirm overlays and stops hotkey recording; next show starts clean | PASS (unit) / PARTIAL (live) | `hiding the quick terminal dismisses overlays and stops hotkey recording` opens Settings with a find bar and active recording, hides via `bt_hide_quick_terminal`, and asserts overlay `None`, pane overlay `None`, `hotkey_recording == false`, and dirty; then covers the palette via `bt_toggle_quick_terminal` and a confirm dialog via `EV_REOPEN`. Live hotkey/Escape/click-outside hide remains manual because synthetic input needs Accessibility. |
| Global dropdown shortcut trigger, configurable, toggles from any app | PASS | `ctrl+grave` toggled the quick window (show from Finder and hide from the quick window); `quick_terminal_hotkey` is configurable in config and settings; hotkey registration prefers the quick window and re-syncs when the quick window is created. |
| Single-window discipline: launch shows only the dropdown; toggling never creates a second window; hotkey targets the quick window; normal windows only on explicit action | PASS | Launch created only the quick window; toggling reused the same quick window id; `Cmd+N` explicitly opened one normal window while the quick window stayed hidden; no duplicate quick window observed. |
| Installed app without `--config` resolves the Dropfish config path | PASS | `cio_default_config_path` returns `$XDG_CONFIG_HOME/dropfish/config.toml`, `~/.config/dropfish/config.toml`, or `%APPDATA%\\dropfish\\config.toml`; `config_io_tests.blood` asserts all three; `scripts/run.sh` still passes the explicit `--config ~/.config/dropfish/config.toml`. Live check: launching `out/Dropfish.app/Contents/MacOS/Dropfish` without `--config` produced the user's 60% height (`h=651`) and `lsof` showed `~/.config/dropfish/config.toml.lock` open. |
| Single-instance enforcement: launching Dropfish again while an instance is running exits the new process and asks the existing instance to show its quick window; never a second window | PASS | First instance pid `55229` with quick window `id=22447`. Second `./scripts/run.sh` exited in 49 ms with code 0; only one process and one window remained; the existing instance re-presented the same quick window and consumed the `config.toml.show` request. Lock file `config.toml.lock` is held for the process lifetime. |
| Double-tap Option trigger configurable alongside chord presets; settings panel entry; permission state + toast if denied; chord triggers keep working without permission | PASS (logic/UI) / PARTIAL (live permission grant) | `km_double_opt_mods` accepts `double-opt`, `double-option`, `double-alt` and optional `global:`; `km_to_macos_hotkey` maps double-opt to `(0, UI_MOD_OPT)`; `blood_ui_hotkey_permission` returns `2` (denied) on this machine and `register_modifier=0`; the cleaned Behavior render (`settings-shortcut-clean.png`) shows current `⌥⌥`, Record/Clear, compact `Input Monitoring needed for ⌥⌥` + Grant, and Quick picks `Off`/`^``/`⌥Space`/`⇧⌘``; live launch with `double-opt` showed toast `Double-tap Option needs Input Monitoring — using ^` until granted` (`screen-shortcut-fallback.png`), proving the fallback chord stayed active; permission is polled every 1s while double-opt is selected or recording so it registers without restart; `RequestHotkeyPermission` calls `hotkey_permission(opt, true)` and opens System Settings → Input Monitoring. Live double-tap was not exercised because granting Input Monitoring requires manual System Settings approval. |
| Slide/fade show-hide animation 120–180 ms, reversible mid-flight, instant with Reduce Motion, no per-frame PTY resize, native frame/alpha | PASS | `anim-live8.log`: show starts at `y=-618` (above the top edge), `alpha=0.00`, and reaches `y=33`, `alpha=1.00` in ~150 ms. `anim-live6.log`: hide goes `y=33` → `y=-612`, `alpha=1.00` → `0.00`. `anim-curve-test.log` (600 ms test duration) covers display-link show/hide interpolation, mid-flight reversal, exact final frame/alpha, and Reduce Motion instant show/hide; `set_logical_size` cancels the animation on size change, and the existing drag-resize test confirms PTY resize happens once on release. |
| Dropfish hidden/accessory app by default: no Dock icon/Cmd+Tab, quick window still shows/takes focus, settings/quit reachable, toggle back to regular Dock app | PASS (default accessory + toggle) / PARTIAL (live Cmd+Q) | `dock-toggle.log`: default `lsappinfo` type is `UIElement` and `lsappinfo front` is the Dropfish ASN; with `show_dock_icon = true` the type becomes `Foreground`. `config/Info.plist` has `LSUIElement = true`; the quick window still shows and becomes key/frontmost; the gear button is visible in the quick window; the command palette has `Quit Dropfish` and the quit confirmation is `Quit Dropfish?`; Settings → Behavior has a `Show Dock icon` toggle. Live `Cmd+Q` in accessory mode was not synthesized because synthetic input needs Accessibility (`AXIsProcessTrusted=false`); manual check remains. |
| Quick window top-right gear and command-palette buttons work | PASS (unit) / PARTIAL (live click) | `bterm quick window top-right actions route clicks to settings and palette` renders the quick scene, clicks the actual settings and palette button rects, and asserts the Settings and Palette overlays open; `quick actions hit region covers the top-right pill only on the borderless quick window` checks the hit region and button containment. Live synthetic clicks were not delivered because `AXIsProcessTrusted=false`; manual click remains. |
| macOS menu bar status item with Settings…, Show/Hide Quick Terminal, Quit Dropfish | PASS (host creation + unit) / PARTIAL (live menu click) | `ensure_app_initialized` creates an `NSStatusItem` with a template icon, tooltip/accessibility `Dropfish`, and menu items `Settings…`, `Show/Hide Quick Terminal`, separator, `Quit Dropfish`; debug run showed `NSStatusItem` non-nil and button window visible at `(1055,1084,30,33)`; `bterm menu bar actions open settings and toggle the quick terminal` sends `EV_MENU` actions and asserts Settings opens and the quick window hides. Live menu clicks were not possible because `AXIsProcessTrusted=false` and the machine's menu bar manager (`<<` icon) appears to collapse the status item; manual check remains. |
| Reopening the app while running shows/toggles the Quick Terminal instead of opening a normal window | PASS | `bterm reopen shows the quick terminal instead of opening a normal window` sends `EV_REOPEN` to a hidden quick window and asserts it becomes visible with no normal window created, then sends it again and asserts it hides. Live `open -a out/Dropfish.app` toggled the quick window: initial visible `(34,33,1659,651)` layer 3, reopen 1 hidden, reopen 2 visible, no normal window (`reopen-live.log`). |
| Launch with double-tap Option and no Input Monitoring falls back to Control+` with a clear toast, then switches to double-tap Option once granted | PASS (logic/UI) / PARTIAL (live grant) | `bt_fallback_hotkey_candidates` prefers the saved chord, then `ctrl+grave`, then the other chord presets; `bt_fallback_hotkey_candidates prefers saved chord then ctrl+grave` passes; live launch with `double-opt` showed the fallback toast (`screen-shortcut-fallback.png`); permission polling calls `bt_sync_hotkey` when the permission changes so double-tap Option registers without restart. Live grant remains manual. |
| Command palette pins Quit Dropfish at the top and supports wheel/trackpad scrolling | PASS (unit) / PARTIAL (live) | `palette quit entry is first and quits the app` asserts the first entry is `Quit Dropfish` and selecting it sets `app.quitting`; `palette scroll moves selection through the list` sends `EV_SCROLL` over the palette card and asserts selection moves and clamps; `km_palette_entries_for` tests assert the first entry is `Quit Dropfish` with `⌘Q`/`Ctrl+Shift+Q`. Live palette scroll/click remains manual because synthetic input is unavailable. |
| Input Monitoring prompt at launch and permission polling | PASS (logic/UI) / PARTIAL (live grant) | `bt_sync_hotkey` calls `hotkey_permission(opt, true)` once at launch when double-opt lacks permission, then registers the fallback chord and shows the toast; `bt_reconcile_hotkey_and_liveness` polls every 1s and calls `bt_sync_hotkey` when permission changes; `bt_query_hotkey_permission` now queries any open window. Live tccd logs from the installed binary show repeated `kTCCServiceListenEvent` preflight requests every second; live grant remains manual. |
| Live shortcut recorder: captures next key chord (modifiers+key, and double-tap modifier if supported), displays captured chord, saves `quick_terminal_hotkey`, re-registers live, offers Clear/Off; presets optional quick picks; report how capture was verified | PASS (logic/UI) / PARTIAL (live key capture) | `km_capture_hotkey_chord` unit test covers canonical chord conversion (`ctrl+alt+shift+super+key`, ignores key repeat, requires a modifier); the cleaned Behavior render (`settings-shortcut-clean.png`) shows one current-shortcut row (`⌥⌥`) with `Record`/`Clear`, compact permission hint, and `Quick picks` (`Off`, `^``, `⌥Space`, `⇧⌘``); `settings quick picks omit double-tap Option and keep chord presets` and the updated recorder test pass; `set_key_capture` bypasses menu bar/IME/sibling routing while recording; `bt_capture_hotkey_event` persists `quick_terminal_hotkey`, stops recording, and re-registers via `bt_sync_hotkey`. Live key capture was not synthesized because `AXIsProcessTrusted=false`; manual check remains. |
| Launch at login: Settings → Behavior toggle backed by `SMAppService.mainApp`, reflects real Login Items status, syncs with System Settings, toasts failures, `launch_at_login` config default false | PASS (unit/UI) / UNVERIFIED (live registration) | `up_login_item_status maps SMAppService raw values and toggle targets`, `behavior settings expose launch-at-login and update controls`, `behavior settings route launch-at-login and update clicks`, and `behavior update and login messages update state and request workers` cover raw status mapping, RequiresApproval/NotFound hints, Open button, toggle routing, and config sync. `bt_init_login_item` reads real status at launch, `bt_poll_login_item_status` polls every 2 s to sync external System Settings changes, and `bt_apply_login_item_pending` calls `SMAppService.mainAppService` register/unregister with a failure toast. Live registration was not exercised to avoid leaving a login item on this Mac; manual toggle remains. |
| Auto-update: GitHub releases check, SemVer compare with `CFBundleShortVersionString`, Settings `Update available: vX.Y.Z` + Install, toast/menu-bar hint, Check for updates, daily auto-check via `auto_check_updates` default true and `last_update_check` | PASS (unit/UI) / UNVERIFIED (live network/install) | `up_compare_versions and up_is_newer follow SemVer precedence`, `up_parse_release_json reads tag_name and html_url with fallbacks`, `up_should_auto_check throttles to once per day and handles clock skew`, `up_format_last_checked formats never and UTC timestamps`, `update status and detail lines cover every state`, `behavior settings expose launch-at-login and update controls`, `behavior settings route launch-at-login and update clicks`, and `menu bar update action opens behavior settings` cover version comparison, release parsing, daily throttling, Settings status/buttons, and the menu-bar hint action. `bt_start_update_check` runs a detached curl worker, `bt_finish_update_check` updates Settings/toast/menu-bar hint, and `bt_start_update_install` runs `brew upgrade --cask dropfish` or opens the release page. Live GitHub fetch and Homebrew install were not exercised in the unit run; manual check remains. |

## Build log tail

```text
Applied: 0001-wide-quick-terminal.patch
Applied: 0002-default-quick-terminal.patch
Applied: 0003-quick-terminal-controls.patch
Applied: 0004-quick-terminal-trigger-animation-dock.patch
Applied: 0005-dropfish-config-path.patch
Applied: 0006-shortcut-settings-and-fallback.patch
Applied: 0007-quick-actions-and-menu-bar.patch
Applied: 0008-hotkey-recorder-applies-config.patch
Applied: 0009-reopen-and-launch-fallback.patch
Applied: 0010-palette-quit-scroll-and-permission-prompt.patch
Applied: 0011-quick-terminal-side-resize-and-smooth-slide.patch
Applied: 0012-glass-material-controls.patch
Applied: 0013-hide-dismisses-overlays.patch
Applied: 0014-notifications-and-activity-badges.patch
Applied: 0015-launch-at-login-and-auto-update.patch
Applied: 0016-clickable-links-and-search-improvements.patch
Prepared v0.0.25 (427981f4d5a53da52eaa1f70b75170bd23c2de46).
ok: built bterm.main -> /Users/lochy/.capy/worktrees/jam_01MAZJ9ZYQKMQA8SR40BYRJAQH/out/Dropfish
Built /Users/lochy/.capy/worktrees/jam_01MAZJ9ZYQKMQA8SR40BYRJAQH/out/Dropfish
Packaged /Users/lochy/.capy/worktrees/jam_01MAZJ9ZYQKMQA8SR40BYRJAQH/out/Dropfish.app
```

## Tests

- `blood test apps/bterm`: `200 executed, 200 passed, 0 failed` (includes the
  new `single-pane link open mode loads config values and defaults to editor on config error`,
  `dm_open_link routes URLs file URIs and file targets through the desktop host`,
  `bt_apply_pane_config applies link settings and clears hover when clicks disabled`,
  `link settings messages update config, pane state, and clear hover when disabled`,
  `link settings labels and Terminal tab expose clickable link controls`,
  `hiding the quick terminal dismisses overlays and stops hotkey recording`,
  `glass material fields normalize hex, warn on invalid values, and round-trip`,
  `glass settings expose presets and material controls and route clicks`,
  `bt_apply_glass refreshes its cache when material knobs change`,
  `bt_glass_knobs maps material config to host knobs`,
  `quick terminal side and corner resize hit regions clamp and persist width`,
  `quick terminal bottom-edge resize clamps and persists height`,
  `km_capture_hotkey_chord`, settings shortcut-recorder and quick-picks tests,
  `hotkey recorder applies the saved shortcut to the settings model immediately`,
  `bterm reopen shows the quick terminal instead of opening a normal window`,
  `bt_fallback_hotkey_candidates prefers saved chord then ctrl+grave`,
  `palette quit entry is first and quits the app`,
  `palette scroll moves selection through the list`,
  `quick actions hit region covers the top-right pill only on the borderless quick window`,
  `bterm quick window top-right actions route clicks to settings and palette`,
  `bterm menu bar actions open settings and toggle the quick terminal`,
  `OSC 9 and 777 notifications post when unfocused, respect toggle, and clicks focus the source pane`,
  `activity badges mark background output and bells, clear on focus, and update dock badge`,
  `long-running commands show running and done marks and notify on finish when unfocused`,
  `PaneState emits PromptMark actions for OSC 133 command start and end`,
  `notification and activity fields parse, warn on invalid types, and round-trip`,
  `notification and activity settings toggles apply live and clear badges`,
  `tab strip shows long-running spinner, done mark, and bar attention indicator`,
  `update and login config fields default, parse, warn, and round-trip`,
  `up_login_item_status maps SMAppService raw values and toggle targets`,
  `up_strip_v and up_parse_version handle tags and invalid versions`,
  `up_compare_versions and up_is_newer follow SemVer precedence`,
  `up_parse_release_json reads tag_name and html_url with fallbacks`,
  `up_should_auto_check throttles to once per day and handles clock skew`,
  `up_format_last_checked formats never and UTC timestamps`,
  `up_shell_quote quotes spaces and embedded single quotes`,
  `up_check_script and up_install_script quote paths and record status`,
  `up_error_summary picks the last non-empty line and clamps control characters`,
  `up_buf_str reads NUL-terminated and capped buffers`,
  `up_path_helpers and up_temp_dir resolve the scratch directory`,
  `update status and detail lines cover every state`,
  `behavior settings expose launch-at-login and update controls`,
  `behavior settings route launch-at-login and update clicks`,
  `behavior update and login messages update state and request workers`,
  `menu bar update action opens behavior settings`, and the
  `cio_default_config_path` dropfish path assertions).
- `blood check apps/bterm`: `ok: check`.
- `blood test pkg/ui/terminal`: `270 executed, 270 passed, 0 failed` (includes
  whole-word/regex/invalid-pattern flags, Up/Down history, soft-wrapped wide
  and scrollback regex mapping, link modifier/toggle gating, and render
  counter/accessibility flag tests).
- `blood test pkg/ui/desktop`: `30 executed, 30 passed, 0 failed` (includes
  `validate_open_file`, `Host.Memory` open-file recording/reset, platform
  Unsupported/InvalidInput checks, and the macOS bridge test compiling and
  running `desktop_mac_tests=ok` with editor argument mapping).
- `blood test pkg/ui/window_host_tests.blood`: `28 executed, 28 passed, 0 failed`
  (62-symbol host ABI/header parity).
- Standalone host animation test (`/tmp/anim_curve_test.m` compiled against
  `pkg/ui/mac/shell_mac.m`): display-link show/hide interpolation, mid-flight
  reversal, exact final frame/alpha, and Reduce Motion instant show/hide pass
  (`anim-curve-test.log`); `hotkey_permission=2`, `register_modifier=0` on this
  machine.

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
- `settings-shortcut-clean.png` — cleaned Behavior shortcut row (`⌥⌥`,
  Record/Clear, compact Input Monitoring hint + Grant, Quick picks without
  Double-tap Option).
- `screen-shortcut-fallback.png` — live launch with `double-opt` showing the
  fallback toast `Double-tap Option needs Input Monitoring — using ^` until granted`.
- `screen-statusitem.png`, `menubar-statusitem2.png`, `statusitem-region.png`,
  `statusitem-region-off.png` — status item creation/visibility diagnostics.
- `build-quickactions-final2.log`, `test-quickactions-final.log`,
  `check-quickactions-final.log` — incremental seven-patch build, test, and check runs.
- `build-fresh-seven.log`, `test-fresh-seven.log`, `check-fresh-seven.log` —
  fresh seven-patch build from a clean `.cache/blood` and `out`, plus tests and
  check.
- `build-fresh-eight.log`, `test-recorder-fix.log`, `check-recorder-fix.log` —
  fresh eight-patch build and recorder-fix test/check runs.
- `build-fresh-nine.log`, `test-reopen-fallback.log`, `check-reopen-fallback.log`
  — fresh nine-patch build and reopen/fallback test/check runs.
- `build-fresh-ten.log`, `test-palette-perm.log`, `check-palette-perm.log` —
  fresh ten-patch build and palette/permission test/check runs.
- `build-fresh-eleven.log`, `test-resize-anim.log`, `check-resize-anim.log` —
  fresh eleven-patch build and side-resize/animation test/check runs.
- `anim-curve-test.log` — standalone display-link animation curve test output.
- `build-fresh-twelve.log`, `test-glass.log`, `check-glass.log` — fresh
  twelve-patch build and glass-material test/check runs.
- `build-fresh-thirteen.log`, `test-hide-dismiss.log`, `check-hide-dismiss.log`
  — fresh thirteen-patch build and hide-dismiss test/check runs.
- `build-fresh-fourteen.log`, `test-notifications.log`, `check-notifications.log`
  — fresh fourteen-patch build and notifications/activity test/check runs.
- `build-fresh-fifteen.log`, `test-launch-update.log`, `check-launch-update.log`
  — fresh fifteen-patch build and launch-at-login/auto-update test/check runs.
- `build-fresh-sixteen.log`, `test-links-search.log`, `check-links-search.log`
  — fresh sixteen-patch build and clickable-links/search test/check runs.
- `glass-settings.png` — headless Appearance settings render with the new
  glass/material controls below the Window group.
- `glass-live.png` — live `--demo` launch with clear glass, tint, frost, and
  corner radius configured.
- `reopen-live.log` — live `open -a` reopen toggling the quick window.
- `screen-fallback-nine.png` — live launch with `double-opt` showing the
  fallback toast and quick window.
