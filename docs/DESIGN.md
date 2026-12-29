# Blood-native drop-down terminal — repository design

**Status:** proposal, 28 December 2026. macOS 26+ / Apple Silicon first. Dropfish, an independent PylotLight repository (bundle ID `com.pylotlight.dropfish`).

## 1. Product

A fast everyday iTerm replacement that also behaves like a Quake console: press one system-wide keyboard shortcut, a frosted terminal slides down from the active display's top edge, and the existing shell is immediately ready for input. Press it again and the window hides, returning focus to the previous app without killing jobs. The same terminal can open in normal windows. It should support existing zsh/fish/bash environments, SSH, tmux, HemVM, Docker, Kubernetes and coding agents without inventing another shell.

Visual target: the owner's iTerm screenshot has a nearly screen-wide dark translucent panel, rounded corners, a narrow searchable vertical session rail with command/directory labels and shortcut numbers, a single compact top row, and the main terminal over blurred desktop content. Build that experience, not a decorative browser-style terminal or an Electron app.

## 2. Engine decision: reuse Blood's own terminal

Start from **Blood 0.0.25's bterm application**, not a fresh terminal emulator and not a WebView/xterm.js. Confirm the pinned source and compiler are compatible in M0; update to a newer release only as a separate tested change. Upstream MIT license permits reuse with notices.

| Component | Decision |
|---|---|
| `pkg/vt` | Pure Blood VT500/xterm parser, screen, scrolling, input encoding, Unicode and dirty-row snapshots. No FFI/capabilities in the parser. |
| `pkg/ui/terminal` | Render the terminal directly in Blood UI, including local PTY transport, selection, search, safe paste, IME, links, shell integration and Kitty media. |
| `pkg/pty` | Native PTY/process lifecycle; retain the proven implementation. |
| `apps/bterm` | Reference/fork its tested app-level workspace, transport worker, configuration, keymap, chrome and Quick Terminal behavior. App source is not a stable public library; Dropfish now keeps its derived sources in `src/` (`namespace dropfish`) and pins the UI host packages through `PylotLight/blood-ui` and `package.lock`. Track upstream changes and keep custom deltas small. |
| Surffish/FishKit | Reuse compatible styling/tokens, sidebar, settings, adaptive redraw and packaging patterns. Do not import browser state or WebKit. Do not assume an older FishKit ABI matches Blood 0.0.25. |
| AppKit/Metal | Use Blood's existing native host and glass. Add minimal ObjC via FFI only for a concrete OS feature missing upstream, such as login-item/menu-bar control if needed. |

Upstream already has macOS global hotkey registration, floating quick-window placement, previous-app focus restoration, split panes, tabs, themes, prompt/CWD tracking, config and settings. The work is primarily product polish and lifecycle. Its current geometry (68% display width capped at 1200 pt, 45% height capped at 620 pt in the reviewed dev source) needs to become configurable rather than hardcoded. Verify these implementation details against the exact pin before altering them.

### Where Ichor fits

