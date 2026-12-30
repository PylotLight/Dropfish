#!/usr/bin/env bash
# Verify the test suite and default benchmark are headless: no live windows,
# no Dropfish app launch, no clipboard access from tests, and no writes to the
# real Dropfish config directory.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
compiler="$(command -v "${BLOOD_BIN:-blood}")" || {
    printf 'Install Blood v0.0.28 or set BLOOD_BIN to its executable.\n' >&2
    exit 1
}
if [[ "$compiler" != /* ]]; then compiler="$(cd "$(dirname "$compiler")" && pwd)/$(basename "$compiler")"; fi
cd "$root"

fail() { printf 'headless check failed: %s\n' "$*" >&2; exit 1; }

tmp="$(mktemp -d "${TMPDIR:-/tmp}/dropfish-headless-check.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

dropfish_pids() {
    { /usr/bin/pgrep -x Dropfish 2>/dev/null || true; } | sort -n -u
}

xdg_fingerprint() {
    local dir="$1"
    if [[ ! -d "$dir" ]]; then
        printf 'missing\n'
        return
    fi
    find "$dir" -type f -print 2>/dev/null | sort | while IFS= read -r f; do
        printf '%s=%s\n' "${f#$dir/}" "$(/usr/bin/shasum -a 256 "$f" 2>/dev/null | awk '{ print $1 }')"
    done
}

check_no_new_pids() {
    local before="$1"
    local after="$2"
    local label="$3"
    local added
    added="$(comm -13 "$before" "$after" || true)"
    if [[ -n "$added" ]]; then
        fail "$label launched a new Dropfish instance (pid $(printf '%s' "$added" | tr '\n' ' ' | sed 's/ $//'))"
    fi
}

# 1. Static audit: tests must not open live windows, launch processes/apps,
#    inject input, or touch the real clipboard/config.
static_patterns=(
    'ui\.Window\.(open|adopt)'
    'ui\.desktop\.Host\.Live'
    'ui\.desktop\.DesktopSys'
    'LocalSession\.spawn'
    'std\.sys\.Process\.(run|run_status)'
    '\.clipboard_(write|read)\('
    'Dropfish\.app|out/Dropfish'
    'CGEvent|NSPasteboard|NSWorkspace|osascript'
    'bt_run_app|dm_run\('
    '(/Users/[^"'\'' `]*|\$HOME|\$\{HOME\}|~)/\.config/dropfish'
)
for pattern in "${static_patterns[@]}"; do
    hits="$(grep -En -- "$pattern" src/*_tests.blood || true)"
    if [[ -n "$hits" ]]; then
        printf '%s\n' "$hits" >&2
        fail "test sources match live/headless-unsafe pattern: $pattern"
    fi
done

# 2. Benchmark tooling must never pass --cmd (the default shell is fish).
if grep -q -- '--cmd' "$root/scripts/bench.sh"; then
    fail "scripts/bench.sh must not pass --cmd"
fi
if grep -Eq 'arguments[[:space:]]*=[[:space:]]*\[[^]]*"--cmd"' "$root/scripts/bench/measure.swift"; then
    fail "scripts/bench/measure.swift must not pass --cmd"
fi
grep -q 'DROPFISH_LIVE_TESTS' "$root/scripts/bench/measure.swift" || fail "measure.swift is missing the live opt-in guard"

# 3. Run the test suite with live opt-in unset and an isolated XDG config dir;
#    verify it did not create Dropfish config/state or launch the app.
mkdir -p "$tmp/xdg-tests"
xdg_fingerprint "$tmp/xdg-tests" > "$tmp/xdg-tests-before"
dropfish_pids > "$tmp/pids-tests-before"
env -u DROPFISH_LIVE_TESTS XDG_CONFIG_HOME="$tmp/xdg-tests" "$compiler" test
dropfish_pids > "$tmp/pids-tests-after"
xdg_fingerprint "$tmp/xdg-tests" > "$tmp/xdg-tests-after"
if ! diff -u "$tmp/xdg-tests-before" "$tmp/xdg-tests-after"; then
    fail "test suite wrote Dropfish config/state under XDG_CONFIG_HOME"
fi
check_no_new_pids "$tmp/pids-tests-before" "$tmp/pids-tests-after" "test suite"

# 4. Run the default benchmark (no --live-app) and verify it is headless.
mkdir -p "$tmp/xdg-bench"
xdg_fingerprint "$tmp/xdg-bench" > "$tmp/xdg-bench-before"
dropfish_pids > "$tmp/pids-bench-before"
if ! XDG_CONFIG_HOME="$tmp/xdg-bench" "$root/scripts/bench.sh" --json --check >"$tmp/bench.json" 2>"$tmp/bench.err"; then
    cat "$tmp/bench.err" >&2
    fail "default benchmark failed"
fi
cat "$tmp/bench.err" >&2
dropfish_pids > "$tmp/pids-bench-after"
xdg_fingerprint "$tmp/xdg-bench" > "$tmp/xdg-bench-after"
if ! diff -u "$tmp/xdg-bench-before" "$tmp/xdg-bench-after"; then
    fail "default benchmark wrote Dropfish config/state under XDG_CONFIG_HOME"
fi
check_no_new_pids "$tmp/pids-bench-before" "$tmp/pids-bench-after" "default benchmark"
command -v jq >/dev/null 2>&1 || fail "jq is required for the headless benchmark check"
cold_skipped="$(jq -r '.cold_start.skipped // false' "$tmp/bench.json")"
idle_skipped="$(jq -r '.idle.skipped // false' "$tmp/bench.json")"
[[ "$cold_skipped" == true ]] || fail "default benchmark ran the live cold-start probe"
[[ "$idle_skipped" == true ]] || fail "default benchmark ran the live idle probe"

# 5. Live guard checks: missing opt-in refuses, and a running Dropfish instance refuses.
if env -u DROPFISH_LIVE_TESTS "$root/scripts/live-guard.sh" >/dev/null 2>&1; then
    fail "live-guard allowed a live run without opt-in"
fi
if /usr/bin/pgrep -x Dropfish >/dev/null 2>&1; then
    if DROPFISH_LIVE_TESTS=1 "$root/scripts/live-guard.sh" --allow-live >/dev/null 2>&1; then
        fail "live-guard allowed a live run while Dropfish is running"
    fi
else
    bash -c 'exec -a Dropfish /bin/sleep 30' &
    fake_pid=$!
    cleanup_fake() { kill "$fake_pid" 2>/dev/null || true; wait "$fake_pid" 2>/dev/null || true; }
    trap 'cleanup_fake; rm -rf "$tmp"' EXIT
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        /usr/bin/pgrep -x Dropfish >/dev/null 2>&1 && break
        sleep 0.1
    done
    if DROPFISH_LIVE_TESTS=1 "$root/scripts/live-guard.sh" --allow-live >/dev/null 2>&1; then
        fail "live-guard allowed a live run while another Dropfish instance is running"
    fi
    cleanup_fake
    trap 'rm -rf "$tmp"' EXIT
    if ! DROPFISH_LIVE_TESTS=1 "$root/scripts/live-guard.sh" --allow-live >/dev/null 2>&1; then
        fail "live-guard refused despite opt-in and no running Dropfish instance"
    fi
fi

# 6. measure.swift guard: refuses missing opt-in and the real config path before launching.
/usr/bin/swiftc -O "$root/scripts/bench/measure.swift" -o "$tmp/measure"
mkdir -p "$tmp/measure-tmp"
if env -u DROPFISH_LIVE_TESTS "$tmp/measure" coldstart /bin/true "$tmp/measure-tmp/config.toml" 1 >/dev/null 2>"$tmp/measure-optin.err"; then
    fail "measure.swift allowed a live probe without opt-in"
fi
grep -q 'DROPFISH_LIVE_TESTS' "$tmp/measure-optin.err" || fail "measure.swift opt-in refusal message is unclear"
mkdir -p "$tmp/measure-home/.config/dropfish"
if DROPFISH_LIVE_TESTS=1 HOME="$tmp/measure-home" "$tmp/measure" coldstart /bin/true "$tmp/measure-home/.config/dropfish/config.toml" 1 >/dev/null 2>"$tmp/measure-config.err"; then
    fail "measure.swift allowed a live probe with the real config path"
fi
grep -q 'real Dropfish config' "$tmp/measure-config.err" || fail "measure.swift real-config refusal message is unclear"
if /usr/bin/pgrep -x Dropfish >/dev/null 2>&1; then
    if DROPFISH_LIVE_TESTS=1 HOME="$tmp/measure-home" "$tmp/measure" coldstart /bin/true "$tmp/measure-tmp/config.toml" 1 >/dev/null 2>"$tmp/measure-pid.err"; then
        fail "measure.swift allowed a live probe while another Dropfish instance is running"
    fi
    grep -q 'another Dropfish instance is running' "$tmp/measure-pid.err" || fail "measure.swift running-instance refusal message is unclear"
else
    bash -c 'exec -a Dropfish /bin/sleep 30' &
    fake_pid=$!
    cleanup_fake() { kill "$fake_pid" 2>/dev/null || true; wait "$fake_pid" 2>/dev/null || true; }
    trap 'cleanup_fake; rm -rf "$tmp"' EXIT
    for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        /usr/bin/pgrep -x Dropfish >/dev/null 2>&1 && break
        sleep 0.1
    done
    if DROPFISH_LIVE_TESTS=1 HOME="$tmp/measure-home" "$tmp/measure" coldstart /bin/true "$tmp/measure-tmp/config.toml" 1 >/dev/null 2>"$tmp/measure-pid.err"; then
        fail "measure.swift allowed a live probe while another Dropfish instance is running"
    fi
    grep -q 'another Dropfish instance is running' "$tmp/measure-pid.err" || fail "measure.swift running-instance refusal message is unclear"
    cleanup_fake
    trap 'rm -rf "$tmp"' EXIT
fi

printf 'headless check passed\n'
