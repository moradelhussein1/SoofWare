#!/bin/bash

set -euo pipefail

scriptDir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)

suites=(
    run_tests.sh
    run_health_tests.sh
    run_weekly_tests.sh
    run_achievement_tests.sh
    run_analytics_tests.sh
    run_extended_tests.sh
)

for suite in "${suites[@]}"; do
    echo
    echo "========== $suite =========="
    bash "$scriptDir/$suite"
done

echo
echo "ALL BRAIN TEST SUITES PASSED"
