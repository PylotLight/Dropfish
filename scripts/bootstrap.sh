#!/usr/bin/env bash
# Prepare an isolated checkout of the exact upstream revision plus our patches.
# Reuses .cache/blood across runs when the patch stack fingerprint matches;
# resets and re-applies from clean when upstream.lock or any patch changes.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../upstream.lock
source "$root/upstream.lock"
src="$root/.cache/blood"
fingerprint_file="$src/.dropfish-patch-fingerprint"
mkdir -p "$root/.cache"

patch_fingerprint() {
    {
        printf '%s\n' "$BLOOD_REPO" "$BLOOD_TAG" "$BLOOD_COMMIT"
        for patch in "$root"/patches/*.patch; do
            printf '%s\n' "$(basename "$patch")"
            cat "$patch"
        done
    } | shasum -a 256 | awk '{ print $1 }'
}

if [[ ! -d "$src/.git" ]]; then
    if [[ -e "$src" ]]; then
        printf 'Refusing to overwrite non-checkout: %s\n' "$src" >&2
        exit 1
    fi
    git clone --depth 1 --single-branch --branch "$BLOOD_TAG" "$BLOOD_REPO" "$src"
fi
actual="$(git -C "$src" rev-parse HEAD)"
if [[ "$actual" != "$BLOOD_COMMIT" ]]; then
    printf 'Expected Blood %s, got %s. Move or inspect %s manually.\n' "$BLOOD_COMMIT" "$actual" "$src" >&2
    exit 1
fi

want="$(patch_fingerprint)"
have=""
if [[ -f "$fingerprint_file" ]]; then
    have="$(<"$fingerprint_file")"
fi
patches=("$root"/patches/*.patch)

if [[ "$have" == "$want" ]]; then
    for patch in "${patches[@]}"; do
        printf 'Already applied: %s\n' "$(basename "$patch")"
    done
else
    if [[ -n "$have" ]] || ! git -C "$src" diff --quiet || [[ -n "$(git -C "$src" status --porcelain)" ]]; then
        printf 'Patch stack changed; resetting %s and re-applying %d patches.\n' "$src" "${#patches[@]}"
        git -C "$src" checkout -- .
        git -C "$src" clean -fdq
    fi
    for patch in "${patches[@]}"; do
        git -C "$src" apply --check "$patch"
        git -C "$src" apply "$patch"
        printf 'Applied: %s\n' "$(basename "$patch")"
    done
    printf '%s\n' "$want" > "$fingerprint_file"
fi
git -C "$src" diff --check
printf 'Prepared %s (%s).\n' "$BLOOD_TAG" "$BLOOD_COMMIT"
