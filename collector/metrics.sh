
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
