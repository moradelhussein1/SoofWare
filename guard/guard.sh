#!/usr/bin/env bash

set -uo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" &&
    pwd) || exit 1

PROJECT_DIR=$(dirname "$SCRIPT_DIR")

DATA_DIR="${GUARD_DATA_DIR:-$PROJECT_DIR/data}"

export GUARD_STATE_DIR="${GUARD_STATE_DIR:-$PROJECT_DIR/.runtime/guard}"

INTERVAL="${GUARD_INTERVAL:-5}"

source "$SCRIPT_DIR/checks.sh"

mkdir -p "$DATA_DIR" "$GUARD_STATE_DIR" || exit 1

STATUS_FILE="$DATA_DIR/guard_status.json"
ALERTS_FILE="$DATA_DIR/guard_alerts.log"

touch "$ALERTS_FILE" || exit 1

# Prevent multiple Guard instances using the same state
exec 9>"$GUARD_STATE_DIR/guard.lock" || exit 1

flock -n 9 || {
    echo "Guard Dog is already running."
    exit 1
}

declare -A LAST_STATUS
declare -A LAST_KNOWN_STATUS

get_timestamp() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}

classify_array() {
    local value="$1"
    local severity="$2"

    if ! jq -e 'type == "array"' \
        <<< "$value" >/dev/null 2>&1; then

        echo "UNAVAILABLE"

    elif jq -e 'length > 0' \
        <<< "$value" >/dev/null; then

        echo "$severity"

    else

        echo "OK"

    fi
}

write_guard_alert() {
    local severity="$1"
    local event="$2"
    local message="$3"
    local timestamp

    timestamp=$(get_timestamp)

    jq -cn \
        --arg timestamp "$timestamp" \
        --arg severity "$severity" \
        --arg event "$event" \
        --arg message "$message" \
        '{
            timestamp: $timestamp,
            source: "guard",
            severity: $severity,
            event: $event,
            message: $message
        }' >> "$ALERTS_FILE" || return 1

    echo "[$timestamp] [$severity] $message"
}

check_transition() {
    local check="$1"
    local status="$2"

    local previous="${LAST_STATUS[$check]:-OK}"
    local last_known="${LAST_KNOWN_STATUS[$check]:-OK}"

    local event
    local message

    if [[ "$status" == "UNAVAILABLE" ]]; then

        if [[ "$previous" != "UNAVAILABLE" ]]; then
            write_guard_alert "INFO" \
                "${check^^}_UNAVAILABLE" \
                "مش شايف اللي بيحصل يا جدعان!" ||
                return 1
        fi

    elif [[ "$status" != "$last_known" ]]; then

        if [[ "$status" == "OK" ]]; then

            write_guard_alert "INFO" \
                "${check^^}_RECOVERED" \
                "الحمد لله، عدت على خير!" ||
                return 1

        else

            case "$check" in

                failed_logins)
                    event="FAILED_LOGINS"
                    message="مين اللي بيجرب المفتاح في الباب؟"
                    ;;

                listening_ports)
                    event="NEW_PORT"
                    message="مين اللي فتح الباب ده؟"
                    ;;

                processes)
                    event="SUSPICIOUS_PROCESS"
                    message="الواد ده أنا مش مستريحله!"
                    ;;

                file_integrity)
                    event="FILE_MODIFIED"
                    message="مين اللي لعب في حاجتي؟!"
                    ;;

                *)
                    return 1
                    ;;

            esac

            write_guard_alert "$status" \
                "$event" "$message" || return 1

        fi

    fi

    LAST_STATUS[$check]="$status"

    if [[ "$status" != "UNAVAILABLE" ]]; then
        LAST_KNOWN_STATUS[$check]="$status"
    fi
}

collect_guard_status() {
    local failed_logins
    local ports processes files
    local login_status port_status
    local process_status integrity_status
    local overall="OK"
    local active_threats=0
    local unavailable=0
    local status
    local temporary

    failed_logins=$(get_failed_logins) ||
        failed_logins=null

    ports=$(get_new_listening_ports) ||
        ports=null

    processes=$(get_suspicious_processes) ||
        processes=null

    files=$(get_modified_files) ||
        files=null

    login_status=$(classify_failed_logins "$failed_logins")

    port_status=$(classify_array "$ports" "WARNING")

    process_status=$(classify_array "$processes" "WARNING")

    integrity_status=$(classify_array "$files" "CRITICAL")

    for status in \
        "$login_status" \
        "$port_status" \
        "$process_status" \
        "$integrity_status"
    do

        case "$status" in

            CRITICAL)
                overall="CRITICAL"
                active_threats=$((active_threats + 1))
                ;;

            WARNING)
                if [[ "$overall" != "CRITICAL" ]]; then
                    overall="WARNING"
                fi

                active_threats=$((active_threats + 1))
                ;;

            UNAVAILABLE)
                unavailable=$((unavailable + 1))
                ;;

        esac

    done

    if [[ "$overall" == "OK" ]] &&
        (( unavailable > 0 )); then

        overall="UNAVAILABLE"

    fi

    temporary=$(mktemp "$DATA_DIR/.guard.XXXXXX") ||
        return 1

    if ! jq -n \
        --arg timestamp "$(get_timestamp)" \
        --arg status "$overall" \
        --argjson active_threats "$active_threats" \
        --argjson failed_logins "$failed_logins" \
        --argjson ports "$ports" \
        --argjson processes "$processes" \
        --argjson files "$files" \
        --arg login_status "$login_status" \
        --arg port_status "$port_status" \
        --arg process_status "$process_status" \
        --arg integrity_status "$integrity_status" \
        '{
            timestamp: $timestamp,
            status: $status,
            active_threats: $active_threats,
            failed_logins: $failed_logins,
            new_listening_ports: ($ports // []),
            suspicious_processes: ($processes // []),
            modified_files: ($files // []),
            checks: {
                failed_logins: $login_status,
                listening_ports: $port_status,
                processes: $process_status,
                file_integrity: $integrity_status
            }
        }' > "$temporary"; then

        rm -f -- "$temporary"
        return 1

    fi

    chmod 644 "$temporary" || {
        rm -f -- "$temporary"
        return 1
    }

    mv -f -- "$temporary" "$STATUS_FILE" || return 1

    check_transition "failed_logins" "$login_status"

    check_transition "listening_ports" "$port_status"

    check_transition "processes" "$process_status"

    check_transition "file_integrity" "$integrity_status"

    echo "[$(get_timestamp)] Guard: $overall | Active threats: $active_threats"
}

main() {

    initialize_port_baseline ||
        echo "Port baseline unavailable."

    initialize_integrity_baseline ||
        echo "Integrity baseline unavailable."

    if [[ "${1:-}" == "--once" ]]; then
        collect_guard_status
        return
    fi

    echo "===================================="
    echo "      SoofWare - Guard Dog"
    echo "===================================="
    echo "رامبو فتح عينه ومحدش هيعدي من قدامه!"
    echo "Monitoring interval: ${INTERVAL}s"
    echo "===================================="

    trap 'echo "رامبو خلص الوردية!"; exit 0' INT TERM

    while true; do

        collect_guard_status ||
            echo "Guard collection failed."

        sleep "$INTERVAL"

    done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
