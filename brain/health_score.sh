#!/bin/bash

# BRN-08: Load health score configuration

set -euo pipefail

scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

configFile="${BRAIN_THRESHOLDS_FILE:-$scriptDir/../config/thresholds.json}"

minCoverage="${BRAIN_MIN_HEALTH_COVERAGE:-60}"

if [[ ! "$minCoverage" =~ ^([1-9][0-9]?|100)$ ]]; then
    echo "Error: Invalid minimum health coverage." >&2
    exit 1
fi

if [ ! -r "$configFile" ]; then
    echo "Error: Threshold configuration unavailable." >&2
    exit 1
fi

thresholds=$(jq -er '
    [
        "cpu_percent",
        "ram_percent",
        "disk_free_percent",
        "temperature_c",
        "normalized_load",
        "swap_percent",
        "zombie_count"
    ] as $keys
    | . as $config
    | [
        $keys[] as $key
        | $config[$key]
        | select(
            (.warning | type) == "number" and
            (.critical | type) == "number" and
            (
                (.direction == "high" and .warning < .critical)
                or
                (.direction == "low" and .warning > .critical)
            )
        )
        | [$key, .warning, .critical, .direction]
        | join(",")
    ]
    | select(length == 7)
    | join(";")
' "$configFile") || {
    echo "Error: Invalid health threshold configuration." >&2
    exit 1
}


# Read historical measurements

historyFile="${1:-$scriptDir/../data/history.csv}"
staleSeconds="${BRAIN_STALE_SECONDS:-15}"

if [[ ! "$staleSeconds" =~ ^[1-9][0-9]{0,5}$ ]]; then
    echo "Error: Invalid stale timeout." >&2
    exit 1
fi

referenceEpoch=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%s)

now=$(date -u -d "@$referenceEpoch" +%Y-%m-%dT%H:%M:%SZ)

cutoff=$(date -u -d "@$((referenceEpoch - staleSeconds))" +%Y-%m-%dT%H:%M:%SZ)

unavailable() {
    echo "Health Score: null"
    echo "Monitoring Coverage: 0"
    echo "Health Status: unavailable"
}

if [ ! -r "$historyFile" ] || [ ! -s "$historyFile" ]; then
    unavailable
    exit 0
fi

tempFile=$(mktemp)
trap 'rm -f -- "$tempFile"' EXIT

# Normalize quoted timestamps without changing Collector data

LC_ALL=C gawk -F, 'BEGIN { OFS="," }
{
    if ($1 ~ /^"[^"]+"$/) {
        sub(/^"/, "", $1)
        sub(/"$/, "", $1)
    }
    print
}' "$historyFile" > "$tempFile"

if ! validatedData=$(bash "$scriptDir/brain.sh" "$tempFile" --validate-only); then
    unavailable
    exit 0
fi

printf '%s\n' "$validatedData" |
    LC_ALL=C gawk -F, \
        -v thresholds="$thresholds" \
        -v minCoverage="$minCoverage" \
        -v now="$now" \
        -v cutoff="$cutoff" \
        -f "$scriptDir/health_score.awk" \
        -f "$scriptDir/health_current.awk"
