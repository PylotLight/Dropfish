#!/usr/bin/env bash
# Shared guard for live Dropfish tests/benchmarks that launch the real app.
# Refuses unless explicitly opted in and no other Dropfish instance is running.
#
# Usage: scripts/live-guard.sh [--allow-live] [--app PATH]
#   --allow-live   Treat an explicit CLI opt-in (e.g. bench.sh --live-app) as opt-in.
#   --app PATH     Informational: binary that will be launched.
# Exit codes: 0 allowed, 2 opt-in missing, 3 another Dropfish instance is running.
set -euo pipefail

allow_live=false
app_path=""
while [[ $# -gt 0 ]]; do
    case "$1" in
        --allow-live) allow_live=true ;;
        --app) app_path="${2:?missing value for --app}"; shift ;;
        -h|--help)
            sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            printf 'live-guard: unknown argument: %s\n' "$1" >&2
            exit 64
            ;;
    esac
    shift
done

if [[ "${DROPFISH_LIVE_TESTS:-}" != "1" && "$allow_live" != true ]]; then
    printf 'Refusing live Dropfish run: opt-in missing.\n' >&2
    printf '  Set DROPFISH_LIVE_TESTS=1 (or pass --live-app to scripts/bench.sh).\n' >&2
    printf '  Normal tests and benchmarks are headless and need no opt-in.\n' >&2
    exit 2
fi

# Any running Dropfish process is another instance: live probes launch their own.
pids="$({ /usr/bin/pgrep -x Dropfish 2>/dev/null || true; } | sort -n -u)"
if [[ -n "$pids" ]]; then
    printf 'Refusing live Dropfish run: another Dropfish instance is running (pid %s).\n' "$(printf '%s' "$pids" | tr '\n' ' ' | sed 's/ $//')" >&2
    printf '  Quit Dropfish first; live probes must never attach to or disturb a running instance.\n' >&2
    exit 3
fi

if [[ -n "$app_path" ]]; then
    printf 'live-guard: allowed (opt-in present, no other Dropfish instance); target %s\n' "$app_path" >&2
fi
exit 0
