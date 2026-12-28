#!/usr/bin/env bash
# Deliberately uses upstream's documented build path, not guessed package APIs.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    printf 'The starter targets Apple Silicon macOS. Build on that host.\n' >&2
    exit 1
fi
compiler="$(command -v "${BLOOD_BIN:-blood}")" || {
    printf 'Install Blood v0.0.25 or set BLOOD_BIN to its executable.\n' >&2
    exit 1
}
if [[ "$compiler" != /* ]]; then compiler="$(cd "$(dirname "$compiler")" && pwd)/$(basename "$compiler")"; fi
"$root/scripts/bootstrap.sh"
mkdir -p "$root/out"
cd "$root/.cache/blood"
"$compiler" build --dev bterm.main -o "$root/out/terminal"
printf 'Built %s\n' "$root/out/terminal"
