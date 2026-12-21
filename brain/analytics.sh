#!/bin/bash

# BRN-11: Analytics JSON integration

set -euo pipefail

scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

historyFile="${1:-$scriptDir/../data/history.csv}"
outputFile="${2:-$scriptDir/../data/analytics.json}"
outputDir=$(dirname -- "$outputFile")
mkdir -p -- "$outputDir"
tempFile=$(mktemp "$outputDir/.analytics.XXXXXX")
snapshotDir=""
trap 'rm -f -- "$tempFile"; if [ -n "$snapshotDir" ]; then rm -rf -- "$snapshotDir"; fi' EXIT

timestamp=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%Y-%m-%dT%H:%M:%SZ)

export BRAIN_REFERENCE_TIME="$timestamp"
export LC_ALL=C

# Use one historical snapshot for all analytics components
snapshotDir=$(mktemp -d)
snapshotFile="$snapshotDir/history.csv"

if [ -r "$historyFile" ] && [ -s "$historyFile" ]; then
    cp -- "$historyFile" "$snapshotFile"
fi

historyFile="$snapshotFile"

# Extract a named field from analysis output
extractField() {

    printf '%s\n' "$1" |
        gawk -v prefix="$2: " '
            index($0, prefix) == 1 {
                print substr($0, length(prefix) + 1)
                exit
            }
        '
}

# BRN-08: Health Score extraction

healthOutput=$(bash "$scriptDir/health_score.sh" "$historyFile")

healthScore=$(extractField "$healthOutput" "Health Score")

healthCoverage=$(extractField "$healthOutput" "Monitoring Coverage")

healthStatus=$(extractField "$healthOutput" "Health Status")






# BRN-09: Weekly Memory extraction

weeklyOutput=$(bash "$scriptDir/weekly_memory.sh" "$historyFile")

weeklySummary=$(printf '%s\n' "$weeklyOutput" |
    gawk '
        /^=== Weekly Memory Summary ===$/ {
            capture = 1
            next
        }

        /^=== / {
            capture = 0
        }

        capture {
            print
        }
    '
)

worstDay=$(extractField "$weeklySummary" "Worst Day")

weeklyHealthScore=$(extractField "$weeklySummary" "Health Score")

weeklyReason=$(extractField "$weeklySummary" "Reason")

weeklyStatus=$(extractField "$weeklyOutput" "Weekly Status")






# BRN-10: Achievement extraction

achievementOutput=$(bash "$scriptDir/achievements.sh" "$historyFile")

achievementStatus=$(extractField "$achievementOutput" "Monitoring Status")

achievementRecords=$(printf '%s\n' "$achievementOutput" |
    gawk '
        /^=== Achievement Results ===$/ {
            capture = 1
            next
        }

        capture && /^ID: / {
            id = substr($0, 5)
        }

        capture && /^Unlocked: / {
            unlocked = substr($0, 11)
        }

        capture && /^Progress: / {
            progress = substr($0, 11)
            sub(/%$/, "", progress)
        }

        capture && /^Unlocked At: / {
            unlockedAt = substr($0, 14)

            printf "%s\t%s\t%s\t%s\n",
                id, unlocked, progress, unlockedAt
        }
    '
)




# Convert achievement records into a JSON array

achievementsJson=$(printf '%s\n' "$achievementRecords" |
    jq -Rn '
        [
            inputs
            | select(length > 0)
            | split("\t")
            | {
                id: .[0],
                unlocked: (.[1] | fromjson),
                progress_percent: (.[2] | tonumber),
                unlocked_at: (
                    if .[3] == "null"
                    then null
                    else .[3]
                    end
                )
            }
        ]
    '
)

# Generate analytics JSON

jq -n > "$tempFile" \
    --arg timestamp "$timestamp" \
    --argjson healthScore "$healthScore" \
    --arg worstDay "$worstDay" \
    --argjson weeklyHealthScore "$weeklyHealthScore" \
    --arg weeklyReason "$weeklyReason" \
    --argjson achievements "$achievementsJson" \
    '{
        timestamp: $timestamp,
        health_score: $healthScore,
        weekly_memory: {
            worst_day: (
                if $worstDay == "null"
                then null
                else $worstDay
                end
            ),
            health_score: $weeklyHealthScore,
            reason: $weeklyReason
        },
        achievements: $achievements
    }'

# Validate analytics before publishing

if ! jq -e -f "$scriptDir/validate_analytics.jq" "$tempFile" > /dev/null; then
    echo "Error: Analytics JSON validation failed." >&2
    exit 1
fi

# Allow the dashboard to read the generated JSON

chmod 644 "$tempFile"

# Atomically publish analytics JSON

mv -fT -- "$tempFile" "$outputFile"

echo "Analytics saved to: $outputFile"
