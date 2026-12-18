#!/usr/bin/env bash

COLLECTOR_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$COLLECTOR_DIR")"

DATA_DIR="${SOOFWARE_DATA_DIR:-$PROJECT_DIR/data}"

source "$COLLECTOR_DIR/metrics.sh"
source "$COLLECTOR_DIR/processes.sh"
source "$COLLECTOR_DIR/alerts.sh"

HISTORY_HEADER="timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users"


initialize_data_directory() {
    mkdir -p "$DATA_DIR" || return 1

    if [[ ! -s "$DATA_DIR/history.csv" ]]; then
        printf '%s\n' "$HISTORY_HEADER" \
            > "$DATA_DIR/history.csv"
    fi
}


write_atomic_json() {
    local filename="$1"
    local json="$2"
    local temp_file

    temp_file=$(mktemp "$DATA_DIR/.${filename}.XXXXXX") ||
        return 1

    if jq -e '
        if type == "object"
        then .
        else error("Expected JSON object")
        end
    ' <<< "$json" > "$temp_file" &&
        chmod 644 "$temp_file" &&
        mv -f "$temp_file" "$DATA_DIR/$filename"; then

        return 0
    fi

    rm -f "$temp_file"
    return 1
}


append_history() {
    local json="$1"
    local row

    row=$(jq -r '
        [
            .timestamp,
            .hostname,
            .username,
            .cpu_percent,
            .ram_percent,
            .disk_free_percent,
            .load_1m,
            .load_5m,
            .load_15m,
            .network_rx_bps,
            .network_tx_bps,
            .temperature_c,
            .zombie_count,
            .swap_percent,
            .uptime_seconds,
            .cpu_cores,
            .total_processes,
            .running_processes,
            .logged_in_users
        ] | @csv
    ' <<< "$json") || return 1

    printf '%s\n' "$row" >> "$DATA_DIR/history.csv"
}
collect_processes() {
    local timestamp top_cpu top_ram

    timestamp=$(get_timestamp)

    top_cpu=$(get_top_cpu_processes) || return 1
    top_ram=$(get_top_ram_processes) || return 1

    jq -n \
        --arg timestamp "$timestamp" \
        --argjson top_cpu "$top_cpu" \
        --argjson top_ram "$top_ram" \
        '{
            timestamp: $timestamp,
            top_cpu: $top_cpu,
            top_ram: $top_ram
        }'
}


update_processes_file() {
    local processes_json

    processes_json=$(collect_processes) || return 1

    write_atomic_json "processes.json" "$processes_json"
}
collect_metrics() {
    local timestamp hostname username
    local cpu ram disk
    local load1 load5 load15
    local rx tx temperature zombies
    local swap uptime cores
    local total running users

    # System identity
    hostname=$(get_hostname)
    username="${SOOFWARE_MONITORING_USER:-$(id -un)}"

    # Resource metrics
    cpu=$(get_cpu_usage || true)
    ram=$(get_ram_usage || true)
    disk=$(get_disk_free || true)

    # Load averages
    read -r load1 load5 load15 <<< \
        "$(get_load_averages || true)"

    # Network traffic
    read -r rx tx <<< \
        "$(get_network_rates || true)"

    # Temperature and zombie processes
    temperature=$(get_cpu_temperature || true)
    zombies=$(get_zombie_count || true)

    # Additional system metrics
    swap=$(get_swap_usage || true)
    uptime=$(get_uptime_seconds || true)
    cores=$(get_cpu_cores || true)

    read -r total running <<< \
        "$(get_process_counts || true)"

    users=$(get_logged_in_users || true)

    timestamp=$(get_timestamp)

    # Generate JSON according to DATA_CONTRACTS.md
    jq -n \
        --arg timestamp "$timestamp" \
        --arg hostname "$hostname" \
        --arg username "$username" \
        --arg cpu "$cpu" \
        --arg ram "$ram" \
        --arg disk "$disk" \
        --arg load1 "$load1" \
        --arg load5 "$load5" \
        --arg load15 "$load15" \
        --arg rx "$rx" \
        --arg tx "$tx" \
        --arg temperature "$temperature" \
        --arg zombies "$zombies" \
        --arg swap "$swap" \
        --arg uptime "$uptime" \
        --arg cores "$cores" \
        --arg total "$total" \
        --arg running "$running" \
        --arg users "$users" \
        '
        def num:
            try tonumber catch null;

        def percent:
            num |
            if . != null and . >= 0 and . <= 100
            then .
            else null
            end;

        {
            timestamp: $timestamp,
            hostname: $hostname,
            username: $username,
            cpu_percent: ($cpu | percent),
            ram_percent: ($ram | percent),
            disk_free_percent: ($disk | percent),
            load_1m: ($load1 | num),
            load_5m: ($load5 | num),
            load_15m: ($load15 | num),
            network_rx_bps: ($rx | num),
            network_tx_bps: ($tx | num),
            temperature_c: ($temperature | num),
            zombie_count: ($zombies | num),
            swap_percent: ($swap | percent),
            uptime_seconds: ($uptime | num),
            cpu_cores: ($cores | num),
            total_processes: ($total | num),
            running_processes: ($running | num),
            logged_in_users: ($users | num)
        }
        '
}
collect_once() {
    local metrics_json

    initialize_data_directory || return 1

    metrics_json=$(collect_metrics) || return 1

    write_atomic_json "metrics.json" "$metrics_json" ||
        return 1

    append_history "$metrics_json" || return 1

    update_processes_file || return 1

    evaluate_alerts "$metrics_json" || return 1

    return 0
}
collector_shutdown() {
    trap '' INT TERM

    emit_alert "INFO" "COLLECTOR_STOPPED" "system" \
        null null "هو أنا اتنسيت ولا إيه؟" || exit 1

    echo "رامبو راح يريح شوية!"
    exit 0
}


collector_main() {
    local interval="${SOOFWARE_COLLECTION_INTERVAL:-5}"
    local started elapsed remaining
    local lock_fd

    if [[ ! "$interval" =~ ^[1-9][0-9]*$ ]]; then
        echo "Invalid collection interval" >&2
        return 1
    fi

    initialize_data_directory || return 1

    # Prevent multiple collectors from running
    exec {lock_fd}>"$DATA_DIR/.collector.lock" || return 1

    if ! flock -n "$lock_fd"; then
        echo "رامبو شغال أصلا يا معلم!" >&2
        return 1
    fi

    trap 'collector_shutdown' INT TERM

    emit_alert "INFO" "SYSTEM_STARTED" "system" \
        null null "صباح الفل يا رجالة، فتحنا المحل." ||
        return 1

    echo "=================================="
    echo "       SoofWare - Collector"
    echo "=================================="
    echo "رامبو صحي وبدأ يراقب الجهاز!"
    echo "Collection interval: ${interval}s"
    echo "Data directory: $DATA_DIR"
    echo "=================================="

    while true; do
        started=$SECONDS

        if collect_once; then
            echo "[$(get_timestamp)] رامبو سجل قراءة جديدة"
        else
            echo "[$(get_timestamp)] رامبو حصلتله مشكلة في القراءة" >&2
        fi

        elapsed=$((SECONDS - started))
        remaining=$((interval - elapsed))

        if (( remaining > 0 )); then
            sleep "$remaining"
        else
            sleep 1
        fi
    done
}


if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    collector_main "$@"
fi
