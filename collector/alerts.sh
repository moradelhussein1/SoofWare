#!/usr/bin/env bash

declare -A ALERT_STATE
declare -A ALERT_PENDING
declare -A ALERT_COUNT

ALERT_TEMP_STATUS="unknown"

ALERT_CONFIG="${SOOFWARE_THRESHOLDS_FILE:-$PROJECT_DIR/config/thresholds.json}"


emit_alert() {
    local severity="$1"
    local event="$2"
    local metric="$3"
    local value="$4"
    local threshold="$5"
    local message="$6"

    local timestamp json

    timestamp=$(get_timestamp)

    json=$(jq -cn \
        --arg timestamp "$timestamp" \
        --arg severity "$severity" \
        --arg event "$event" \
        --arg metric "$metric" \
        --argjson value "$value" \
        --argjson threshold "$threshold" \
        --arg message "$message" \
        '{
            timestamp: $timestamp,
            source: "collector",
            severity: $severity,
            event: $event,
            metric: $metric,
            value: $value,
            threshold: $threshold,
            message: $message
        }') || return 1

    printf '%s\n' "$json" >> "$DATA_DIR/alerts.log" ||
        return 1

    printf '[%s] [%s] %s\n' \
        "$timestamp" "$severity" "$message"
}


calculate_severity() {
    local value="$1"
    local warning="$2"
    local critical="$3"
    local hysteresis="$4"
    local direction="$5"
    local old="$6"

    LC_ALL=C awk \
        -v v="$value" \
        -v w="$warning" \
        -v c="$critical" \
        -v h="$hysteresis" \
        -v d="$direction" \
        -v s="$old" '
        BEGIN {
            if (d == "high") {
                if (v >= c || (s == 2 && v >= c-h))
                    print 2
                else if (v >= w || (s >= 1 && v >= w-h))
                    print 1
                else
                    print 0
            } else {
                if (v <= c || (s == 2 && v <= c+h))
                    print 2
                else if (v <= w || (s >= 1 && v <= w+h))
                    print 1
                else
                    print 0
            }
        }
    '
}


check_alert_metric() {
    local metric="$1"
    local value="$2"

    local rule warning critical hysteresis direction
    local old next required count
    local event message severity threshold

    if [[ "$value" == "null" ]]; then
        ALERT_COUNT[$metric]=0
        unset 'ALERT_PENDING[$metric]'
        return 0
    fi

    rule=$(jq -er --arg metric "$metric" '
        .[$metric] |
        [.warning, .critical, .hysteresis, .direction] |
        @tsv
    ' "$ALERT_CONFIG") || return 1

    read -r warning critical hysteresis direction <<< "$rule"

    old="${ALERT_STATE[$metric]:-0}"

    next=$(calculate_severity \
        "$value" "$warning" "$critical" \
        "$hysteresis" "$direction" "$old")

    if [[ "$next" == "$old" ]]; then
        ALERT_COUNT[$metric]=0
        unset 'ALERT_PENDING[$metric]'
        return 0
    fi

    if [[ "${ALERT_PENDING[$metric]:-}" == "$next" ]]; then
        count=$(( ${ALERT_COUNT[$metric]:-0} + 1 ))
    else
        ALERT_PENDING[$metric]="$next"
        count=1
    fi

    ALERT_COUNT[$metric]="$count"

    if (( next < old )); then
        required=$(jq -er '.recovery_samples' "$ALERT_CONFIG")
    elif (( next == 2 )); then
        required=$(jq -er '.critical_samples' "$ALERT_CONFIG")
    else
        required=$(jq -er '.warning_samples' "$ALERT_CONFIG")
    fi

    (( count >= required )) || return 0

    case "$metric" in
        cpu_percent)
            event="CPU_HIGH"
            message="يا عم ارحم المعالج، ده مش موتور توك توك!"
            ;;
        ram_percent)
            event="RAM_HIGH"
            message="إنت فاتح كل ده ليه يا بني؟"
            ;;
        disk_free_percent)
            event="DISK_LOW"
            message="زقوا يا جدعان، مفيش مكان!"
            ;;
        normalized_load)
            event="LOAD_HIGH"
            message="يا عم ارحم المعالج، ده مش موتور توك توك!"
            ;;
        temperature_c)
            event="TEMPERATURE_HIGH"
            message="حد يجيبلي مروحة بس!"
            ;;
        zombie_count)
            event="ZOMBIE_DETECTED"
            message="اللي خلص شغل يتفضل يمشي!"
            ;;
        swap_percent)
            event="SWAP_HIGH"
            message="خلصنا اللي معانا وبدأنا نستلف."
            ;;
        *)
            return 1
            ;;
    esac

    if (( next == 0 && old > 0 )); then
        severity="INFO"
        event="${event%_*}_RECOVERED"

        if [[ "$metric" == "cpu_percent" ]]; then
            message="أخيراً خدت نفسي، ربنا يهديك."
        else
            message="كانت غمة وربنا شالها."
        fi

        threshold=$(LC_ALL=C awk \
            -v w="$warning" -v h="$hysteresis" -v d="$direction" \
            'BEGIN {print (d == "high" ? w-h : w+h)}')

        emit_alert "$severity" "$event" "$metric" \
            "$value" "$threshold" "$message" || return 1

    elif (( next > old )); then

        if (( next == 2 )); then
            severity="CRITICAL"
            threshold="$critical"
        else
            severity="WARNING"
            threshold="$warning"
        fi

        emit_alert "$severity" "$event" "$metric" \
            "$value" "$threshold" "$message" || return 1
    fi

    ALERT_STATE[$metric]="$next"
    ALERT_COUNT[$metric]=0
    unset 'ALERT_PENDING[$metric]'
}


evaluate_alerts() {
    local metrics_json="$1"
    local metric value temperature

    touch "$DATA_DIR/alerts.log" || return 1

    temperature=$(jq -r '.temperature_c' <<< "$metrics_json")

    if [[ "$temperature" == "null" ]]; then
        if [[ "$ALERT_TEMP_STATUS" != "unavailable" ]]; then
            emit_alert "INFO" "TEMPERATURE_UNAVAILABLE" \
                "temperature_c" "null" "null" \
                "الترمومتر ضاع يا جدعان." || return 1

            ALERT_TEMP_STATUS="unavailable"
        fi
    else
        ALERT_TEMP_STATUS="available"
    fi

    for metric in \
        cpu_percent \
        ram_percent \
        disk_free_percent \
        normalized_load \
        temperature_c \
        zombie_count \
        swap_percent
    do

        if [[ "$metric" == "normalized_load" ]]; then
            value=$(jq -r '
                if (.load_1m | type) == "number"
                    and (.cpu_cores | type) == "number"
                    and .cpu_cores > 0
                then .load_1m / .cpu_cores
                else null
                end
            ' <<< "$metrics_json")
        else
            value=$(jq -r --arg metric "$metric" \
                '.[$metric]' <<< "$metrics_json")
        fi

        check_alert_metric "$metric" "$value" || return 1

    done
}
