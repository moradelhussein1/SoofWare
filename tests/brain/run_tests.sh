#!/bin/bash

# BRN-07: Automated Brain Tests

set -euo pipefail

rootDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$rootDir"

testDir="$rootDir/tests/brain"
brain="$rootDir/brain/brain.sh"
prediction="$rootDir/brain/prediction.sh"

tempDir=$(mktemp -d)
trap 'rm -rf -- "$tempDir"' EXIT

export BRAIN_REFERENCE_TIME="2026-12-17T16:00:15Z"
export BRAIN_TREND_WINDOW=12
export BRAIN_MA_WINDOW=2
export BRAIN_STALE_SECONDS=15
export LC_ALL=C

passed=0
failed=0

pass() {
    echo "PASS: $1"
    passed=$((passed + 1))
}

fail() {
    echo "FAIL: $1"
    failed=$((failed + 1))
}

assertContains() {
    if grep -Fq -- "$2" <<< "$1"; then
        pass "$3"
    else
        fail "$3"
    fi
}

echo "================================"
echo "    SoofWare Brain Test Suite"
echo "================================"

# Check required files and tools

if [ -x "$brain" ]; then
    pass "Brain script is executable"
else
    fail "Brain script is executable"
fi

if [ -x "$prediction" ]; then
    pass "Prediction script is executable"
else
    fail "Prediction script is executable"
fi

if command -v jq > /dev/null; then
    pass "jq is available"
else
    fail "jq is available"
fi

if command -v gawk > /dev/null; then
    pass "gawk is available"
else
    fail "gawk is available"
fi

# BRN-01: Historical Data Validation

echo
echo "=== Historical Data Validation ==="

if result=$("$brain" "$testDir/synthetic_baseline.csv" --validate-only 2>&1); then
    assertContains "$result" "Accepted rows: 3" "Valid rows accepted"
    assertContains "$result" "Rejected rows: 0" "No valid rows rejected"
else
    fail "Valid history file"
fi

if result=$("$brain" "$testDir/synthetic_combined.csv" --validate-only 2>&1); then
    assertContains "$result" "Accepted rows: 1" "Combined valid row accepted"
    assertContains "$result" "Rejected rows: 3" "Combined invalid rows rejected"
    assertContains "$result" "Invalid timestamp" "Invalid timestamp detected"
    assertContains "$result" "Invalid numeric field" "Invalid numeric field detected"
    assertContains "$result" "Incorrect number of columns" "Malformed row detected"
else
    fail "Combined history validation"
fi

if "$brain" "$testDir/synthetic_empty.csv" --validate-only > /dev/null 2>&1; then
    fail "Empty history rejected"
else
    pass "Empty history rejected"
fi

if "$brain" "$tempDir/nonexistent.csv" --validate-only > /dev/null 2>&1; then
    fail "Missing history rejected"
else
    pass "Missing history rejected"
fi

if "$brain" "$testDir/synthetic_nonempty.csv" --validate-only > /dev/null 2>&1; then
    fail "Invalid file structure rejected"
else
    pass "Invalid file structure rejected"
fi

# BRN-02: Baseline Statistics

echo
echo "=== Baseline Statistics ==="

if result=$("$brain" "$testDir/synthetic_baseline.csv" --baseline 2>&1); then
    assertContains "$result" "Baseline: 30.00%" "CPU baseline"
    assertContains "$result" "Baseline: 45.00%" "RAM baseline"
    assertContains "$result" "Baseline: 60.00%" "Disk baseline"
    assertContains "$result" "Minimum: 20.00%" "CPU minimum"
    assertContains "$result" "Maximum: 40.00%" "CPU maximum"
else
    fail "Baseline statistics execution"
fi

# BRN-03: Moving Averages

echo
echo "=== Moving Averages ==="

if result=$(BRAIN_MA_WINDOW=2 "$brain" "$testDir/synthetic_baseline.csv" --moving-average 2>&1); then
    assertContains "$result" "CPU Moving Average: 35.00%" "CPU moving average"
    assertContains "$result" "RAM Moving Average: 47.50%" "RAM moving average"
    assertContains "$result" "Disk Free Moving Average: 60.00%" "Disk moving average"
    assertContains "$result" "Rows in window: 2" "Moving average window size"
else
    fail "Moving average execution"
fi

if result=$(BRAIN_MA_WINDOW=5 "$brain" "$testDir/synthetic_baseline.csv" --moving-average 2>&1); then
    assertContains "$result" "CPU Moving Average: 30.00%" "Partial window CPU average"
    assertContains "$result" "Rows in window: 3" "Partial window row count"
else
    fail "Partial window execution"
fi

if result=$(BRAIN_MA_WINDOW=1 "$brain" "$testDir/synthetic_baseline.csv" --moving-average 2>&1); then
    assertContains "$result" "CPU Moving Average: 40.00%" "Single sample moving average"
