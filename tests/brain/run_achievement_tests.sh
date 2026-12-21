#!/bin/bash

set -euo pipefail

rootDir=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)

cd "$rootDir"

export LC_ALL=C
export BRAIN_COLLECTION_INTERVAL=5
export BRAIN_STALE_SECONDS=15
export BRAIN_THRESHOLDS_FILE="$rootDir/config/thresholds.json"

testDir=$(mktemp -d)

trap 'rm -rf "$testDir"' EXIT

passed=0
failed=0

header="timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"

check() {

    local name="$1"
    local actual="$2"
    local expected="$3"

    if [[ "$actual" == "$expected" ]]; then
        echo "PASS: $name"
        passed=$((passed + 1))
    else
        echo "FAIL: $name"
        echo "  Expected: $expected"
        echo "  Actual:   $actual"
        failed=$((failed + 1))
    fi
}

runTest() {

    output=$(BRAIN_REFERENCE_TIME="$2" \
        bash brain/achievements.sh "$1" 2>/dev/null)
}

getField() {

    printf '%s\n' "$output" |
    gawk -v id="$1" -v field="$2" '
        /^ID: / {
            active = ($2 == id)
        }
        active && index($0, field ": ") == 1 {
            print substr($0, length(field) + 3)
            exit
        }
    '
}

generateHistory() {

    gawk -v header="$header" -v duration="$2" '
        BEGIN {
            print header

            start = mktime("2026 12 14 10 00 00", 1)

            for (i = 0; i <= duration; i += 5) {
                timestamp = strftime("%Y-%m-%dT%H:%M:%SZ", start + i, 1)

                printf "%s,test,user,20,30,60,1,1,1,0,0,40,0,0,%d,4,100,2,1\n",
                    timestamp, 1000 + i
            }
        }
    ' > "$1"
}

echo "=== BRN-10 Achievement Tests ==="

# Test 1: Missing history

runTest "$testDir/missing.csv" "2026-12-14T10:00:10Z"

check "Missing history remains locked" \
    "$(getField no_fever_24h Unlocked)" "false"

check "Missing history has zero progress" \
    "$(getField no_fever_24h Progress)" "0.0000%"

check "Missing history has no unlock timestamp" \
    "$(getField no_fever_24h 'Unlocked At')" "null"

# Test 2: Healthy short history

generateHistory "$testDir/healthy.csv" 10

runTest "$testDir/healthy.csv" "2026-12-14T10:00:10Z"

check "Healthy continuous duration" \
    "$(getField rambo_survivor_24h 'Healthy Seconds')" "10"

check "Short history remains locked" \
    "$(getField rambo_survivor_24h Unlocked)" "false"

# Test 3: Stale history

runTest "$testDir/healthy.csv" "2026-12-14T10:01:00Z"

check "Stale history resets progress" \
    "$(getField rambo_survivor_24h Progress)" "0.0000%"

check "Stale history resets duration" \
    "$(getField cool_processor_24h 'Healthy Seconds')" "0"

# Test 4: Monitoring gap

gawk 'NR != 3' "$testDir/healthy.csv" \
    > "$testDir/gap.csv"

runTest "$testDir/gap.csv" "2026-12-14T10:00:10Z"

check "Monitoring gap resets streak" \
    "$(getField rambo_survivor_24h 'Healthy Seconds')" "0"

# Test 5: CPU warning boundary

gawk -F, 'BEGIN {OFS=","} NR==4 {$4=75} {print}' \
    "$testDir/healthy.csv" > "$testDir/cpu_warning.csv"

runTest "$testDir/cpu_warning.csv" "2026-12-14T10:00:10Z"

check "CPU warning resets Cool Processor" \
    "$(getField cool_processor_24h 'Healthy Seconds')" "0"

check "CPU warning resets Survivor" \
    "$(getField rambo_survivor_24h 'Healthy Seconds')" "0"

# Test 6: Missing RAM

gawk -F, 'BEGIN {OFS=","} NR==4 {$5=""} {print}' \
    "$testDir/healthy.csv" > "$testDir/missing_ram.csv"

runTest "$testDir/missing_ram.csv" "2026-12-14T10:00:10Z"

check "Missing RAM resets Survivor" \
    "$(getField rambo_survivor_24h 'Healthy Seconds')" "0"

# Test 7: Missing temperature with zombie fallback

gawk -F, 'BEGIN {OFS=","} NR>1 {$12=""} {print}' \
    "$testDir/healthy.csv" > "$testDir/temp_fallback.csv"

runTest "$testDir/temp_fallback.csv" "2026-12-14T10:00:10Z"

check "Valid zombie fallback supports No Fever" \
    "$(getField no_fever_24h 'Healthy Seconds')" "10"

# Test 8: Missing temperature and zombies

gawk -F, 'BEGIN {OFS=","} NR>1 {$12=""; $13=""} {print}' \
    "$testDir/healthy.csv" > "$testDir/missing_both.csv"

runTest "$testDir/missing_both.csv" "2026-12-14T10:00:10Z"

check "Missing temperature and zombies resets No Fever" \
    "$(getField no_fever_24h 'Healthy Seconds')" "0"

check "Missing zombies resets No Zombies" \
    "$(getField no_zombies_24h 'Healthy Seconds')" "0"

# Test 9: Conflicting duplicate

gawk -F, '
    BEGIN {OFS=","}
    {
        print
        if (NR==2) {
            $4=95
            print
        }
    }
' "$testDir/healthy.csv" > "$testDir/conflict.csv"

runTest "$testDir/conflict.csv" "2026-12-14T10:00:10Z"

check "Conflicting duplicate breaks healthy streak" \
    "$(getField cool_processor_24h 'Healthy Seconds')" "5"

# Test 10: Identical duplicate

gawk '{print; if (NR==2) print}' \
    "$testDir/healthy.csv" > "$testDir/duplicate.csv"

runTest "$testDir/duplicate.csv" "2026-12-14T10:00:10Z"

check "Identical duplicate does not inflate duration" \
    "$(getField cool_processor_24h 'Healthy Seconds')" "10"

# Test 11: Full 24 hours

generateHistory "$testDir/full24.csv" 86400

runTest "$testDir/full24.csv" "2026-12-15T10:00:00Z"

for id in cool_processor_24h no_fever_24h no_zombies_24h rambo_survivor_24h
do
    check "$id unlocks after 24 hours" \
        "$(getField "$id" Unlocked)" "true"
done

check "Correct first unlock timestamp" \
    "$(getField cool_processor_24h 'Unlocked At')" \
    "2026-12-15T10:00:00Z"

check "Healthy Week remains locked after one day" \
    "$(getField healthy_week_7d Unlocked)" "false"

# Test 12: Full seven days

generateHistory "$testDir/full7d.csv" 604800

runTest "$testDir/full7d.csv" "2026-12-21T10:00:00Z"

check "Healthy Week unlocks after seven days" \
    "$(getField healthy_week_7d Unlocked)" "true"

check "Healthy Week reaches 100 percent" \
    "$(getField healthy_week_7d Progress)" "100.0000%"

check "Healthy Week unlock timestamp" \
    "$(getField healthy_week_7d 'Unlocked At')" \
    "2026-12-21T10:00:00Z"

check "First daily unlock timestamp is preserved" \
    "$(getField cool_processor_24h 'Unlocked At')" \
    "2026-12-15T10:00:00Z"

echo
echo "=== Test Summary ==="
echo "Passed: $passed"
echo "Failed: $failed"
echo "Total: $((passed + failed))"

if (( failed > 0 )); then
    exit 1
fi
