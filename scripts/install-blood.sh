#!/usr/bin/env bash
# Download, verify, and extract the pinned Blood 0.0.30 toolchain for macOS arm64.
# Prints the path to the blood executable on stdout.
set -euo pipefail

version="0.0.30"
archive="blood-${version}-macos-arm64.tar.gz"
base="https://github.com/anomalyco/blood/releases/download/v${version}"
dest="${BLOOD_TOOLCHAIN_DIR:-$HOME/.blood/toolchains/v${version}}"

if [[ -x "$dest/blood" && -f "$dest/.archive-sha256" ]]; then
    printf '%s\n' "$dest/blood"
    exit 0
fi

if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    printf 'error: Blood %s toolchain is only installed for Apple Silicon macOS.\n' "$version" >&2
    exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

curl -fsSL -o "$tmp/$archive" "$base/$archive"
curl -fsSL -o "$tmp/SHA256SUMS.txt" "$base/SHA256SUMS.txt"
expected="$(awk -v file="$archive" '$2 == file { print $1 }' "$tmp/SHA256SUMS.txt")"
if [[ -z "$expected" ]]; then
    printf 'error: %s is not listed in SHA256SUMS.txt\n' "$archive" >&2
    exit 1
fi
actual="$(shasum -a 256 "$tmp/$archive" | awk '{ print $1 }')"
if [[ "$actual" != "$expected" ]]; then
    printf 'error: SHA-256 mismatch for %s (expected %s, got %s)\n' "$archive" "$expected" "$actual" >&2
    exit 1
fi

mkdir -p "$dest"
tar -xzf "$tmp/$archive" -C "$dest"
printf '%s\n' "$actual" > "$dest/.archive-sha256"
printf '%s\n' "$dest/blood"
