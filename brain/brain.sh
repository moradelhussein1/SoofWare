#!/bin/bash

# BRN-01: Historical data validation

historyFile="${1:-data/history.csv}"

if [ ! -f "$historyFile" ]; then
    echo "Error: History file not found." >&2
    exit 1
fi

if [ ! -r "$historyFile" ]; then
    echo "Error: History file is not readable." >&2
    exit 1
fi

if [ ! -s "$historyFile" ]; then
    echo "Error: History file is empty." >&2
    exit 1
fi

expectedHeader="timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"

# BRN-02: Historical baseline mode
if [ "${2:-}" = "--baseline" ]; then
    scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
    baselineNow=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%Y-%m-%dT%H:%M:%SZ) || exit 1

    baselineStats=$(
        set -o pipefail
        bash "$0" "$historyFile" --validate-only |
        LC_ALL=C awk -F, -v now="$baselineNow" -f "$scriptDir/baseline.awk"
    ) || exit 1

    printf "%s\n" "$baselineStats"
    exit 0
fi

# BRN-03: Moving average mode
if [ "${2:-}" = "--moving-average" ]; then
    scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
    window=${BRAIN_MA_WINDOW:-12}

    if [[ ! $window =~ ^[1-9][0-9]{0,3}$ ]]; then
        echo "Error: Invalid moving average window." >&2
        exit 1
    fi

    movingNow=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%Y-%m-%dT%H:%M:%SZ) || exit 1

    movingStats=$(
        set -o pipefail
        bash "$0" "$historyFile" --validate-only |
        LC_ALL=C awk -F, -v window="$window" -v now="$movingNow" -f "$scriptDir/moving_average.awk"
    ) || exit 1

    printf "%s\n" "$movingStats"
    exit 0
fi

# BRN-04: Linear trend mode
if [ "${2:-}" = "--trend" ]; then
    scriptDir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd) || exit 1
    window=${BRAIN_TREND_WINDOW:-12}

    if [[ ! $window =~ ^[1-9][0-9]{0,3}$ ]]; then
        echo "Error: Invalid trend window." >&2
        exit 1
    fi

    trendNow=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%Y-%m-%dT%H:%M:%SZ) || exit 1

    # BRN-05: Read configurable thresholds

    configFile="$scriptDir/../config/thresholds.json"

    if [ ! -r "$configFile" ]; then
        echo "Error: Threshold configuration unavailable." >&2
        exit 1
    fi

    thresholds=$(jq -er '
        [.cpu_percent, .ram_percent, .disk_free_percent]
        | map(
            select(
                (.warning | type) == "number" and
                (.critical | type) == "number" and
                .warning >= 0 and .warning <= 100 and
                .critical >= 0 and .critical <= 100 and
                (
                    (.direction == "high" and .warning < .critical) or
                    (.direction == "low" and .warning > .critical)
                )
            )
        )
        | select(length == 3)
        | map([.warning, .critical, .direction] | join(","))
        | join(";")
    ' "$configFile") || {
        echo "Error: Invalid threshold configuration." >&2
        exit 1
    }

    trendStats=$(
        set -o pipefail
        bash "$0" "$historyFile" --validate-only |
        LC_ALL=C awk -F, \
            -v window="$window" \
            -v now="$trendNow" \
            -v thresholds="$thresholds" \
            -f "$scriptDir/trend.awk"
    ) || exit 1

    printf "%s\n" "$trendStats"
    exit 0
fi

checkFreshness=1
case "${2:-}" in
    --validate-only) checkFreshness=0 ;;
    "") ;;
    *) echo "Error: Unknown option." >&2; exit 1 ;;