else
    fail "Single sample window execution"
fi

if BRAIN_MA_WINDOW=0 "$brain" "$testDir/synthetic_baseline.csv" --moving-average > /dev/null 2>&1; then
    fail "Invalid window rejected"
else
    pass "Invalid window rejected"
fi

# BRN-04 and BRN-05: Trends and Predictions

echo
echo "=== Linear Trends and Predictions ==="

if result=$("$brain" "$testDir/synthetic_baseline.csv" --trend 2>&1); then
    assertContains "$result" "CPU Trend: increasing" "Increasing CPU trend"
    assertContains "$result" "RAM Trend: increasing" "Increasing RAM trend"
    assertContains "$result" "Disk Free Trend: stable" "Stable disk trend"
    assertContains "$result" "CPU Slope: 120.00" "CPU slope calculation"
    assertContains "$result" "RAM Slope: 60.00" "RAM slope calculation"
    assertContains "$result" "CPU Predicted Value (30 min): 100.00%" "CPU prediction upper limit"
    assertContains "$result" "Predicted Mood: TIRED" "Increasing usage mood"
    assertContains "$result" "Risk Level: HIGH" "Increasing usage risk"
else
    fail "Increasing trend execution"
fi

if result=$("$brain" "$testDir/synthetic_decreasing.csv" --trend 2>&1); then
    assertContains "$result" "CPU Trend: decreasing" "Decreasing CPU trend"
    assertContains "$result" "RAM Trend: decreasing" "Decreasing RAM trend"
    assertContains "$result" "CPU Predicted Value (30 min): 0.00%" "CPU prediction lower limit"
    assertContains "$result" "Predicted Mood: HAPPY" "Decreasing usage mood"
    assertContains "$result" "Risk Level: LOW" "Decreasing usage risk"
else
    fail "Decreasing trend execution"
fi

if result=$("$brain" "$testDir/synthetic_stable.csv" --trend 2>&1); then
    assertContains "$result" "CPU Trend: stable" "Stable CPU trend"
    assertContains "$result" "RAM Trend: stable" "Stable RAM trend"
    assertContains "$result" "CPU Predicted Value (30 min): 30.00%" "Stable CPU prediction"
    assertContains "$result" "Predicted Mood: HAPPY" "Stable usage mood"
    assertContains "$result" "Risk Level: LOW" "Stable usage risk"
else
    fail "Stable trend execution"
fi

if result=$("$brain" "$testDir/synthetic_disk_low.csv" --trend 2>&1); then
    assertContains "$result" "Disk Free Trend: decreasing" "Decreasing disk space"
    assertContains "$result" "Disk Free Threshold Crossing: YES" "Disk threshold crossing"
    assertContains "$result" "Predicted Mood: HUNGRY" "Low disk mood"
    assertContains "$result" "Risk Level: HIGH" "Low disk risk"
else
    fail "Low disk prediction execution"
fi

if result=$("$brain" "$testDir/synthetic_warning.csv" --trend 2>&1); then
    assertContains "$result" "CPU Predicted Value (30 min): 85.00%" "Thirty-minute CPU prediction"
    assertContains "$result" "CPU Threshold Crossing: YES" "CPU threshold crossing"
    assertContains "$result" "Predicted Mood: TIRED" "Warning prediction mood"
    assertContains "$result" "Risk Level: HIGH" "Warning prediction risk"
else
    fail "Warning prediction execution"
fi

if result=$(BRAIN_TREND_WINDOW=1 "$brain" "$testDir/synthetic_baseline.csv" --trend 2>&1); then
    assertContains "$result" "Prediction Status: insufficient_data" "Insufficient prediction data"
    assertContains "$result" "Predicted Mood: null" "No fabricated mood"
    assertContains "$result" "Risk Level: null" "No fabricated risk"
else
    fail "Insufficient data execution"
fi

if result=$(BRAIN_REFERENCE_TIME=2026-12-17T17:00:00Z "$brain" "$testDir/synthetic_baseline.csv" --trend 2>&1); then
    assertContains "$result" "Prediction Status: unavailable" "Stale prediction unavailable"
    assertContains "$result" "Predicted Mood: null" "No mood from stale data"
    assertContains "$result" "Risk Level: null" "No risk from stale data"
else
    fail "Stale data execution"
fi

# BRN-06: Prediction JSON

echo
echo "=== Prediction JSON Tests ==="

jsonFile="$tempDir/prediction.json"

checkJson() {
    local fixture="$1"
    local window="$2"
    local reference="$3"
    local condition="$4"
    local label="$5"

    if BRAIN_TREND_WINDOW="$window" \
        BRAIN_REFERENCE_TIME="$reference" \
        "$prediction" "$fixture" "$jsonFile" > /dev/null 2>&1; then

        if jq -e -f "$rootDir/brain/validate_prediction.jq" "$jsonFile" > /dev/null &&
           jq -e "$condition" "$jsonFile" > /dev/null; then
            pass "$label"
        else
            fail "$label"
        fi
    else
        fail "$label"
    fi
}

