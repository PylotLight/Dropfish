#!/usr/bin/env bash
# Run with separate configuration; do not touch existing Bterm/iTerm settings.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
bin="$root/out/Dropfish.app/Contents/MacOS/Dropfish"
if [[ ! -x "$bin" ]]; then
    bin="$root/out/Dropfish"
fi
if [[ ! -x "$bin" ]]; then
    printf 'Run scripts/build.sh first.\n' >&2
    exit 1
fi
dir="${XDG_CONFIG_HOME:-$HOME/.config}/dropfish"
mkdir -p "$dir"
cfg="$dir/config.toml"
if [[ ! -e "$cfg" ]]; then
    (set -o noclobber; cat "$root/config/config.toml" > "$cfg")
fi
exec "$bin" --config "$cfg" "$@"
