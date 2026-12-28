#!/usr/bin/env bash
# Render the Homebrew cask for a published zip from Casks/dropfish.rb.tmpl.
# Without --out, prints the rendered cask to stdout.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
template="$root/Casks/dropfish.rb.tmpl"

usage() {
    cat <<'EOF'
Usage: scripts/render-cask.sh --version X.Y.Z --sha256-arm64 HEX [--out PATH]
The ARM64 SHA-256 must be for the published zip asset.
Without --out, prints the rendered cask to stdout.
EOF
}

version=""
sha=""
out=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version) version="${2:-}"; shift 2 ;;
        --version=*) version="${1#*=}"; shift ;;
        --sha256-arm64) sha="${2:-}"; shift 2 ;;
        --sha256-arm64=*) sha="${1#*=}"; shift ;;
        --out) out="${2:-}"; shift 2 ;;
        --out=*) out="${1#*=}"; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'error: unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done

if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
    printf 'error: --version is required and must be semver, got %q\n' "$version" >&2
    exit 1
fi
if [[ ! "$sha" =~ ^[0-9a-f]{64}$ ]]; then
    printf 'error: --sha256-arm64 must be a lowercase 64-character SHA-256 hex digest, got %q\n' "$sha" >&2
    exit 1
fi

cask="$(<"$template")"
cask="${cask//'{{VERSION}}'/$version}"
cask="${cask//'{{SHA256_ARM64}}'/$sha}"
if [[ "$cask" == *'{{'* ]]; then
    printf 'error: template still has unfilled placeholders\n' >&2
    exit 1
fi

if [[ -n "$out" ]]; then
    mkdir -p "$(dirname "$out")"
    printf '%s\n' "$cask" > "$out"
    printf 'render-cask: wrote %s\n' "$out" >&2
else
    printf '%s\n' "$cask"
fi
