#!/usr/bin/env bash

set -o pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

passed=0
failed=0

BASE_URL="http://localhost:8080"

run_test() {
    local name="$1"
    shift

    echo ""
    echo "===== $name ====="

    if "$@"; then
        echo "PASS: $name"
        passed=$((passed + 1))
    else
        echo "FAIL: $name"
        failed=$((failed + 1))
    fi
}

check_live_json() {
    local endpoint="$1"
    local max_age="$2"
    local filter="$3"

    curl -fsS --max-time 5 \
        "$BASE_URL/data/$endpoint" |
        jq -e --argjson max_age "$max_age" "
            type == \"object\" and
            (
                try (
                    (now - (.timestamp | fromdateiso8601)) as \$age |
                    \$age >= -5 and \$age <= \$max_age
                ) catch false
            ) and
            ($filter)
        " >/dev/null
}

echo "=================================="
echo "      SoofWare Final Test Runner"
echo "=================================="

# Component test suites

run_test "Collector Automated Tests" \
    bash tests/test_collector_alerts.sh

run_test "Complete Brain Automated Tests" \
    bash tests/brain/run_all_tests.sh

run_test "Guard Dog Automated Tests" \
    bash tests/guard/run_tests.sh

# Live API integration tests

run_test "Live Metrics API" \
    check_live_json metrics.json 15 '
        (.cpu_percent | type) == "number"
        and (.ram_percent | type) == "number"
        and (.disk_free_percent | type) == "number"
    '

run_test "Live Prediction API" \
    check_live_json prediction.json 90 '
        .horizon_minutes == 30
        and (
            .status == "ready"
            or .status == "insufficient_data"
            or .status == "unavailable"
        )
    '

run_test "Live Analytics API" \
    check_live_json analytics.json 90 '
        (
            .health_score == null
            or (
                (.health_score | type) == "number"
                and .health_score >= 0
                and .health_score <= 100
            )
        )
        and (.weekly_memory | type) == "object"
        and (.achievements | type) == "array"
    '

run_test "Live Guard API" \
    check_live_json guard_status.json 15 '
        (
            .status == "OK"
            or .status == "WARNING"
            or .status == "CRITICAL"
            or .status == "UNAVAILABLE"
        )
        and (.active_threats | type) == "number"
        and .active_threats >= 0
        and (.checks | length) == 4
        and (.new_listening_ports | type) == "array"
        and (.suspicious_processes | type) == "array"
        and (.modified_files | type) == "array"
    '

run_test "Live Process Monitoring API" \
    check_live_json processes.json 15 '
        (.top_cpu | type) == "array"
        and (.top_ram | type) == "array"
    '

run_test "Threshold Configuration API" \
    bash -o pipefail -c '
        curl -fsS --max-time 5 \
            http://localhost:8080/config/thresholds.json |
        jq -e "
            (.cpu_percent.warning | type) == \"number\"
            and
            (.ram_percent.warning | type) == \"number\"
            and
            (.disk_free_percent.warning | type) == \"number\"
        " >/dev/null
    '

run_test "Dashboard HTTP Connection" \
    curl -fsS --max-time 5 \
    -o /dev/null "$BASE_URL/web/"

echo ""
echo "=================================="
echo "       FINAL TEST REPORT"
echo "=================================="
echo "Passed suites: $passed"
echo "Failed suites: $failed"
echo "Total suites:  $((passed + failed))"
echo "=================================="

if (( failed == 0 )); then
    echo "رامبو بيقول الدنيا تمام يا رجالة!"
    exit 0
else
    echo "رامبو بيقول فيه اختبارات محتاجة تتراجع!"
    exit 1
fi
