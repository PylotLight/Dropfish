#!/usr/bin/env bash
# Prepare an isolated checkout of the exact upstream revision plus our patches.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../upstream.lock
source "$root/upstream.lock"
src="$root/.cache/blood"
mkdir -p "$root/.cache"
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
patches=("$root"/patches/*.patch)
last_patch="${patches[${#patches[@]}-1]}"
if git -C "$src" apply --reverse --check "$last_patch" 2>/dev/null; then
    for patch in "${patches[@]}"; do
        printf 'Already applied: %s\n' "$(basename "$patch")"
    done
else
    for patch in "${patches[@]}"; do
        if git -C "$src" apply --reverse --check "$patch" 2>/dev/null; then
            printf 'Already applied: %s\n' "$(basename "$patch")"
        else
            git -C "$src" apply --check "$patch"
            git -C "$src" apply "$patch"
            printf 'Applied: %s\n' "$(basename "$patch")"
        fi
    done
fi
git -C "$src" diff --check
printf 'Prepared %s (%s).\n' "$BLOOD_TAG" "$BLOOD_COMMIT"
