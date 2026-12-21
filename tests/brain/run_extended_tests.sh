#!/bin/bash

set -euo pipefail

rootDir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$rootDir"

testDir=$(mktemp -d)
trap 'rm -rf -- "$testDir"' EXIT

export BRAIN_REFERENCE_TIME=2026-12-21T10:00:00Z
export BRAIN_MIN_HEALTH_COVERAGE=60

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

header="timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"

generate() {
    printf '%s\n%s\n' "$header" "$2" > "$testDir/$1.csv"

    bash brain/analytics.sh \
        "$testDir/$1.csv" \
        "$testDir/$1.json" > /dev/null
}

# CPU warning boundary

generate warning \
"2026-12-21T10:00:00Z,test-host,test-user,75,30,60,1,1,1,0,0,40,0,0,3600,4,185,3,1"

check "Warning JSON schema" \
    jq -e -f brain/validate_analytics.jq "$testDir/warning.json"

check "Warning health score equals 87.5" \
    jq -e '.health_score == 87.5' "$testDir/warning.json"

# CPU critical boundary

generate critical \
"2026-12-21T10:00:00Z,test-host,test-user,90,30,60,1,1,1,0,0,40,0,0,3600,4,185,3,1"

check "Critical JSON schema" \
    jq -e -f brain/validate_analytics.jq "$testDir/critical.json"

check "Critical health score equals 75" \
    jq -e '.health_score == 75' "$testDir/critical.json"

# All metrics critical

generate all_critical \
"2026-12-21T10:00:00Z,test-host,test-user,95,98,5,8,8,8,0,0,90,6,90,3600,4,185,3,1"

check "All critical metrics produce zero score" \
    jq -e '.health_score == 0' "$testDir/all_critical.json"

# Missing temperature

generate missing_temp \
"2026-12-21T10:00:00Z,test-host,test-user,20,30,60,1,1,1,0,0,,0,0,3600,4,185,3,1"

check "Missing temperature JSON schema" \
    jq -e -f brain/validate_analytics.jq "$testDir/missing_temp.json"

check "Missing temperature excluded from calculation" \
    jq -e '.health_score == 100' "$testDir/missing_temp.json"

# Stale history

generate stale \
"2026-12-21T09:00:00Z,test-host,test-user,20,30,60,1,1,1,0,0,40,0,0,3600,4,185,3,1"

check "Stale history JSON schema" \
    jq -e -f brain/validate_analytics.jq "$testDir/stale.json"

check "Stale health score is null" \
    jq -e '.health_score == null' "$testDir/stale.json"

check "Stale history cannot unlock achievements" \
    jq -e 'all(.achievements[]; .unlocked == false and .progress_percent == 0)' "$testDir/stale.json"

# Invalid history

generate invalid \
"2026-12-21T10:00:00Z,test-host,test-user,invalid,30,60,1,1,1,0,0,40,0,0,3600,4,185,3,1"

check "Invalid history JSON schema" \
    jq -e -f brain/validate_analytics.jq "$testDir/invalid.json"

check "Invalid history health score is null" \
    jq -e '.health_score == null' "$testDir/invalid.json"

check "Invalid history weekly score is null" \
    jq -e '.weekly_memory.health_score == null' "$testDir/invalid.json"

check "Invalid history cannot unlock achievements" \
    jq -e 'all(.achievements[]; .unlocked == false)' "$testDir/invalid.json"

# Future reading

generate future \
"2026-12-21T11:00:00Z,test-host,test-user,20,30,60,1,1,1,0,0,40,0,0,3600,4,185,3,1"

check "Future reading cannot produce current score" \
    jq -e '.health_score == null' "$testDir/future.json"

echo
echo "=============================="
echo "Extended Integration Tests"
echo "Passed: $passed"
echo "Failed: $failed"
echo "Total: $((passed + failed))"
echo "=============================="

test "$failed" -eq 0