esac
now=""
cutoff=""
if [ "$checkFreshness" -eq 1 ]; then
    staleSeconds=${BRAIN_STALE_SECONDS:-15}
    if [[ ! $staleSeconds =~ ^[1-9][0-9]{0,5}$ ]]; then
        echo "Error: Invalid stale timeout." >&2
        exit 1
    fi
    referenceEpoch=$(date -u -d "${BRAIN_REFERENCE_TIME:-now}" +%s) || exit 1
    now=$(date -u -d "@$referenceEpoch" +%Y-%m-%dT%H:%M:%SZ) || exit 1
    cutoff=$(date -u -d "@$((referenceEpoch - staleSeconds))" +%Y-%m-%dT%H:%M:%SZ) || exit 1
fi
LC_ALL=C awk -F, -v OFS="," -v checkFreshness="$checkFreshness" -v now="$now" -v cutoff="$cutoff" -v expected="$expectedHeader" '

function validTimestamp(t, y, m, d, h, mi, s, days) {
    if (t !~ /^[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z$/)
        return 0

    y = substr(t, 1, 4) + 0
    m = substr(t, 6, 2) + 0
    d = substr(t, 9, 2) + 0
    h = substr(t, 12, 2) + 0
    mi = substr(t, 15, 2) + 0
    s = substr(t, 18, 2) + 0

    if (y < 1 || m < 1 || m > 12)
        return 0

    days = 31

    if (m == 4 || m == 6 || m == 9 || m == 11)
        days = 30

    if (m == 2) {
        days = 28
        if (y % 400 == 0 || (y % 4 == 0 && y % 100 != 0))
            days = 29
    }

    return d >= 1 && d <= days && h <= 23 && mi <= 59 && s <= 59
}

function isNumber(value) {
    return value ~ /^-?[0-9]+([.][0-9]+)?$/
}

function reject(reason) {
    rejected++
    print "Rejected row " NR " - " reason > "/dev/stderr"
}

{
    sub(/\r$/, "")
}

NR == 1 {
    if ($0 != expected) {
        print "Error: Invalid CSV header." > "/dev/stderr"
        exit 1
    }

    headerOK = 1
    print
    next
}

{
    if (NF != 19) {
        reject("Incorrect number of columns")
        next
    }

    if ($1 ~ /^"[^"]+"$/) {
        sub(/^"/, "", $1)
        sub(/"$/, "", $1)
    }

    if (!validTimestamp($1)) {
        reject("Invalid timestamp")
        next
    }

    rowValid = 1

    for (i = 4; i <= 19; i++) {
        if ($i == "")
            continue

        if (!isNumber($i)) {
            rowValid = 0
            break
        }

        if (i == 4 || i == 5 || i == 6 || i == 14) {
            if ($i < 0 || $i > 100) {
                rowValid = 0
                break
            }
        }

        if (i != 12 && $i < 0) {
            rowValid = 0
            break
        }

        if (i == 13 || i >= 16) {
            if ($i != int($i)) {
                rowValid = 0
                break
            }
        }
    }

    if (!rowValid) {
        reject("Invalid numeric field")
        next
    }

    if (checkFreshness && $1 > now) {
        reject("Future timestamp")
        next
    }
    if (checkFreshness && $1 >= cutoff) {
        if ($4 != "") freshCPU = 1
        if ($5 != "") freshRAM = 1
        if ($6 != "") freshDisk = 1
    }
    accepted++

    if ($4 != "" || $5 != "" || $6 != "")
        usable++

    print
}

END {
    if (!headerOK)
        exit 1

    print "Accepted rows: " (accepted + 0) > "/dev/stderr"
    print "Rejected rows: " (rejected + 0) > "/dev/stderr"

    if (checkFreshness && usable > 0) {
        print "Fresh metrics: CPU=" (freshCPU+0) " RAM=" (freshRAM+0) " Disk=" (freshDisk+0) > "/dev/stderr"
        if (!freshCPU && !freshRAM && !freshDisk) {
            print "Error: All prediction metrics are stale." > "/dev/stderr"
            exit 1
        }
    }
    if (usable == 0) {
        print "No usable CPU, RAM or disk measurements." > "/dev/stderr"
        exit 1
    }
}

' "$historyFile"
