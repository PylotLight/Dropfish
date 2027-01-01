#!/usr/bin/env bash
# Fetch the Blood packages pinned in package.lock. Dropfish is a standalone Blood
# package; there is no upstream checkout or patch stack to prepare.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
compiler="$(command -v "${BLOOD_BIN:-blood}")" || {
    printf 'Install Blood v0.0.30 or set BLOOD_BIN to its executable.\n' >&2
    exit 1
}
if [[ "$compiler" != /* ]]; then compiler="$(cd "$(dirname "$compiler")" && pwd)/$(basename "$compiler")"; fi
cd "$root"
if ! "$compiler" pkg fetch --offline >/dev/null 2>&1; then
    "$compiler" pkg fetch
fi
printf 'Fetched locked Blood packages for Dropfish.\n'
