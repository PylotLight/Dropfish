#!/usr/bin/env bash
# Build Dropfish.app, package Dropfish-<version>-mac-arm64.zip, publish a GitHub
# Release, and update the Homebrew tap cask. Used by .github/workflows/release.yml
# and runnable locally. Dev builds (scripts/build.sh) stay local and separate.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

usage() {
    cat <<'EOF'
Usage: scripts/release.sh --version X.Y.Z|patch|minor|major [--dry-run]

  --version   Release version. X.Y.Z (optionally -prerelease) is used as-is;
              patch/minor/major bumps the latest v* tag (or config/Info.plist
              version when no tags exist yet).
  --dry-run   Build, package, sign, render the cask, and print what would be
              published. Creates no GitHub Release and does not push the tap.

Environment:
  BLOOD_BIN            Blood 0.0.28 executable (default: scripts/install-blood.sh)
  SIGN_IDENTITY        codesign identity; when unset the app is ad-hoc signed
  GH_TOKEN/GITHUB_TOKEN token for gh release create (live runs only)
  HOMEBREW_TAP_TOKEN   token with write access to PylotLight/homebrew-tap (live runs only)
EOF
}

version=""
dry_run=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --version) version="${2:-}"; shift 2 ;;
        --version=*) version="${1#*=}"; shift ;;
        --dry-run) dry_run=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'error: unknown argument: %s\n' "$1" >&2; usage >&2; exit 2 ;;
    esac
done

latest_tag_version() {
    git ls-remote --tags --refs origin 'v*' 2>/dev/null \
        | sed -E 's#.*refs/tags/v##' \
        | grep -E '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$' \
        | sort -V | tail -n 1 || true
}

current_version() {
    local tag
    tag="$(latest_tag_version)"
    if [[ -n "$tag" ]]; then
        printf '%s\n' "$tag"
    else
        /usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$root/config/Info.plist"
    fi
}

bump_version() {
    local base="$1" part="$2" major minor patch
    IFS=. read -r major minor patch <<<"$base"
    case "$part" in
        major) major=$((major + 1)); minor=0; patch=0 ;;
        minor) minor=$((minor + 1)); patch=0 ;;
        patch) patch=$((patch + 1)) ;;
    esac
    printf '%s.%s.%s\n' "$major" "$minor" "$patch"
}

case "$version" in
    patch|minor|major) version="$(bump_version "$(current_version)" "$version")" ;;
esac
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
    printf 'error: --version must be X.Y.Z (or X.Y.Z-prerelease) or patch|minor|major, got %q\n' "$version" >&2
    exit 1
fi

if [[ -z "${BLOOD_BIN:-}" ]]; then
    BLOOD_BIN="$(bash "$root/scripts/install-blood.sh")"
fi
export BLOOD_BIN

printf '==> Building Dropfish %s\n' "$version"
"$root/scripts/build.sh"

app="$root/out/Dropfish.app"
plist="$app/Contents/Info.plist"
build_version="${version%%-*}"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString ${version}" "$plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${build_version}" "$plist"

identity="${SIGN_IDENTITY:-}"
if [[ -z "$identity" ]] && security find-identity -v -p codesigning 2>/dev/null | grep -F "Fish Apps Release Signing" >/dev/null; then
    identity="Fish Apps Release Signing"
fi
if [[ -n "$identity" ]]; then
    printf '==> Signing with %s\n' "$identity"
    codesign --force --sign "$identity" "$app/Contents/MacOS/Dropfish"
    codesign --force --sign "$identity" "$app"
else
    printf '==> Ad-hoc signing (no SIGN_IDENTITY / CSC_LINK)\n'
    codesign --force --sign - "$app/Contents/MacOS/Dropfish"
    codesign --force --sign - "$app"
fi
codesign --verify --deep --strict "$app"

mkdir -p "$root/release/Casks"
zip="$root/release/Dropfish-${version}-mac-arm64.zip"
rm -f "$zip"
ditto -c -k --keepParent "$app" "$zip"
sha="$(shasum -a 256 "$zip" | awk '{ print $1 }')"
printf '%s  %s\n' "$sha" "$(basename "$zip")" > "$zip.sha256"
bash "$root/scripts/render-cask.sh" --version "$version" --sha256-arm64 "$sha" --out "$root/release/Casks/dropfish.rb"

cat > "$root/release/release-info.txt" <<EOF
version=${version}
tag=v${version}
asset=$(basename "$zip")
sha256=${sha}
dry_run=${dry_run}
EOF

printf '==> Packaged %s\n' "$zip"
printf '    sha256 %s\n' "$sha"

if [[ "$dry_run" == true ]]; then
    bash "$root/scripts/update-tap.sh" --version "$version" --sha256-arm64 "$sha" --dry-run
    printf '==> Dry run: skipped GitHub Release and tap push\n'
    exit 0
fi

if ! command -v gh >/dev/null 2>&1; then
    printf 'error: gh CLI is required to publish a release\n' >&2
    exit 1
fi
tag="v${version}"
if gh release view "$tag" >/dev/null 2>&1; then
    printf '==> Release %s already exists; uploading asset\n' "$tag"
    gh release upload "$tag" "$zip" --clobber
else
    printf '==> Creating GitHub Release %s\n' "$tag"
    gh release create "$tag" "$zip" \
        --target "$(git rev-parse HEAD)" \
        --title "Dropfish ${version}" \
        --notes "Dropfish ${version} for macOS 26 or later on Apple silicon.

Install with Homebrew:

    brew tap PylotLight/tap
    brew install dropfish

Or download \`$(basename "$zip")\` below. The app is not notarized; if macOS reports it is damaged, run \`xattr -cr ~/Applications/Dropfish.app\`.

SHA-256: \`${sha}\`"
fi

bash "$root/scripts/update-tap.sh" --version "$version" --sha256-arm64 "$sha"
printf '==> Released Dropfish %s\n' "$version"
