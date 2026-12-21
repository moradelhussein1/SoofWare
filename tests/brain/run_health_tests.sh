#!/bin/bash

# BRN-08: Automated health score tests

set -euo pipefail

rootDir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

tempDir=$(mktemp -d)
trap 'rm -rf -- "$tempDir"' EXIT

export BRAIN_REFERENCE_TIME="2026-12-17T16:00:15Z"
export BRAIN_STALE_SECONDS=15
export BRAIN_MIN_HEALTH_COVERAGE=60
export BRAIN_THRESHOLDS_FILE="$rootDir/config/thresholds.json"

passed=0
failed=0

header="timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"

createHistory() {
    printf '%s\n%s\n' "$header" "$1" > "$tempDir/history.csv"
}

check() {
    if grep -Fxq "$2" <<< "$output"; then
        echo "PASS: $1"
        passed=$((passed + 1))
    else
        echo "FAIL: $1"
        echo "Expected: $2"
        echo "Actual: $output"
        failed=$((failed + 1))
    fi
}

runHealth() {
    output=$("$rootDir/brain/health_score.sh" "$tempDir/history.csv")
}

echo "=== BRN-08 Health Score Tests ==="

# Fully healthy
createHistory "2026-12-17T16:00:10Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Fully healthy score" "Health Score: 100.00"
check "Full coverage" "Monitoring Coverage: 100"
check "Ready status" "Health Status: ready"

# CPU warning boundary
createHistory "2026-12-17T16:00:10Z,test,user,75,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "CPU warning boundary" "Health Score: 87.50"

# CPU critical boundary
createHistory "2026-12-17T16:00:10Z,test,user,90,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "CPU critical boundary" "Health Score: 75.00"

# Low disk warning
createHistory "2026-12-17T16:00:10Z,test,user,20,30,20,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Disk warning boundary" "Health Score: 90.00"

# Low disk critical
createHistory "2026-12-17T16:00:10Z,test,user,20,30,10,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Disk critical boundary" "Health Score: 80.00"

# All critical
createHistory "2026-12-17T16:00:10Z,test,user,100,100,0,8,8,8,0,0,90,5,90,1000,4,100,2,1"
runHealth

check "Minimum health score" "Health Score: 0.00"

# Missing temperature
createHistory "2026-12-17T16:00:10Z,test,user,20,30,60,1,1,1,0,0,,0,0,1000,4,100,2,1"
runHealth

check "Missing temperature score" "Health Score: 100.00"
check "Missing temperature coverage" "Monitoring Coverage: 85"
check "Partial status" "Health Status: partial"

# Insufficient coverage
createHistory "2026-12-17T16:00:10Z,test,user,20,,,,,,,,,,,1000,4,100,2,1"
runHealth

check "Insufficient score" "Health Score: null"
check "Insufficient coverage" "Monitoring Coverage: 25"
check "Insufficient status" "Health Status: insufficient_data"

# Stale reading
createHistory "2026-12-17T15:00:00Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Stale score" "Health Score: null"
check "Stale status" "Health Status: unavailable"

# Invalid CPU
createHistory "2026-12-17T16:00:10Z,test,user,150,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Invalid reading rejected" "Health Score: null"

# Quoted timestamp
createHistory '"2026-12-17T16:00:10Z",test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1'
runHealth

check "Quoted timestamp supported" "Health Score: 100.00"

# Normalized load warning
createHistory "2026-12-17T16:00:10Z,test,user,20,30,60,4,4,4,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Normalized load warning" "Health Score: 95.00"

# Missing history
output=$("$rootDir/brain/health_score.sh" "$tempDir/missing.csv")

check "Missing history handled" "Health Score: null"


# Dynamic threshold configuration
jq '.cpu_percent.warning = 50' \
    "$rootDir/config/thresholds.json" > "$tempDir/thresholds.json"

createHistory "2026-12-17T16:00:10Z,test,user,60,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"

output=$(BRAIN_THRESHOLDS_FILE="$tempDir/thresholds.json" \
    "$rootDir/brain/health_score.sh" "$tempDir/history.csv")

check "Dynamic CPU threshold" "Health Score: 87.50"

# Future timestamp
createHistory "2026-12-17T16:01:00Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Future reading ignored" "Health Score: null"
check "Future reading status" "Health Status: unavailable"

# Latest reading selection
createHistory "2026-12-17T16:00:12Z,test,user,95,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"

echo "2026-12-17T16:00:05Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1" >> "$tempDir/history.csv"

runHealth

check "Latest reading selected" "Health Score: 75.00"

# Invalid CPU core count
createHistory "2026-12-17T16:00:10Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,0,100,2,1"
runHealth

check "Zero cores handled" "Health Score: 100.00"
check "Unavailable load coverage" "Monitoring Coverage: 90"

# Missing primary metrics
createHistory "2026-12-17T16:00:10Z,test,user,,,,1,1,1,0,0,40,0,0,1000,4,100,2,1"
runHealth

check "Missing primary metrics" "Health Score: null"

echo "================================"
echo "Passed: $passed"
echo "Failed: $failed"
echo "Total: $((passed + failed))"
echo "================================"

if [ "$failed" -ne 0 ]; then
    exit 1
fi

echo "ALL HEALTH SCORE TESTS PASSED"
