#!/bin/bash

# BRN-10: Achievement analysis wrapper

set -euo pipefail

scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

historyFile="${1:-$scriptDir/../data/history.csv}"

configFile="${BRAIN_THRESHOLDS_FILE:-$scriptDir/../config/thresholds.json}"

collectionInterval="${BRAIN_COLLECTION_INTERVAL:-5}"

staleSeconds="${BRAIN_STALE_SECONDS:-15}"

# Validate configuration
if [[ ! "$collectionInterval" =~ ^[1-9][0-9]{0,4}$ ]]; then
    echo "Error: Invalid collection interval." >&2
    exit 1
fi

if [[ ! "$staleSeconds" =~ ^(0|[1-9][0-9]{0,5})$ ]]; then
    echo "Error: Invalid stale interval." >&2
    exit 1
fi

# Read shared thresholds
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
            (.warning | type) == "number"
            and (.critical | type) == "number"
            and (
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

# Calculate UTC analysis window
referenceEpoch=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%s)

now=$(date -u -d "@$referenceEpoch" +%Y-%m-%dT%H:%M:%SZ)

historyStart=$(date -u -d "@$((referenceEpoch - 604800))" +%Y-%m-%dT%H:%M:%SZ)

# Run achievement analysis
runAnalysis() {

    LC_ALL=C gawk \
        -v analysisMode=1 \
        -v thresholds="$thresholds" \
        -v historyStart="$historyStart" \
        -v now="$now" \
        -v collectionInterval="$collectionInterval" \
        -v staleSeconds="$staleSeconds" \
        -f "$scriptDir/health_score.awk" \
        -f "$scriptDir/achievements.awk"
}

# Handle missing or empty history
if [ ! -r "$historyFile" ] || [ ! -s "$historyFile" ]; then

    runAnalysis < /dev/null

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

# Validate historical records
if ! validatedData=$(bash "$scriptDir/brain.sh" "$tempFile" --validate-only); then

    runAnalysis < /dev/null

    exit 0
fi

# Analyze validated history
printf '%s\n' "$validatedData" | runAnalysis
