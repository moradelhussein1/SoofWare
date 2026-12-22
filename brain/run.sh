#!/bin/bash

# BRN-13: Continuous Brain service

set -euo pipefail

scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

dataDir="${SOOFWARE_DATA_DIR:-$scriptDir/../data}"
interval="${BRAIN_REFRESH_INTERVAL:-30}"

if [[ ! "$interval" =~ ^[1-9][0-9]*$ ]]; then
    echo "Error: Invalid refresh interval." >&2
    exit 1
fi

mkdir -p -- "$dataDir"

log() {
    echo "[$(date -u +%Y-%m-%dT%H:%M:%SZ)] $*"
}

trap 'log "Brain service stopped."; exit 0' TERM INT

log "SoofWare Brain service started."
log "Refresh interval: $interval seconds"

while true; do

    cycleStart=$(date +%s)
    cycleFailed=0

    if bash "$scriptDir/prediction.sh" \
        "$dataDir/history.csv" \
        "$dataDir/prediction.json"; then

        log "Prediction updated."

    else
        log "ERROR: Prediction generation failed."
        cycleFailed=1
    fi

    if bash "$scriptDir/analytics.sh" \
        "$dataDir/history.csv" \
        "$dataDir/analytics.json"; then

        log "Analytics updated."

    else
        log "ERROR: Analytics generation failed."
        cycleFailed=1
    fi

    if [[ "${1:-}" == "--once" ]]; then
        exit "$cycleFailed"
    fi

    elapsed=$(( $(date +%s) - cycleStart ))
    remaining=$((interval - elapsed))

    if (( remaining > 0 )); then
        sleep "$remaining" &
        wait $!
    else
        log "Refresh cycle exceeded configured interval."
        sleep 1
    fi

done
