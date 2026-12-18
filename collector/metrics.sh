
#!/bin/bash

# SoofWare - System Metrics Collection
# Owner: Morad


# Read total and idle CPU time from /proc/stat
read_cpu_times() {
    awk '/^cpu / {
        total = $2 + $3 + $4 + $5 + $6 + $7 + $8 + $9
        idle = $5 + $6

        printf "%.0f %.0f\n", total, idle
        exit
    }' /proc/stat
}


# Calculate CPU usage percentage
get_cpu_usage() {
    local total1 idle1
    local total2 idle2
    local total_diff idle_diff

    # First reading
    read -r total1 idle1 < <(read_cpu_times) || return 1

    # Wait for CPU counters to change
    sleep 1

    # Second reading
    read -r total2 idle2 < <(read_cpu_times) || return 1

    # Calculate differences
    total_diff=$((total2 - total1))
    idle_diff=$((idle2 - idle1))

    # Validate the measurements
    if (( total_diff <= 0 || idle_diff < 0 || idle_diff > total_diff )); then
        return 1
    fi

    # Calculate CPU usage percentage
    LC_ALL=C awk -v total="$total_diff" -v idle="$idle_diff" \
        'BEGIN {
            printf "%.2f\n", ((total - idle) / total) * 100
        }'
}

# Calculate RAM usage percentage
get_ram_usage() {
    LC_ALL=C awk '
        /^MemTotal:/ {
            total = $2
        }

        /^MemAvailable:/ {
            available = $2
            available_found = 1
        }

        END {
            if (total <= 0 || !available_found ||
                available < 0 || available > total) {
                exit 1
            }

            used = total - available

            printf "%.2f\n", (used / total) * 100
        }
    ' /proc/meminfo
}

# Calculate available disk space percentage
get_disk_free() {
    LC_ALL=C df -P -B1 "${SOOFWARE_DISK_PATH:-/}" | LC_ALL=C awk '
        NR == 2 {
            used = $3
            available = $4
            found = 1
        }

        END {
            total = used + available

            if (!found || total <= 0 ||
                available < 0 || used < 0) {
                exit 1
            }

            printf "%.2f\n", (available / total) * 100
        }
    '
}


# Calculate disk usage percentage
get_disk_usage() {
    local free_percent

    free_percent=$(get_disk_free) || return 1

    LC_ALL=C awk -v free="$free_percent" \
        'BEGIN {
            printf "%.2f\n", 100 - free
        }'
}

# Read 1-minute, 5-minute and 15-minute load averages
get_load_averages() {
    LC_ALL=C awk '
        NR == 1 {
            if (NF < 3 ||
                $1 !~ /^[0-9]+([.][0-9]+)?$/ ||
                $2 !~ /^[0-9]+([.][0-9]+)?$/ ||
                $3 !~ /^[0-9]+([.][0-9]+)?$/) {
                exit 1
            }

            printf "%.2f %.2f %.2f\n", $1, $2, $3
        }
    ' /proc/loadavg
}


# Return the number of online logical CPUs
get_cpu_cores() {
    getconf _NPROCESSORS_ONLN
}


# Calculate normalized 1-minute load
get_normalized_load() {
    local load1 load5 load15 cores

    read -r load1 load5 load15 < <(get_load_averages) || return 1

    cores=$(get_cpu_cores) || return 1

    if [[ ! "$cores" =~ ^[1-9][0-9]*$ ]]; then
        return 1
    fi

    LC_ALL=C awk -v load="$load1" -v cores="$cores" '
        BEGIN {
            printf "%.2f\n", load / cores
        }
    '
}

# Automatically detect the default network interface
get_network_interface() {
    if [[ -n "${SOOFWARE_NET_IFACE:-}" ]]; then
        printf "%s\n" "$SOOFWARE_NET_IFACE"
        return 0
    fi

    ip -4 route show default | awk '
        {
            for (i = 1; i <= NF; i++) {
                if ($i == "dev" && i < NF) {
                    print $(i + 1)
                    exit
                }
            }
        }
    '
}


# Read timestamp, received bytes and transmitted bytes
read_network_counters() {
    local interface="$1"
    local timestamp

    read -r timestamp _ < /proc/uptime || return 1

    LC_ALL=C awk -F ':' \
        -v iface="$interface" \
        -v timestamp="$timestamp" '
        NF == 2 {
            name = $1
            gsub(/[[:space:]]/, "", name)

            if (name == iface) {
                counters = $2
                sub(/^[[:space:]]+/, "", counters)
                split(counters, fields, /[[:space:]]+/)

                if (fields[1] !~ /^[0-9]+$/ ||
                    fields[9] !~ /^[0-9]+$/) {
                    exit 1
                }

                printf "%s %s %s\n",
                    timestamp, fields[1], fields[9]

                found = 1
                exit
            }
        }

        END {
            if (!found) exit 1
        }
    ' /proc/net/dev
}