[Neky777/ichor](https://github.com/Neky777/ichor) is real and relevant. It is an independent Blood terminal engine with its own parser, per-reader incremental snapshots, generated C API and native Core Text/Metal view. The 0.12 dev app has tabs, search, shell and selection; the host owns PTYs and sessions. It documents Blood 0.0.23, a VT subset, limitations in Unicode segmentation/full Kitty keyboard events, no inline image protocols, and no session detach/restore in its standalone app. It also uses custom native view integration, not Blood's FishKit UI.

Ichor is worth a separate benchmark and potentially a later alternative engine if performance or agent-facing changed-row APIs justify it, not a default dependency. The published 0.11 synthetic agent replay is ~31.6 ms per 100,000 updates on one M1 Pro, compared with ~46.1 ms for libghostty-vt in that harness; it excludes PTY, input latency and presentation, so it does not establish the fastest desktop app or compare to Blood's own vt. Do not graft two terminal parsers/renderers into the MVP.

If a later spike selects Ichor, wrap its C API/Metal IchorView and own PTY/session lifecycle in Blood; reserve a sibling native surface inside the glass chrome, use a transparent background and test input/selection and stacking. Preserve its Apache-2.0 license/NOTICE and third-party terms; use original product artwork, not Ichor branding. Until that decision, keep Ichor source out of the shipping app.

## 3. Design: glass without compromising text and speed

- App window: dark translucent top-attached card, 96–98% of visible screen width and a user-adjustable 45–95% height (default 70%; optional near-fullscreen like the screenshot). 14–18 pt outer radius, thin subtle rim, no double framing. Respect the menu bar/notch and display safe bounds. Pixel-align the text at Retina scale.
- Real behind-window blur/material, not a screenshot of the desktop or simulated blur shader over every cell. Use existing Blood window glass knobs first. Keep the terminal's default cell background translucent over the effect, explicitly colored cells opaque where appropriate, and glyphs fully opaque. Separate background opacity from text opacity.
- One frosted material behind the window, a slightly lighter sidebar, thin separator and unobtrusive topbar. Start terminal background opacity around 0.80–0.90 and tune on bright and dark backgrounds. Opaque mode for Reduce Transparency/high contrast; respect Reduce Motion. No elaborate glass effects on each row.
- Sidebar (approx. 200–240 pt, collapsible): searchable sessions, active highlight, cwd/project label, optional command title, subtle activity or exit badge, Cmd+1…9, right-click rename/close/duplicate and drag order. Search index contains session metadata, not shell transcript. Collapsed rail overlays or uses a stable reserved region; do not resize the PTY on every animation frame.
- Terminal: mono font preference incl. installed Nerd Fonts, 12–15 pt default, adjustable cell metrics, truecolor, Powerline/box drawing, emoji and selection. Normal horizontal tabs/window mode configurable; keep the screenshot's vertical rail as default.
- Settings: shortcut, screen affinity, height/width, auto-hide vs pinned, animation and reduced transparency, opacity, font, profile, default shell/cwd, scrollback. Command palette later can expose the same actions. Dev builds have separate bundle IDs and configuration.

## 4. Quake lifecycle

One resident process, one quick-window workspace. A separate normal-window workspace is optional. Initial launch registers a user-selectable global chord (start ctrl+grave from existing bterm presets, with a conflict message; can choose Cmd+Shift+grave or Option+Space). Use existing `Window.register_hotkey` API; don't introduce a global keylogger. No blanket Accessibility permission merely to implement a registered shortcut. Verify actual OS permission behavior.

States: Hidden -> Showing -> Visible -> Hiding -> Hidden. Toggle requests during animation reverse/coalesce safely. A hide must preserve selected pane, PTY, scroll position and all running subprocesses. On show, capture prior app, choose display (pointer or configurable active monitor), place window without switching the user's entire Space, present a ready frame, focus terminal. On hide, restore focus only to the legitimate prior app. Avoid extra Dock/window activation. Initial first show can use a prewarmed login shell. Optional menu-bar control and launch-at-login; explicit Quit is separate and confirms running jobs. Do not force-kill unrelated process groups.

Use position/opacity animation (~120–180 ms) instead of changing terminal grid during slide. Compute geometry once per display and commit one debounced PTY resize after user resize/settle. Use actual native window/Spaces/fullscreen behavior; adding `NSWindow.CollectionBehavior` or an activation-policy adapter is a fallback if Blood host lacks the desired behavior, not a guarantee that all combinations work. Test fullscreen apps, Stage Manager, Mission Control, monitor changes, sleep/wake and multiple desktops.

## 5. Repository architecture

Implemented layout: `package.blood` + `package.lock` + `src/` + the
`PylotLight/blood-ui` fork (see `README.md`). The earlier suggested layout
below is kept for reference:

```
README.md
docs/DESIGN.md
docs/UPSTREAM.md             # pinned refs, reuse map, local patches and upgrade checklist
docs/MANUAL_MAC_CHECKLIST.md
workspace.blood
app/                         # app manifest and entry, state/reducer/effects
  session/                   # bterm-derived host, PTY worker, profile/session registry
  shell/                     # resident quick window, geometry, hotkey/focus
  chrome/                    # sidebar, compact top row, settings, command palette
  config/                    # versioned TOML, keymaps, profile defaults
native/                      # optional thin macOS host adapter only
vendor/                      # precisely pinned bterm sources if needed; license notices
scripts/                     # local build, bundle, check, benchmark, package
tests/                       # fixtures, pure state/layout tests, PTY and macOS gates
```

Reuse the upstream `bterm` session/worker and action vocabulary instead of forking `vt` or its UI rendering internals. Keep pure product state / update reducer independent from host effects. PTY reads and writes remain off the main thread; use the existing multiplexed worker and wake mechanism, bounded queues and fair per-pane processing. One terminal-state owner per pane. Paused/hidden presentation must not pause PTY drain or deadlock a shell waiting for terminal replies. Never snapshot or re-render all history on each write.

Use regular login shell semantics (test user shell selection and login PATH; do not blindly scrub required environment or read credential files). Use real system OpenSSH; respect existing ~/.ssh/config, ssh-agent and known_hosts. No built-in credential manager, no public network transport or agent transcript API in v1. Disable terminal-initiated clipboard writes by default or require confirmation (upstream has a configurable policy). Do not auto-open links; validate schemes and act on explicit clicks; guard remote file/graphics transfers. Safe paste confirmation, password prompt/IME handling, bounded scrollback (10k lines plus explicit memory budgets). Persist config, titles/order and cwd metadata only, never full scrollback by default. A restart can recreate tabs at their previous directories, but cannot magically resume shell processes; live sessions survive a hide, not necessarily app exit.

## 6. Implementation gates

| Phase | Deliverable | Acceptance |
|---|---|---|
| M0: baseline | Build pinned bterm with Blood 0.0.25; try Quick Terminal and glass. Record exact refs, screenshots, profiler. | Upstream tests and visible Mac validation; demonstrate shell survives hide/show; compare plain/blurred performance. No user config mutation. |
| M1: vertical slice | New standalone repo; dark transparent quick window, 1 working PTY, global toggle, focus return, settings for geometry and opacity. | Repeated 100 hide/show cycles, same shell PID and running job. Notch, multi-monitor and fullscreen checks. |
| M2: usable daily driver | Vertical session rail, new/close/reorder tabs, split panes, CWD, command titles, Cmd+numbers, keyboard/mouse selection/search, persistence of metadata. | 10 tabs plus split panes; hidden output continues, no session cross-talk; close confirmation; resize scrollback reflow. |
| M3: compatibility and performance | Real terminal workloads, latency and resource profiling, glass fallback. | Test zsh/fish, vim/nvim, tmux, fzf, SSH, HemVM CLI, Docker/kubectl, Codex/Antigravity agent UI, Ctrl-C/Z, UTF-8/IME, mouse reporting and bracketed paste. Confirm foreground job termination and shell env. |
| M4: distribution | Independent app bundle, menu and optional login item, local build/package script, ad hoc local signing and verification (not notarization), optional Homebrew cask. | Fresh install and update preserve preferences, separate dev profile, no Dock/focus regressions, document macOS Gatekeeper status honestly. |

## 7. Performance targets (not measured claims)

On the user's Apple Silicon Mac, establish baseline bterm and iTerm under identical geometry/font/config. Targets: warm hotkey-to-visible/focused terminal p95 <100 ms (animation can finish later); cold launch first frame <300 ms excluding shell startup; key-to-echo-present p95 <= one to two display refresh intervals when idle, <50 ms under heavy output; smooth 60 Hz and on 120 Hz displays frame rate limited by actual demand; hidden/idle <0.5% average app CPU over 60s with no output and no continuous 16 ms UI timer. Record RSS per idle app/tab and after large scrollback, cap global total, compare 1/10/30 sessions. Track parser throughput, PTY write-to-read, first presentation, dropped frames and GPU/CPU separately. A live-output stress fixture must stay responsive while switching tabs and resizing. Profile warm/cold, glass on/off. No untested performance promise or synthetic benchmark used as proof of user-visible responsiveness.

Borrow Surffish's deferred first paint, revision-gated scene updates, wake-on-event/adaptive idle and debounced non-main-thread writes. Fix excessive hidden timer work, repeated glass setup, and dirty-row/render churn before expanding scope. Avoid frequent CI runs; local check/test plus real Mac smoke gates, CI only for agreed release checks.

## 8. Agent handoff

Implement M0 first from the verified pinned source. Use a disposable config, not the owner's existing iTerm, bterm or shell files. Report what works in the visible Mac test and what remains unsupported. Then create the new repo skeleton and implement M1 once baseline passes. Keep core changes in the smallest upstream-compatible patch, and propose upstream fixes if the Blood host needs extended glass or panel APIs. Do not replace the owner's default terminal or uninstall iTerm until the user accepts the daily-driver tests.

### Primary references (reviewed 28 Dec)

- [Blood 0.0.25 bterm](https://github.com/anomalyco/blood/blob/v0.0.25/apps/bterm/README.md) and [Quick Terminal source](https://github.com/anomalyco/blood/blob/dev/apps/bterm/main.blood), [config](https://github.com/anomalyco/blood/blob/dev/apps/bterm/config.blood), [chrome](https://github.com/anomalyco/blood/blob/dev/apps/bterm/chrome.blood).
- [Blood VT](https://github.com/anomalyco/blood/blob/v0.0.25/pkg/vt/README.md), [terminal widget](https://github.com/anomalyco/blood/blob/v0.0.25/pkg/ui/terminal/README.md), [native UI](https://github.com/anomalyco/blood/blob/dev/pkg/ui/README.md).
- [Surffish FishKit guide](https://github.com/PylotLight/Surffish/blob/main/poc/fishkit/FISH_APPS_GUIDE.md).
- [Ichor repo](https://github.com/Neky777/ichor), [standalone macOS preview](https://github.com/Neky777/ichor/blob/main/docs/standalone.md), [replay](https://github.com/Neky777/ichor/blob/main/docs/replay.md), [viewport](https://github.com/Neky777/ichor/blob/main/docs/viewport.md).
- [AppKit NSVisualEffectView](https://developer.apple.com/documentation/AppKit/NSVisualEffectView) and [window collection behavior](https://developer.apple.com/documentation/appkit/nswindow/collectionbehavior-swift.struct).
