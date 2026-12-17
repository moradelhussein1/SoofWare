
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
    LC_ALL=C df -P -B1 / | LC_ALL=C awk '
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
