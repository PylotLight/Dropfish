# Blood-native drop-down terminal

Working repository skeleton: name and bundle ID TBD. macOS 26+ Apple Silicon first.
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

This clones the pinned source locally, applies one small Blood geometry patch, and
builds the actual upstream native terminal, not a mock UI. The launcher seeds
an isolated config with glass enabled, opacity 0.85 and Control+` hotkey.
While the process is running, toggle the Quick Terminal from another app.
The patched quick window is 96% of the pointer display's visible width and
70% of its visible height. Normal windows remain unchanged.

To adjust the shortcut or opacity, edit
`~/.config/blood-quake-terminal/config.toml` (or the XDG equivalent).
Existing iTerm/Bterm configuration is untouched. If Control+` is taken,
try `opt+space` or `cmd+shift+grave`. To run a static showcase:
`./scripts/run.sh --demo`.

## Structure

```
upstream.lock                  # exact Blood release/commit
patches/0001-wide-quick-terminal.patch
config/config.toml             # first-run defaults
scripts/bootstrap.sh           # reproducible source checkout and patch application
scripts/build.sh               # documented upstream compilation
scripts/run.sh                 # safe isolated config and launch
docs/DESIGN.md                 # product spec and prior engine research
docs/WORKING_MAP.md            # source map + implementation sequence
docs/ACCEPTANCE.md             # first real Mac test checklist
licenses/Blood-MIT.txt
NOTICE.md
```

The generated `.cache/blood` and `out` are not part of the Git repository.
Start with a thin patch stack, then decide whether to extract app code into
a dedicated Blood workspace after validating packaging and dependency APIs.
Do not fork `pkg/vt`, `pkg/pty` or the renderer merely for styling.

## Status

Source tag and commit checked; the geometry patch applies to the exact released
source. Shell scripts pass syntax checks; configuration is valid TOML.
No Mac or Blood compiler was available to build or run this archive. Treat the
first Mac build, global hotkey, live shell, focus restoration, and glass checks
as M0 gates. The vertical sidebar, animations, resident menu bar, settings
extensions and app packaging are planned work, not implemented features.

Do not add CI or replace iTerm until the actual first slice is verified.
