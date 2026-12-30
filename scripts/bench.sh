#!/usr/bin/env bash
# Performance measurements for Dropfish: PTY key-to-echo latency and large-paste
# throughput run headless by default. Live app measurements (cold start to first
# window, idle CPU) launch Dropfish and are opt-in only with --live-app.
#
# Usage: ./scripts/bench.sh [--json] [--check] [--key-iters N] [--paste-bytes N]
#                           [--cold-runs N] [--idle-seconds N] [--app PATH]
#                           [--live-app | --no-live-app]
# Live probes require --live-app, refuse while another Dropfish instance is running,
# and run with an isolated temporary HOME/config/TMPDIR.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
    printf 'Dropfish benchmarks target Apple Silicon macOS.\n' >&2
    exit 1
fi
compiler="$(command -v "${BLOOD_BIN:-blood}")" || {
    printf 'Install Blood v0.0.28 or set BLOOD_BIN to its executable.\n' >&2
    exit 1
}
if [[ "$compiler" != /* ]]; then compiler="$(cd "$(dirname "$compiler")" && pwd)/$(basename "$compiler")"; fi

json=false
check=false
key_iters=100
paste_bytes=1048576
cold_runs=5
idle_seconds=30
app_bin=""
live_app=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --json) json=true ;;
        --check) check=true ;;
        --key-iters) key_iters="${2:?}"; shift ;;
        --paste-bytes) paste_bytes="${2:?}"; shift ;;
        --cold-runs) cold_runs="${2:?}"; shift ;;
        --idle-seconds) idle_seconds="${2:?}"; shift ;;
        --app) app_bin="${2:?}"; shift ;;
        --live-app) live_app=true ;;
        --no-live-app) live_app=false ;;
        -h|--help)
            sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            printf 'Unknown argument: %s\n' "$1" >&2
            exit 2
            ;;
    esac
    shift
done

"$root/scripts/bootstrap.sh" >&2
mkdir -p "$root/out"
cd "$root"
"$compiler" build --dev bench.bterm.main -o "$root/out/bterm-bench" >&2

bench_json="$("$root/out/bterm-bench" --json --key-iters "$key_iters" --paste-bytes "$paste_bytes")"
if [[ "$live_app" == true ]]; then
    "$root/scripts/live-guard.sh" --allow-live
    export DROPFISH_LIVE_TESTS=1
    if [[ -z "$app_bin" ]]; then
        app_bin="$root/out/Dropfish.app/Contents/MacOS/Dropfish"
        if [[ ! -x "$app_bin" ]]; then
            "$root/scripts/build.sh" >&2
        fi
    fi
    if [[ ! -x "$app_bin" ]]; then
        printf 'Dropfish binary not found: %s\n' "$app_bin" >&2
        exit 1
    fi

    measure="$root/out/measure"
    if [[ ! -x "$measure" || "$root/scripts/bench/measure.swift" -nt "$measure" ]]; then
        /usr/bin/swiftc -O "$root/scripts/bench/measure.swift" -o "$measure"
    fi

    tmp="$(mktemp -d "${TMPDIR:-/tmp}/dropfish-bench.XXXXXX")"
    trap 'rm -rf "$tmp"' EXIT
    cfg="$tmp/config.toml"

    cold_json="$("$measure" coldstart "$app_bin" "$cfg" "$cold_runs")"
    idle_json="$("$measure" idle "$app_bin" "$cfg" "$idle_seconds")"
else
    cold_json='{"cold_start_ms":[],"cold_start_ms_median":0,"runs":0,"skipped":true,"skip_reason":"live app probes disabled; pass --live-app"}'
    idle_json='{"idle_cpu_percent":0,"idle_cpu_seconds":0,"seconds":0,"covered":false,"skipped":true,"skip_reason":"live app probes disabled; pass --live-app"}'
fi

if [[ "$json" == true ]]; then
    if command -v jq >/dev/null 2>&1; then
        jq -n --argjson bench "$bench_json" --argjson cold "$cold_json" --argjson idle "$idle_json" \
            '{bench: $bench, cold_start: $cold, idle: $idle}'
    else
        printf '{"bench":%s,"cold_start":%s,"idle":%s}\n' "$bench_json" "$cold_json" "$idle_json"
    fi
else
    printf 'bench: %s\n' "$bench_json"
    printf 'cold_start: %s\n' "$cold_json"
    printf 'idle: %s\n' "$idle_json"
fi

if [[ "$check" == true ]]; then
    command -v jq >/dev/null 2>&1 || {
        printf 'bench --check requires jq\n' >&2
        exit 1
    }
    key_us="$(jq -r '.key_to_echo_us_median' <<<"$bench_json")"
    paste_rate="$(jq -r '.paste_mb_per_s' <<<"$bench_json")"
    cold_ms="$(jq -r '.cold_start_ms_median' <<<"$cold_json")"
    idle_pct="$(jq -r '.idle_cpu_percent' <<<"$idle_json")"
    cold_skipped="$(jq -r '.skipped // false' <<<"$cold_json")"
    idle_skipped="$(jq -r '.skipped // false' <<<"$idle_json")"
    cold_reason="$(jq -r '.skip_reason // "skipped"' <<<"$cold_json")"
    idle_reason="$(jq -r '.skip_reason // "skipped"' <<<"$idle_json")"
    awk -v v="$key_us" 'BEGIN { exit !(v <= 5000.0) }' || {
        printf 'bench check failed: key-to-echo median %s us > 5000 us\n' "$key_us" >&2
        exit 1
    }
    awk -v v="$paste_rate" 'BEGIN { exit !(v >= 1.0) }' || {
        printf 'bench check failed: paste throughput %s MB/s < 1 MB/s\n' "$paste_rate" >&2
        exit 1
    }
    if [[ "$cold_skipped" == true ]]; then
        printf 'bench check: cold start skipped (%s)\n' "$cold_reason" >&2
    else
        awk -v v="$cold_ms" 'BEGIN { exit !(v <= 5000.0) }' || {
            printf 'bench check failed: cold start median %s ms > 5000 ms\n' "$cold_ms" >&2
            exit 1
        }
    fi
    if [[ "$idle_skipped" == true ]]; then
        printf 'bench check: idle CPU skipped (%s)\n' "$idle_reason" >&2
    else
        awk -v v="$idle_pct" 'BEGIN { exit !(v <= 25.0) }' || {
            printf 'bench check failed: idle CPU %s%% > 25%%\n' "$idle_pct" >&2
            exit 1
        }
    fi
    printf 'bench check passed\n' >&2
fi
