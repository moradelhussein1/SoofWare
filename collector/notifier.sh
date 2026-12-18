#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

DATA_DIR="${SOOFWARE_DATA_DIR:-$PROJECT_DIR/data}"
CONFIG_FILE="${SOOFWARE_THRESHOLDS_FILE:-$PROJECT_DIR/config/thresholds.json}"

declare -A LAST_SENT

if ! command -v notify-send >/dev/null 2>&1; then
    echo "notify-send is not installed." >&2
    exit 1
fi

COOLDOWN=$(jq -er '
    .notification_cooldown_seconds |
    select(type == "number" and . >= 0 and floor == .)
' "$CONFIG_FILE") || exit 1

echo "رامبو فتح ودانه ومستني التنبيهات!"
echo "Notification cooldown: ${COOLDOWN}s"

tail -q -n 0 -F \
    "$DATA_DIR/alerts.log" \
    "$DATA_DIR/guard_alerts.log" 2>/dev/null |

while IFS= read -r line; do

    fields=$(jq -er '
        select(
            (.source | type) == "string" and
            (.event | type) == "string" and
            (.severity | type) == "string" and
            (.message | type) == "string"
        ) |
        [.source, .event, .severity, .message] |
        @tsv
    ' <<< "$line") || continue

    IFS=$'\t' read -r source event severity message <<< "$fields"

    key="${source}:${event}:${severity}"
    now=$SECONDS

    previous="${LAST_SENT[$key]:-}"

    if [[ -n "$previous" ]] &&
        (( now - previous < COOLDOWN )); then
        continue
    fi

    case "$severity" in
        CRITICAL)
            urgency="critical"
            ;;
        WARNING|INFO)
            urgency="normal"
            ;;
        *)
            continue
            ;;
    esac

    if notify-send \
        -a "SoofWare" \
        -u "$urgency" \
        -- "RAMbo | $severity" "$message"; then

        LAST_SENT[$key]="$now"
        echo "Notification sent: $event"
    else
        echo "Desktop notification unavailable" >&2
    fi

done
