#!/usr/bin/env bash
# Deliberately uses upstream's documented build path, not guessed package APIs.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    printf 'Dropfish targets Apple Silicon macOS. Build on that host.\n' >&2
    exit 1
fi
compiler="$(command -v "${BLOOD_BIN:-blood}")" || {
    printf 'Install Blood v0.0.25 or set BLOOD_BIN to its executable.\n' >&2
    exit 1
}
if [[ "$compiler" != /* ]]; then compiler="$(cd "$(dirname "$compiler")" && pwd)/$(basename "$compiler")"; fi
"$root/scripts/bootstrap.sh"
mkdir -p "$root/out"
# Remove previous outputs first so a failed build can never leave a stale binary/app behind.
rm -f "$root/out/Dropfish"
rm -rf "$root/out/Dropfish.app"
cd "$root/.cache/blood"
"$compiler" build --dev bterm.main -o "$root/out/Dropfish"
app="$root/out/Dropfish.app"
mkdir -p "$app/Contents/MacOS"
cp "$root/out/Dropfish" "$app/Contents/MacOS/Dropfish"
cp "$root/config/Info.plist" "$app/Contents/Info.plist"
printf 'Built %s (sha256 %s)\n' "$root/out/Dropfish" "$(shasum -a 256 "$root/out/Dropfish" | awk '{ print $1 }')"
printf 'Packaged %s\n' "$app"
