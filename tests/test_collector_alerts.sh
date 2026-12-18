#!/usr/bin/env bash

set -e
set -o pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

source "$ROOT_DIR/collector/collector.sh"

# Isolated test directory
TEST_DIR=$(mktemp -d)
DATA_DIR="$TEST_DIR"

trap 'rm -f "$TEST_DIR/alerts.log"; rmdir "$TEST_DIR"' EXIT

touch "$DATA_DIR/alerts.log"

assert_equal() {
    local actual="$1"
    local expected="$2"
    local test_name="$3"

    if [[ "$actual" == "$expected" ]]; then
        echo "PASS: $test_name"
    else
        echo "FAIL: $test_name"
        echo "Expected: $expected"
        echo "Actual: $actual"
        exit 1
    fi
}

alert_count() {
    jq -s 'length' "$DATA_DIR/alerts.log"
}

echo "Starting SoofWare Alert Tests"
echo "=============================="

# ALT-01
check_alert_metric cpu_percent 80
assert_equal "$(alert_count)" 0 \
    "ALT-01 Single warning reading"

# ALT-02
check_alert_metric cpu_percent 80
assert_equal "$(alert_count)" 1 \
    "ALT-02 Confirmed warning"

# ALT-03
check_alert_metric cpu_percent 82
check_alert_metric cpu_percent 84
assert_equal "$(alert_count)" 1 \
    "ALT-03 Duplicate prevention"

# ALT-04
check_alert_metric cpu_percent 95
assert_equal "${ALERT_STATE[cpu_percent]}" 2 \
    "ALT-04 Critical escalation"

assert_equal "$(alert_count)" 2 \
    "Critical event recorded"

# ALT-05
check_alert_metric cpu_percent 88
check_alert_metric cpu_percent 88
assert_equal "${ALERT_STATE[cpu_percent]}" 2 \
    "ALT-05 Critical hysteresis"

# ALT-07
check_alert_metric cpu_percent null
assert_equal "${ALERT_STATE[cpu_percent]}" 2 \
    "ALT-07 Missing reading is not recovery"

# ALT-06
check_alert_metric cpu_percent 65
check_alert_metric cpu_percent 65

assert_equal "${ALERT_STATE[cpu_percent]}" 0 \
    "ALT-06 Recovery"

assert_equal "$(alert_count)" 3 \
    "Recovery event recorded"

# ALT-08
check_alert_metric disk_free_percent 19
check_alert_metric disk_free_percent 19

assert_equal "${ALERT_STATE[disk_free_percent]}" 1 \
    "ALT-08 Low disk warning"

# ALT-09
evaluate_alerts '{}'
evaluate_alerts '{}'

assert_equal "$(jq -s '
    map(select(.event == "TEMPERATURE_UNAVAILABLE")) |
    length
' "$DATA_DIR/alerts.log")" 1 \
    "ALT-09 Temperature unavailable deduplication"

echo "=============================="
echo "ALL ALERT TESTS PASSED"

jq -c . "$DATA_DIR/alerts.log"
