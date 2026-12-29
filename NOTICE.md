# Upstream attribution

Dropfish's app sources in `src/` are derived from Bterm in
[anomalyco/blood](https://github.com/anomalyco/blood/tree/v0.0.25/apps/bterm)
at the commit in `upstream.lock` (Blood v0.0.25, MIT licensed, copyright (c)
2026 Anomaly; see `licenses/Blood-MIT.txt`). Dropfish's UI host packages come
from [PylotLight/blood-ui](https://github.com/PylotLight/blood-ui), a fork of
Blood v0.0.25's `pkg/` closure with Dropfish's `pkg/ui` changes committed on
top; `package.lock` pins the exact commit and package hashes. Preserve any
additional notices of redistributed dependencies.

Dropfish itself is MIT licensed, copyright (c) 2026 PylotLight / Lochy; see
`LICENSE`. This archive is a starter for Lochy's independent project, Dropfish.
It is not an official Blood release. No Ichor source is included.

## Hemopty

Session persistence and undo-close-tab ideas, the `OSC 9;4` progress-line
presentation, and the command-finish notification threshold/mode design are
adapted from [nathbns/hemopty](https://github.com/nathbns/hemopty), an MIT
licensed Blood terminal built from the same Bterm lineage (MIT License,
copyright (c) 2026 nathbns). No Hemopty source files are vendored; the
following Dropfish files implement ideas or conventions inspired by Hemopty's
`app/more.blood`, `app/config.blood`, `app/options.blood`, `app/events.blood`,
`app/keys.blood`, and `app/chrome.blood`:

- `src/session.blood` and `src/session_tests.blood`: the `session.toml`
  save/restore model (windows, tabs, split tree, active selection and pane
  working directories) and the restore-on-launch flow.
- `src/main.blood`: saving the session on quit and on changes, restoring
  tabs/splits/cwds without stale processes, parking closed tabs for a timed
  undo (`Cmd+Z`), clearing progress when a command finishes, and
  `notify_on_command_finish` (`unfocused`/`always`/`never`) plus
  `notify_on_command_finish_after` seconds.
- `src/config.blood` and `src/config_io.blood`: the `window_save_state`,
  `undo_timeout`, `progress_style`, `notify_on_command_finish`, and
  `notify_on_command_finish_after` settings and their defaults.
- `src/chrome.blood`: the thin per-pane `OSC 9;4` progress line with
  indeterminate animation, and the settings controls for the options above.
- `src/keymap.blood` and `src/cli_cmds.blood`: the `undo` action bound to
  `Cmd+Z` and `Cmd+Shift+T`.

## PylotLight/blood-ui fork

`PylotLight/blood-ui` carries Blood's MIT `LICENSE` (copyright (c) 2026
Anomaly) at its root and a `NOTICE.md` attributing the `pkg/` packages to
`anomalyco/blood` v0.0.25 (commit
`427981f4d5a53da52eaa1f70b75170bd23c2de46`) plus Dropfish's `pkg/ui` changes.
