#!/bin/bash

# BRN-06: Generate prediction JSON

set -euo pipefail

scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
historyFile="${1:-$scriptDir/../data/history.csv}"
outputFile="${2:-$scriptDir/../data/prediction.json}"
outputDir=$(dirname -- "$outputFile")
mkdir -p -- "$outputDir"
tempFile=$(mktemp "$outputDir/.prediction.XXXXXX")
trap 'rm -f -- "$tempFile"' EXIT

timestamp=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%Y-%m-%dT%H:%M:%SZ)

extractField() {
    printf '%s\n' "$trendStats" |
        awk -v prefix="$1: " 'index($0, prefix)==1 {
            print substr($0, length(prefix)+1)
        }'
}

if trendStats=$(BRAIN_REFERENCE_TIME="$timestamp" bash "$scriptDir/brain.sh" "$historyFile" --trend); then
    status=$(extractField "Prediction Status")
    mood=$(extractField "Predicted Mood")
    risk=$(extractField "Risk Level")
    metric=$(extractField "Selected Metric")
    current=$(extractField "Selected Current Value")
    predicted=$(extractField "Selected Predicted Value")
else
    status="unavailable"
    mood="null"
    risk="null"
    metric="null"
    current="null"
    predicted="null"
fi

case "$status" in
    ready)
        case "$metric" in
            cpu_percent) label="CPU" ;;
            ram_percent) label="RAM" ;;
            disk_free_percent) label="Disk Free" ;;
            null) label="" ;;
            *) exit 1 ;;
        esac

        if [ -n "$label" ]; then
            reason=$(extractField "$label Explanation")
        else
            reason="All monitored resource predictions are within normal limits."
        fi
        ;;
    insufficient_data)
        reason="Not enough valid historical measurements."
        ;;
    unavailable)
        reason="Historical data or prediction analysis is unavailable."
        ;;
    *)
        echo "Error: Invalid prediction status." >&2
        exit 1
        ;;
esac

jq -n > "$tempFile" \
    --arg timestamp "$timestamp" \
    --arg status "$status" \
    --arg mood "$mood" \
    --arg risk "$risk" \
    --arg metric "$metric" \
    --argjson current "$current" \
    --argjson predicted "$predicted" \
    --arg reason "$reason" \
    '{
        timestamp: $timestamp,
        status: $status,
        horizon_minutes: 30,
        predicted_mood: (if $mood == "null" then null else $mood end),
        risk_level: (if $risk == "null" then null else $risk end),
        metric: (if $metric == "null" then null else $metric end),
        current_value: $current,
        predicted_value: $predicted,
        reason: $reason
    }'

# BRN-06: Validate and atomically publish JSON
jq -e -f "$scriptDir/validate_prediction.jq" "$tempFile" > /dev/null

chmod 644 "$tempFile"
mv -f -- "$tempFile" "$outputFile"

echo "Prediction saved to: $outputFile"
