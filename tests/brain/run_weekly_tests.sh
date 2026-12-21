#!/bin/bash

# BRN-09: Automated Weekly Memory tests

set -euo pipefail

rootDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)

runner="$rootDir/brain/weekly_memory.sh"

tempDir=$(mktemp -d)

trap 'rm -rf -- "$tempDir"' EXIT

export BRAIN_REFERENCE_TIME="2026-12-21T16:00:00Z"
export BRAIN_MIN_HEALTH_COVERAGE=60
export BRAIN_MIN_DAILY_COVERAGE=80
export BRAIN_COLLECTION_INTERVAL=5
export BRAIN_THRESHOLDS_FILE="$rootDir/config/thresholds.json"

passed=0
failed=0

check() {
    local name="$1"
    local expected="$2"
    local output="$3"

    if grep -Fxq -- "$expected" <<< "$output"; then
        echo "PASS: $name"
        passed=$((passed + 1))
    else
        echo "FAIL: $name"
        echo "Expected: $expected"
        failed=$((failed + 1))
    fi
}

header="timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"

# Test 1: Missing history

output=$("$runner" "$tempDir/missing.csv")

check "Missing history day" "Worst Day: null" "$output"
check "Missing history score" "Health Score: null" "$output"
check "Missing history status" "Weekly Status: insufficient_data" "$output"

# Test 2: Sparse history and weekly filtering

sparse="$tempDir/sparse.csv"

echo "$header" > "$sparse"

cat >> "$sparse" <<'DATA'
2026-12-10T10:00:00Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1
2026-12-15T10:00:00Z,test,user,90,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1
2026-12-15T10:00:05Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1
2026-12-22T10:00:00Z,test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1
DATA

output=$("$runner" "$sparse")

check "Daily average calculation" "Daily Health Score: 87.50" "$output"
check "Weekly date filtering" "Observed Days: 1" "$output"
check "Sparse day excluded" "Eligible Days: 0" "$output"
check "Sparse history status" "Weekly Status: insufficient_data" "$output"

# Test 3: Duplicate readings

duplicate="$tempDir/duplicate.csv"

cp "$sparse" "$duplicate"

for i in {1..10}; do
    grep '^2026-12-15T10:00:00Z,' "$sparse" >> "$duplicate"
done

output=$("$runner" "$duplicate")

check "Duplicate total readings" "Total Readings: 12" "$output"
check "Duplicate valid readings" "Valid Score Readings: 2" "$output"
check "Duplicate average unchanged" "Daily Health Score: 87.50" "$output"

# Test 4: Complete healthy week

complete="$tempDir/complete.csv"

echo "$header" > "$complete"

gawk 'BEGIN {
    start = mktime("2026 12 14 16 00 00", 1)

    for (i = 0; i <= 604800; i += 5) {
        timestamp = strftime("%Y-%m-%dT%H:%M:%SZ", start + i, 1)

        print timestamp ",test,user,20,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1"
    }
}' >> "$complete"

output=$("$runner" "$complete")

check "Complete week status" "Weekly Status: complete" "$output"
check "Complete week health score" "Health Score: 100.00" "$output"
check "Complete week eligible days" "Eligible Days: 8" "$output"
check "Healthy week reason" "Reason: No threshold violations in valid readings" "$output"

# Test 5: Critical CPU day

critical="$tempDir/critical.csv"

gawk -F, 'BEGIN { OFS="," }
$1 ~ /^2026-12-16T/ {
    $4 = 95
}
{ print }
' "$complete" > "$critical"

output=$("$runner" "$critical")

check "Worst day selection" "Worst Day: 2026-12-16" "$output"
check "Worst day health score" "Health Score: 75.00" "$output"
check "Worst day reason" "Reason: High CPU usage" "$output"

# Test 6: Partial week

partial="$tempDir/partial.csv"

gawk -F, '
NR == 1 || $1 ~ /^2026-12-16T/
' "$critical" > "$partial"

output=$("$runner" "$partial")

check "Partial week status" "Weekly Status: partial" "$output"
check "Partial week eligible days" "Eligible Days: 1" "$output"
check "Partial week worst day" "Worst Day: 2026-12-16" "$output"

# Test 7: Invalid historical data

invalid="$tempDir/invalid.csv"

echo "$header" > "$invalid"

echo "2026-12-16T10:00:00Z,test,user,150,30,60,1,1,1,0,0,40,0,0,1000,4,100,2,1" >> "$invalid"

output=$("$runner" "$invalid")

check "Invalid history day" "Worst Day: null" "$output"
check "Invalid history status" "Weekly Status: insufficient_data" "$output"

# Test 8: Missing temperature

missingTemp="$tempDir/missing_temperature.csv"

gawk -F, 'BEGIN { OFS="," }
NR > 1 { $12="" }
{ print }
' "$partial" > "$missingTemp"

output=$("$runner" "$missingTemp")

check "Missing temperature coverage" "Average Metric Coverage: 85.00" "$output"
check "Missing temperature score" "Health Score: 70.59" "$output"
check "Missing temperature worst day" "Worst Day: 2026-12-16" "$output"

# Test 9: Quoted timestamps

quoted="$tempDir/quoted.csv"

gawk -F, 'BEGIN { OFS="," }
NR > 1 { $1="\"" $1 "\"" }
{ print }
' "$partial" > "$quoted"

output=$("$runner" "$quoted")

check "Quoted timestamp support" "Worst Day: 2026-12-16" "$output"
check "Quoted timestamp score" "Health Score: 75.00" "$output"

# Test 10: Insufficient metric coverage

missingMetrics="$tempDir/missing_metrics.csv"

gawk -F, 'BEGIN { OFS="," }
NR > 1 {
    $5=""
    $6=""
    $7=""
    $12=""
    $13=""
    $14=""
}
{ print }
' "$partial" > "$missingMetrics"

output=$("$runner" "$missingMetrics")

check "Insufficient metrics score" "Health Score: null" "$output"
check "Insufficient metrics eligible days" "Eligible Days: 0" "$output"
check "Insufficient metrics status" "Weekly Status: insufficient_data" "$output"

# Final results

echo
echo "=============================="
echo "Weekly Memory Test Results"
echo "Passed: $passed"
echo "Failed: $failed"
echo "Total: $((passed + failed))"
echo "=============================="

if (( failed > 0 )); then
    exit 1
fi
