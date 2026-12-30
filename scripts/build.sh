#!/usr/bin/env bash
# Build Dropfish from the repo's Blood package and package Dropfish.app.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    printf 'Dropfish targets Apple Silicon macOS. Build on that host.\n' >&2
    exit 1
fi
compiler="$(command -v "${BLOOD_BIN:-blood}")" || {
    printf 'Install Blood v0.0.28 or set BLOOD_BIN to its executable.\n' >&2
    exit 1
}
if [[ "$compiler" != /* ]]; then compiler="$(cd "$(dirname "$compiler")" && pwd)/$(basename "$compiler")"; fi
"$root/scripts/bootstrap.sh"
mkdir -p "$root/out"
rm -rf "$root/out/Dropfish" "$root/out/Dropfish.app"
cd "$root"
"$compiler" build --dev dropfish.main -o "$root/out/Dropfish"
app="$root/out/Dropfish.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$root/out/Dropfish" "$app/Contents/MacOS/Dropfish"
cp "$root/config/Info.plist" "$app/Contents/Info.plist"
cp "$root/assets/icons/Dropfish.icns" "$app/Contents/Resources/Dropfish.icns"
identity="${SIGN_IDENTITY:-}"
if [[ -z "$identity" ]] && security find-identity -v -p codesigning 2>/dev/null | grep -F "Fish Apps Release Signing" >/dev/null; then
    identity="Fish Apps Release Signing"
fi
if [[ -n "$identity" ]]; then
    printf 'Signing with %s\n' "$identity"
    codesign --force --sign "$identity" "$app/Contents/MacOS/Dropfish"
    codesign --force --sign "$identity" "$app"
else
    printf 'Ad-hoc signing (no SIGN_IDENTITY / Fish Apps Release Signing identity)\n'
    codesign --force --sign - "$app/Contents/MacOS/Dropfish"
    codesign --force --sign - "$app"
fi
codesign --verify --deep --strict "$app"
printf 'Built %s\n' "$root/out/Dropfish"
printf 'Packaged %s\n' "$app"
printf 'Binary sha256: %s\n' "$(shasum -a 256 "$root/out/Dropfish" | awk '{ print $1 }')"
