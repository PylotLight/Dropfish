# Working map: Bterm to our native terminal

## Current checked base

Blood tag v0.0.25, exact SHA in `upstream.lock`. Dropfish is now a standalone
Blood package (`package.blood` + `package.lock`): the app sources derived from
Bterm live in `src/` (`namespace dropfish`, entry `dropfish.main`), and the UI
host packages come from the `PylotLight/blood-ui` fork pinned in
`package.lock`. There is no upstream checkout or patch stack. We do not invent
a public Bterm library API. The existing native app remains the entry point:
`dropfish.main`.

| Upstream file or package | Ownership / next step |
|---|---|
| `src/main.blood` | App/window lifecycle, transport workers, existing Quick Terminal; patch `bt_position_quick_window` first. Preserve `bt_show_quick_terminal`, `bt_hide_quick_terminal`, `bt_toggle_quick_terminal`, `bt_sync_hotkey` and PTY lifetimes. |
| `src/chrome.blood` | Tabs, chrome, palette, settings; add/search a vertical sessions rail over the existing model. Use `BT_HOTKEY_PRESETS` instead of custom event taps. |
| `src/layout.blood` | Existing stable tab/split IDs, workspace reducer; extend rather than duplicate. |
| `src/config.blood`, `src/config_io.blood` | Config parser/persistence; add width/height/screen affinity/animation settings with defaults, validation, round-trip and hot reload tests. |
| `src/keymap.blood` | Shortcut parser/dispatch. Preserve terminal input, layer session selection keys above it. |
| `pkg/vt`, `pkg/ui/terminal`, `pkg/pty` | Upstream terminal engine, actual grid, process I/O. Do not copy or rewrite. |
| `pkg/ui` | Native host and GPU draw; current `bt_apply_glass` already uses `Window.set_glass` and quick radius 14pt. |
| Surffish FishKit | Reference for sidebar spacing, hover and active states, native glass shell and render scheduling. Verify ABI against this Blood version before reuse. |

## Phase order

1. M0 — Run the starter on Apple Silicon. Compare upstream unpatched Bterm
   with the patched geometry and config. Validate the checklist. Preserve
   existing working shell jobs; keep iTerm installed.
2. M1 — Own product identity and native package. Choose repo/app name and
   bundle IDs with Lochy, package `.app`, use separate dev/prod config.
   Add geometry fields and presets, explicit pin / auto-hide behavior, and
   menu-bar/launch-at-login controls only if the native host supports them.
   Keep changes reviewable, with smoke tests. Make hotkey errors clear.
3. M2 — Vertical workspace rail matching the screenshot: native 200–240pt
   width, searchable title/cwd, Cmd+1…9, add/close/rename, drag reordering,
   active/exit indicator. One unified glass surface, no browser/webview.
   Keep real terminal tabs/panes and selection. Hide/show must retain sessions.
   Never interleave terminal transcripts into the sidebar search index.
4. M3 — Native fast motion (120–180ms, reversible, respect Reduce Motion).
   Stable grid during animation; no per-frame PTY resize. Test Spaces/fullscreen,
   external display, focus restoration, and Stage Manager. Profile instead
   of assuming native means fast.
5. M4 — Settings/import/packaging, daily-driver parity and release readiness:
   hotkey, sizing, themes, shell/scrollback, clipboard, fonts, splits, search,
   shell integration, accessibility, high contrast, packaging & local update.
   Evaluate Linux later if desired. Do not add CI until manually requested.

Caveats: all new Blood APIs must come from the pinned source, not speculative code.
The Blood pre-alpha releases may break dependencies. Upgrade pin in a dedicated
review when M0/M1 passes. Do not enable unaudited network crypto/remote transport
in this local terminal MVP. For SSH use ordinary system ssh through the user's
shell, not a new embedded protocol stack.

## Target repository handoff

Once the user provides the new repository URL and access:
- Read the actual branch state and any existing README/license before adding files.
- If empty, initialize the starter without overwriting anything. If nonempty,
  merge non-conflicting parts on a dedicated review branch.
- Selected name and bundle ID: Dropfish, `com.pylotlight.dropfish`. Preserve upstream MIT attribution.
- Do not silently enable CI, set up paid services, change another Fish repo,
  make live shell changes, or install a permanent global hotkey on the user's Mac.
- Record actual build/test evidence in a short status file; no "working" claims
  without a real build and manual quick-window/shell acceptance.
