#!/usr/bin/env bash
# Run with separate configuration; do not touch existing Bterm/iTerm settings.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ ! -x "$root/out/terminal" ]]; then
    printf 'Run scripts/build.sh first.\n' >&2
    exit 1
fi
dir="${XDG_CONFIG_HOME:-$HOME/.config}/blood-quake-terminal"
mkdir -p "$dir"
cfg="$dir/config.toml"
if [[ ! -e "$cfg" ]]; then
    (set -o noclobber; cat "$root/config/config.toml" > "$cfg")
fi
exec "$root/out/terminal" --config "$cfg" "$@"