checkJson "$testDir/synthetic_warning.csv" 12 "$BRAIN_REFERENCE_TIME" \
    '.status == "ready" and .predicted_mood == "TIRED" and .risk_level == "HIGH" and .metric == "cpu_percent" and .current_value == 65 and .predicted_value == 85 and .horizon_minutes == 30' \
    "CPU prediction JSON"

checkJson "$testDir/synthetic_disk_low.csv" 12 "$BRAIN_REFERENCE_TIME" \
    '.status == "ready" and .predicted_mood == "HUNGRY" and .metric == "disk_free_percent" and .current_value == 25 and .predicted_value == 0' \
    "Disk prediction JSON"

checkJson "$testDir/synthetic_stable.csv" 12 "$BRAIN_REFERENCE_TIME" \
    '.status == "ready" and .predicted_mood == "HAPPY" and .risk_level == "LOW"' \
    "Stable prediction JSON"

checkJson "$testDir/synthetic_decreasing.csv" 12 "$BRAIN_REFERENCE_TIME" \
    '.status == "ready" and .predicted_mood == "HAPPY" and .risk_level == "LOW"' \
    "Decreasing prediction JSON"

checkJson "$testDir/synthetic_baseline.csv" 1 "$BRAIN_REFERENCE_TIME" \
    '.status == "insufficient_data" and .predicted_value == null' \
    "Insufficient prediction JSON"

checkJson "$testDir/synthetic_baseline.csv" 12 "2026-12-17T17:00:00Z" \
    '.status == "unavailable" and .predicted_value == null' \
    "Stale prediction JSON"

checkJson "$tempDir/nonexistent.csv" 12 "$BRAIN_REFERENCE_TIME" \
    '.status == "unavailable" and .predicted_value == null' \
    "Missing history JSON"

checkJson "$testDir/synthetic_malformed.csv" 12 "$BRAIN_REFERENCE_TIME" \
    '.status == "insufficient_data" and .predicted_value == null' \
    "Malformed history JSON"

jq '.predicted_value = 90' "$jsonFile" > "$tempDir/invalid.json"

if jq -e -f "$rootDir/brain/validate_prediction.jq" "$tempDir/invalid.json" > /dev/null; then
    fail "Invalid prediction JSON rejected"
else
    pass "Invalid prediction JSON rejected"
fi

# Atomic writing failure test

echo
echo "=== Atomic Writing Tests ==="

mkdir -p "$tempDir/isolated"
cp -r "$rootDir/brain" "$rootDir/config" "$tempDir/isolated/"

cp "$jsonFile" "$tempDir/original.json"

echo 'false' > "$tempDir/isolated/brain/validate_prediction.jq"

if "$tempDir/isolated/brain/prediction.sh" \
    "$testDir/synthetic_warning.csv" "$jsonFile" > /dev/null 2>&1; then
    fail "Invalid output publication prevented"
else
    pass "Invalid output publication prevented"
fi

if cmp -s "$jsonFile" "$tempDir/original.json"; then
    pass "Previous JSON preserved after failure"
else
    fail "Previous JSON preserved after failure"
fi

if compgen -G "$tempDir/.prediction.*" > /dev/null; then
    fail "Temporary prediction files cleaned"
else
    pass "Temporary prediction files cleaned"
fi

# Additional missing and zero value tests

echo
echo "=== Missing and Zero Values ==="

if result=$("$brain" "$testDir/synthetic_baseline_missing.csv" --trend 2>&1); then
    assertContains "$result" "CPU Count: 2/12" "Missing CPU measurements excluded"
    assertContains "$result" "RAM Count: 3/12" "Valid RAM measurements preserved"
    assertContains "$result" "Disk Free Trend: insufficient_data" "Missing disk data handled"
else
    fail "Missing measurements execution"
fi

awk -F, 'BEGIN {OFS=","} NR>1 {$4=0; $5=0} {print}' \
    "$testDir/synthetic_baseline.csv" > "$tempDir/zero.csv"

if result=$("$brain" "$tempDir/zero.csv" --trend 2>&1); then
    assertContains "$result" "CPU Current Value: 0.00%" "Valid zero CPU preserved"
    assertContains "$result" "RAM Current Value: 0.00%" "Valid zero RAM preserved"
    assertContains "$result" "CPU Count: 3/12" "Zero measurements counted"
else
    fail "Zero measurements execution"
fi

# Final test summary

echo
echo "================================"
echo "Passed: $passed"
echo "Failed: $failed"
echo "Total: $((passed + failed))"
echo "================================"

if [ "$failed" -eq 0 ]; then
    echo "ALL BRAIN TEST CHECKS PASSED"
    exit 0
else
    echo "SOME BRAIN TEST CHECKS FAILED"
    exit 1
fi
