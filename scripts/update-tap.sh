#!/usr/bin/env bash
# Point the shared Homebrew tap (PylotLight/homebrew-tap, tapped as
# pylotlight/tap) at a freshly published release zip: render Casks/dropfish.rb
# from this repo's template, commit it there as "dropfish X.Y.Z", and push.
#
#   scripts/update-tap.sh --version X.Y.Z --sha256-arm64 HEX \
#       [--tap-dir DIR] [--remote URL] [--dry-run]
#
# The release workflow passes HOMEBREW_TAP_TOKEN (a repo secret scoped to the
# tap repo). Without a token or --tap-dir/--remote it prints what it would do
# and exits non-zero, so a live release never silently leaves the tap stale.
# --tap-dir uses an existing checkout (pushing to its own origin) and --remote
# overrides the clone URL (used by tests against a local bare repo).
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tap_repo="PylotLight/homebrew-tap"

usage() {
    cat <<'EOF'
Usage: scripts/update-tap.sh --version X.Y.Z --sha256-arm64 HEX [--tap-dir DIR] [--remote URL] [--dry-run]

Environment:
  HOMEBREW_TAP_TOKEN  token with Contents: Read and write on PylotLight/homebrew-tap
EOF
}

version=""
sha=""
tap_dir=""
remote=""
dry_run=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version) version="${2:-}"; shift 2 ;;
        --version=*) version="${1#*=}"; shift ;;
        --sha256-arm64) sha="${2:-}"; shift 2 ;;
        --sha256-arm64=*) sha="${1#*=}"; shift ;;
        --tap-dir) tap_dir="${2:-}"; shift 2 ;;
        --tap-dir=*) tap_dir="${1#*=}"; shift ;;
        --remote) remote="${2:-}"; shift 2 ;;
        --remote=*) remote="${1#*=}"; shift ;;
        --dry-run) dry_run=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'error: unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done

cask="$(bash "$root/scripts/render-cask.sh" --version "$version" --sha256-arm64 "$sha")"

if [[ "$dry_run" == true ]]; then
    printf '[update-tap] dry run: would set cask dropfish %s sha256 %s in %s\n' "$version" "$sha" "$tap_repo"
    exit 0
fi

token="${HOMEBREW_TAP_TOKEN:-}"
if [[ -z "$tap_dir" && -z "$remote" && -z "$token" ]]; then
    printf '[update-tap] error: HOMEBREW_TAP_TOKEN is not set.\n' >&2
    printf '  Add a repository secret HOMEBREW_TAP_TOKEN with Contents: Read and write on %s,\n' "$tap_repo" >&2
    printf '  or pass --tap-dir DIR (an existing tap checkout) or --remote URL.\n' >&2
    exit 1
fi

work_dir=""
cleanup() {
    if [[ -n "$work_dir" ]]; then rm -rf "$work_dir"; fi
}
trap cleanup EXIT

if [[ -z "$tap_dir" ]]; then
    work_dir="$(mktemp -d)"
    tap_dir="$work_dir/tap"
    url="${remote:-https://x-access-token:${token}@github.com/${tap_repo}.git}"
    git clone -q --depth 1 "$url" "$tap_dir"
elif [[ ! -d "$tap_dir/.git" ]]; then
    printf '[update-tap] error: --tap-dir %s is not a git checkout\n' "$tap_dir" >&2
    exit 1
fi

mkdir -p "$tap_dir/Casks"
printf '%s\n' "$cask" > "$tap_dir/Casks/dropfish.rb"
git -C "$tap_dir" add Casks/dropfish.rb
if [[ -z "$(git -C "$tap_dir" status --porcelain -- Casks/dropfish.rb)" ]]; then
    printf '[update-tap] tap already at dropfish %s\n' "$version"
    exit 0
fi
git -C "$tap_dir" -c user.name=dropfish-release -c user.email=release@users.noreply.github.com \
    commit -q -m "dropfish ${version}"
git -C "$tap_dir" push -q origin HEAD:refs/heads/main
printf '[update-tap] tap updated: dropfish %s (%s)\n' "$version" "$sha"
