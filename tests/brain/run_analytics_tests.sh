#!/bin/bash

set -euo pipefail

rootDir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$rootDir"

testDir=$(mktemp -d)
trap 'rm -rf -- "$testDir"' EXIT

passed=0
failed=0

check() {
    local name="$1"
    shift

    if "$@" > /dev/null 2>&1; then
        echo "PASS: $name"
        passed=$((passed + 1))
    else
        echo "FAIL: $name"
        failed=$((failed + 1))
    fi
}

export BRAIN_REFERENCE_TIME=2026-12-21T10:00:00Z

history="$testDir/history.csv"
output="$testDir/analytics.json"
missing="$testDir/missing.json"

# Generate healthy synthetic history

gawk '
BEGIN {
    print "timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"

    end = mktime("2026 12 21 10 00 00", 1)

    for (t = end - 86400; t <= end; t += 5) {
        print strftime("%Y-%m-%dT%H:%M:%SZ", t, 1) ",test-host,test-user,20,30,60,1,1,1,0,0,40,0,0,3600,4,185,3,1"
    }
}' > "$history"

check "Bash syntax" bash -n brain/analytics.sh

check "Generate analytics" \
    bash brain/analytics.sh "$history" "$output"

check "Valid JSON schema" \
    jq -e -f brain/validate_analytics.jq "$output"

check "Correct timestamp" \
    jq -e '.timestamp == "2026-12-21T10:00:00Z"' "$output"

check "Healthy score equals 100" \
    jq -e '.health_score == 100' "$output"

check "Weekly memory available" \
    jq -e '.weekly_memory.health_score == 100' "$output"

check "Five achievements" \
    jq -e '.achievements | length == 5' "$output"

check "Four achievements unlocked" \
    jq -e '[.achievements[] | select(.unlocked)] | length == 4' "$output"

check "Healthy week remains locked" \
    jq -e '.achievements[] | select(.id == "healthy_week_7d") | .unlocked == false' "$output"

check "Readable permissions" \
    test "$(stat -c '%a' "$output")" = "644"

check "Generate missing history JSON" \
    bash brain/analytics.sh "$testDir/nonexistent.csv" "$missing"

check "Missing history schema" \
    jq -e -f brain/validate_analytics.jq "$missing"

check "Missing health score is null" \
    jq -e '.health_score == null' "$missing"

check "Missing weekly score is null" \
    jq -e '.weekly_memory.health_score == null' "$missing"

check "Missing history cannot unlock achievements" \
    jq -e 'all(.achievements[]; .unlocked == false and .progress_percent == 0 and .unlocked_at == null)' "$missing"

rejectJson() {
    jq "$1" "$output" > "$testDir/invalid.json"
    ! jq -e -f brain/validate_analytics.jq "$testDir/invalid.json"
}

check "Reject score above 100" \
    rejectJson '.health_score = 150'

check "Reject negative score" \
    rejectJson '.health_score = -1'

check "Reject string score" \
    rejectJson '.health_score = "100"'

check "Reject invalid timestamp" \
    rejectJson '.timestamp = "invalid"'

check "Reject duplicate achievement IDs" \
    rejectJson '.achievements[1].id = .achievements[0].id'

check "Reject invalid progress" \
    rejectJson '.achievements[0].progress_percent = 101'

check "Reject string boolean" \
    rejectJson '.achievements[0].unlocked = "true"'

check "Reject missing unlock timestamp" \
    rejectJson '.achievements[0].unlocked_at = null'

check "Reject missing achievement" \
    rejectJson 'del(.achievements[0])'

cp "$output" "$testDir/backup.json"

failedGeneration() {
    ! BRAIN_THRESHOLDS_FILE="$testDir/nonexistent.json" \
        bash brain/analytics.sh "$history" "$output"
}

check "Reject invalid configuration" failedGeneration

check "Preserve previous JSON on failure" \
    cmp -s "$output" "$testDir/backup.json"

check "Previous JSON remains valid" \
    jq -e -f brain/validate_analytics.jq "$output"

check "Temporary file cleanup" \
    test -z "$(find "$testDir" -maxdepth 1 -name '.analytics.*' -print)"

echo
echo "Passed: $passed"
echo "Failed: $failed"

test "$failed" -eq 0
