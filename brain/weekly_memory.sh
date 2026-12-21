#!/bin/bash

# BRN-09: Weekly Memory runner

set -euo pipefail

scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

historyFile="${1:-$scriptDir/../data/history.csv}"
configFile="${BRAIN_THRESHOLDS_FILE:-$scriptDir/../config/thresholds.json}"

minCoverage="${BRAIN_MIN_HEALTH_COVERAGE:-60}"
minDailyCoverage="${BRAIN_MIN_DAILY_COVERAGE:-80}"
collectionInterval="${BRAIN_COLLECTION_INTERVAL:-5}"

# Validate configuration values
for percentage in "$minCoverage" "$minDailyCoverage"; do
    if [[ ! "$percentage" =~ ^([1-9][0-9]?|100)$ ]]; then
        echo "Error: Invalid coverage percentage." >&2
        exit 1
    fi
done

if [[ ! "$collectionInterval" =~ ^[1-9][0-9]{0,4}$ ]] ||
   (( 86400 % collectionInterval != 0 )); then
    echo "Error: Invalid collection interval." >&2
    exit 1
fi

# Load shared thresholds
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
    echo "Error: Invalid threshold configuration." >&2
    exit 1
}

# Calculate the last seven days in UTC
referenceEpoch=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%s)

now=$(date -u -d "@$referenceEpoch" +%Y-%m-%dT%H:%M:%SZ)

weekStart=$(date -u -d "@$((referenceEpoch - 604800))" +%Y-%m-%dT%H:%M:%SZ)

# Handle unavailable historical data
unavailable() {
    echo "=== Weekly Memory Summary ==="
    echo "Worst Day: null"
    echo "Health Score: null"
    echo "Reason: Insufficient monitoring data"
    echo "=== Weekly Coverage Status ==="
    echo "Observed Days: 0"
    echo "Eligible Days: 0"
    echo "Weekly Status: insufficient_data"
}

if [ ! -r "$historyFile" ] || [ ! -s "$historyFile" ]; then
    unavailable
    exit 0
fi

# Normalize quoted timestamps
tempFile=$(mktemp)

trap 'rm -f -- "$tempFile"' EXIT

LC_ALL=C gawk -F, '
BEGIN {
    OFS = ","
}
{
    if ($1 ~ /^"[^"]+"$/) {
        sub(/^"/, "", $1)
        sub(/"$/, "", $1)
    }

    print
}
' "$historyFile" > "$tempFile"

# Validate historical records without current freshness restrictions
if ! validatedData=$(bash "$scriptDir/brain.sh" "$tempFile" --validate-only); then
    unavailable
    exit 0
fi

# Run weekly analysis
printf '%s\n' "$validatedData" |
    LC_ALL=C gawk \
        -v thresholds="$thresholds" \
        -v minCoverage="$minCoverage" \
        -v minDailyCoverage="$minDailyCoverage" \
        -v collectionInterval="$collectionInterval" \
        -v weekStart="$weekStart" \
        -v now="$now" \
        -f "$scriptDir/health_score.awk" \
        -f "$scriptDir/weekly_memory.awk"