# Calculate network receive and transmit rates in Bytes/sec
get_network_rates() {
    local interface
    local time1 rx1 tx1
    local time2 rx2 tx2

    interface=$(get_network_interface) || return 1

    [[ -n "$interface" ]] || return 1

    # First measurement
    read -r time1 rx1 tx1 \
        < <(read_network_counters "$interface") || return 1

    sleep 1

    # Second measurement
    read -r time2 rx2 tx2 \
        < <(read_network_counters "$interface") || return 1

    LC_ALL=C awk \
        -v t1="$time1" -v t2="$time2" \
        -v rx1="$rx1" -v rx2="$rx2" \
        -v tx1="$tx1" -v tx2="$tx2" '
        BEGIN {
            elapsed = t2 - t1

            if (elapsed <= 0 || rx2 < rx1 || tx2 < tx1) {
                exit 1
            }

            rx_rate = (rx2 - rx1) / elapsed
            tx_rate = (tx2 - tx1) / elapsed

            printf "%.2f %.2f\n", rx_rate, tx_rate
        }
    '
}
get_native_temperature() {
    local hw driver label raw file

    for hw in /sys/class/hwmon/hwmon*; do
        [[ -r "$hw/name" ]] || continue
        driver=$(cat "$hw/name")

        case "$driver" in
            coretemp|k10temp) ;;
            *) continue ;;
        esac

        for file in "$hw"/temp*_label; do
            [[ -r "$file" ]] || continue
            label=$(cat "$file")

            case "$label" in
                "Package id "*|Tdie) ;;
                *) continue ;;
            esac

            [[ -r "${file%_label}_input" ]] || continue
            raw=$(cat "${file%_label}_input")

            [[ "$raw" =~ ^-?[0-9]+$ ]] || continue

            LC_ALL=C awk -v t="$raw" \
                'BEGIN {printf "%.2f\n", t / 1000}'

            return 0
        done
    done

    return 1
}
read_host_status() {
    local now

    [[ -n "${SOOFWARE_HOST_STATUS_FILE:-}" ]] || return 1
    [[ -r "$SOOFWARE_HOST_STATUS_FILE" ]] || return 1

    now=$(date +%s)

    jq -ce --argjson now "$now" '
        select(type == "object") |
        select((.timestamp | type) == "number") |
        select(
            ($now - .timestamp) >= -5 and
            ($now - .timestamp) <= 15
        )
    ' "$SOOFWARE_HOST_STATUS_FILE"
}


get_host_temperature() {
    local result payload temp timestamp now age
    local vbox_path

    if [[ -n "${SOOFWARE_HOST_STATUS_FILE:-}" ]]; then

        result=$(read_host_status) || return 1

        payload=$(jq -er '
            .temperature_payload |
            select(type == "string")
        ' <<< "$result") || return 1

    else

        vbox_path=$(command -v VBoxControl) || return 1

        result=$(timeout 2s sudo -n "$vbox_path" \
            guestproperty get \
            /SoofWare/HostTemperature 2>/dev/null) ||
            return 1

        payload=$(printf '%s\n' "$result" |
            sed -n 's/^Value: //p')

    fi

    [[ "$payload" =~ ^(-?[0-9]+([.][0-9]+)?)\|([0-9]{10})$ ]] ||
        return 1

    temp="${BASH_REMATCH[1]}"
    timestamp="${BASH_REMATCH[3]}"

    now=$(date +%s)
    age=$((now - 10#$timestamp))

    if (( age < -5 || age > 15 )); then
        return 1
    fi

    printf '%s\n' "$temp"
}



read_cpu_temperature() {
    local temp

    if temp=$(get_native_temperature); then
        printf '%s native\n' "$temp"

    elif temp=$(get_host_temperature); then
        printf '%s host\n' "$temp"

    else
        printf 'null unavailable\n'
    fi
}


get_cpu_temperature() {
    local temp source

    read -r temp source <<< "$(read_cpu_temperature)"

    printf '%s\n' "$temp"
}
get_zombie_count() {
    ps -eo stat= | awk '
        $1 ~ /^Z/ {count++}
        END {print count+0}
    '
}
get_swap_usage() {
    LC_ALL=C awk '
        /^SwapTotal:/ {total = $2}
        /^SwapFree:/  {free = $2}
        END {
            if (total > 0)
                printf "%.2f\n", (total-free)*100/total
            else
                print "null"
        }
    ' /proc/meminfo
}
get_uptime_seconds() {
    awk '{printf "%d\n", $1}' /proc/uptime
}
get_process_counts() {
    ps -eo stat= | awk '
        {
            total++
            if ($1 ~ /^R/)
                running++
        }
        END {
            printf "%d %d\n", total, running
        }
    '
}
get_logged_in_users() {
    local result users

    if [[ -n "${SOOFWARE_HOST_STATUS_FILE:-}" ]]; then

        result=$(read_host_status) || {
            printf 'null\n'
            return 0
        }

        jq -r '
            .logged_in_users |
            if type == "number" and . >= 0 and floor == .
            then .
            else null
            end
        ' <<< "$result"

        return
    fi

    if [[ -n "${SOOFWARE_UTMP_PATH:-}" ]]; then

        [[ -f "$SOOFWARE_UTMP_PATH" &&
           -r "$SOOFWARE_UTMP_PATH" ]] || {
            printf 'null\n'
            return 0
        }

        users=$(who "$SOOFWARE_UTMP_PATH") || {
            printf 'null\n'
            return 0
        }

    else

        users=$(who) || {
            printf 'null\n'
            return 0
        }

    fi

    printf '%s\n' "$users" | awk '
        NF { users[$1] = 1 }
        END { print length(users) }
    '
}
get_timestamp() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}
get_hostname() {
    printf '%s\n' "${SOOFWARE_HOSTNAME:-$(hostname)}"
}
