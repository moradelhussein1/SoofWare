#!/usr/bin/env bash

get_top_processes() {
    local sort_field="$1"

    case "$sort_field" in
        pcpu|pmem) ;;
        *) return 1 ;;
    esac

    (
        export LC_ALL=C

        exec ps --deselect -p "$BASHPID" \
            -o pid=,pcpu=,pmem=,comm= \
            --sort="-$sort_field"
    ) |
    awk 'NR <= 5' |
    jq -Rn '
        [
            inputs |
            capture(
                "^\\s*(?<pid>[0-9]+)\\s+(?<cpu>[0-9.]+)\\s+(?<ram>[0-9.]+)\\s+(?<name>.+)$"
            ) |
            {
                pid: (.pid | tonumber),
                name: .name,
                cpu_percent: (.cpu | tonumber),
                ram_percent: (.ram | tonumber)
            }
        ]
    '
}


get_top_cpu_processes() {
    get_top_processes pcpu
}


get_top_ram_processes() {
    get_top_processes pmem
}
