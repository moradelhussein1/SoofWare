#!/usr/bin/env bash

cd "$(dirname "${BASH_SOURCE[0]}")"

show_metrics() {
    jq '{
        cpu_percent,
        ram_percent,
        disk_free_percent,
        temperature_c,
        zombie_count,
        network_rx_bps,
        network_tx_bps
    }' data/metrics.json
}

while true; do

    echo ""
    echo "===================================="
    echo "      SoofWare - RAMbo Live Demo"
    echo "===================================="
    echo "1. CPU Stress Test"
    echo "2. RAM Stress Test"
    echo "3. Disk Storage Test"
    echo "4. Zombie Process Test"
    echo "5. Network Activity Test"
    echo "6. Show Current Metrics"
    echo "0. Exit"
    echo "===================================="

    read -rp "Choose a test: " choice

    case "$choice" in

        1)
            echo "نشوف مين هادد حيل المعالج!"
            stress-ng --cpu 2 --cpu-load 50 \
                --timeout 20s --metrics-brief
            ;;

        2)
            echo "رامبو بيختبر الرامات!"

            available=$(awk '/MemAvailable:/ {print $2}' /proc/meminfo)

            if (( available < 1048576 )); then
                echo "Not enough available memory."
                continue
            fi

            stress-ng --vm 1 --vm-bytes 512M \
                --vm-keep --timeout 25s
            ;;

        3)
            echo "زقوا يا جدعان، رامبو محتاج مكان!"

            (
                available=$(df -Pk . | awk 'NR==2 {print $4}')

                if (( available < 2097152 )); then
                    echo "Not enough disk space."
                    exit 1
                fi

                file=$(mktemp "$PWD/.demo-disk.XXXXXX") || exit 1
                trap 'rm -f -- "$file"' EXIT
                trap 'exit 130' INT
                trap 'exit 143' TERM

                dd if=/dev/zero of="$file" \
                    bs=1M count=512 \
                    conv=fsync status=progress

                echo "Temporary file created."
                sleep 20
            )

            echo "Disk test finished."
            ;;

        4)
            echo "اللي خلص شغل يتفضل يمشي!"

            python3 - <<'PY'
import os
import time

pid = os.fork()

if pid == 0:
    os._exit(0)
else:
    try:
        print("Temporary zombie created", flush=True)
        time.sleep(25)
    finally:
        os.waitpid(pid, 0)
        print("Zombie cleaned up")
PY
            ;;

        5)
            echo "رامبو بيراقب حركة الشبكة!"

            gateway=$(ip -4 route show default |
                awk '/default/ {print $3; exit}')

            if [[ -n "$gateway" ]]; then
                ping -c 20 -i 0.5 -s 1200 "$gateway"
            else
                echo "No default gateway found."
            fi
            ;;

        6)
            show_metrics
            ;;

        0)
            echo "رامبو خلص العرض، سلام يا جدعان!"
            exit 0
            ;;

        *)
            echo "Invalid choice."
            ;;

    esac

    echo ""
    read -rp "Press Enter to continue..."

done
