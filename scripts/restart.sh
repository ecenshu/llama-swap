#!/bin/sh
# Restart the llama-swap NSSM service and wait for /health.
# Usage: ./scripts/restart.sh [--service NAME] [--nssm PATH]
#        [--health-url URL] [--wait SECONDS] [--no-health-check]
# Env: LLAMA_SWAP_SERVICE, NSSM, LLAMA_SWAP_HEALTH_URL
# Run from an elevated (Administrator) terminal: stopping a LocalSystem
# service requires admin rights.
set -eu

SERVICE=${LLAMA_SWAP_SERVICE:-llama-swap}
HEALTH_URL=${LLAMA_SWAP_HEALTH_URL:-http://192.168.1.145:6614/health}
WAIT=${LLAMA_SWAP_WAIT:-30}
CHECK_HEALTH=1
NSSM=${NSSM:-}

while [ $# -gt 0 ]; do
    case "$1" in
        --service) [ $# -ge 2 ] || exit 2; SERVICE=$2; shift 2 ;;
        --nssm) [ $# -ge 2 ] || exit 2; NSSM=$2; shift 2 ;;
        --health-url) [ $# -ge 2 ] || exit 2; HEALTH_URL=$2; shift 2 ;;
        --wait) [ $# -ge 2 ] || exit 2; WAIT=$2; shift 2 ;;
        --no-health-check) CHECK_HEALTH=0; shift ;;
        -h|--help)
            cat >&2 <<EOF
Usage: $0 [--service NAME] [--nssm PATH] [--health-url URL]
          [--wait SECONDS] [--no-health-check]
Defaults: service $SERVICE, health $HEALTH_URL, wait ${WAIT}s
EOF
            exit 2 ;;
        *) echo "unknown argument: $1" >&2; exit 2 ;;
    esac
done

if [ -z "$NSSM" ]; then
    if command -v nssm >/dev/null 2>&1; then
        NSSM=nssm
    else
        case "$(uname -s)" in
            MINGW*|CYGWIN*) NSSM=/c/portapps/nssm/nssm.exe ;;
            *) NSSM=nssm ;;
        esac
    fi
fi
[ -x "$NSSM" ] || command -v "$NSSM" >/dev/null 2>&1 \
    || { echo "nssm not found: $NSSM (install it or set NSSM/--nssm)" >&2; exit 1; }

echo "==> restarting NSSM service $SERVICE"
"$NSSM" restart "$SERVICE"

if [ "$CHECK_HEALTH" = 1 ]; then
    command -v curl >/dev/null 2>&1 \
        || { echo "curl not found, skipping health check" >&2; exit 0; }
    echo "==> waiting for $HEALTH_URL (up to ${WAIT}s)"
    i=0
    while [ "$i" -lt "$WAIT" ]; do
        if curl -fsS -m 2 "$HEALTH_URL" >/dev/null 2>&1; then
            echo "healthy: $HEALTH_URL"
            exit 0
        fi
        i=$((i + 1))
        sleep 1
    done
    echo "health check failed after ${WAIT}s: $HEALTH_URL" >&2
    echo "check C:\\portapps\\llama-swap\\logs\\llama-swap.err.log" >&2
    exit 1
fi
