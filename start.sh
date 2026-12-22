#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

mkdir -p data .runtime/demo

LOG_DIR="$PWD/.runtime/demo"

declare -a PIDS=()

web_started=0

# Prevent multiple launcher instances
exec 8> .runtime/demo/launcher.lock

flock -n 8 || {
    echo "SoofWare is already running."
    exit 1
}

cleanup() {
    echo ""
    echo "رامبو بيقفل المحل يا جدعان!"

    for pid in "${PIDS[@]}"; do

        # Stop the service and its child processes
        kill -TERM -- "-$pid" 2>/dev/null ||
            kill -TERM "$pid" 2>/dev/null || true

    done

    for pid in "${PIDS[@]}"; do
        wait "$pid" 2>/dev/null || true
    done

    if [[ "$web_started" == "1" ]]; then

        sudo docker stop soofware-web-demo \
            >/dev/null 2>&1 || true

    fi

    echo "SoofWare stopped."
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

start_service() {
    local service="$1"
    shift

    setsid "$@" > "$LOG_DIR/$service.log" 2>&1 &

    SERVICE_PID=$!

    PIDS+=("$SERVICE_PID")

    echo "$service started. PID: $SERVICE_PID"
}

echo "=================================="
echo "       SoofWare Launcher"
echo "=================================="

sudo -v
sudo systemctl start docker

echo "[1/6] Preparing Web Server..."

sudo docker build -t soofware-web:dev ./web

echo "[2/6] Starting Collector..."

startup_time=$(date +%s)

start_service collector bash collector/collector.sh

collector_pid=$SERVICE_PID

ready=0

for attempt in {1..20}; do

    if ! kill -0 "$collector_pid" 2>/dev/null; then
        cat "$LOG_DIR/collector.log"
        exit 1
    fi

    if [[ -s data/history.csv ]] &&
        jq -e --argjson start "$startup_time" \
        '(.timestamp | fromdateiso8601) >= $start' \
        data/metrics.json >/dev/null 2>&1; then

        ready=1
        break

    fi

    sleep 1

done

if [[ "$ready" != "1" ]]; then
    echo "Collector did not publish fresh data."
    cat "$LOG_DIR/collector.log"
    exit 1
fi

echo "[3/6] Starting Brain..."

start_service brain bash brain/run.sh

brain_pid=$SERVICE_PID

echo "[4/6] Starting Dashboard..."

sudo docker run -d --rm \
    --name soofware-web-demo \
    -p 127.0.0.1:8080:8080 \
    --mount "type=bind,src=$PWD/data,dst=/srv/soofware/data,readonly" \
    --mount "type=bind,src=$PWD/config,dst=/srv/soofware/config,readonly" \
    soofware-web:dev

web_started=1

ready=0

for attempt in {1..15}; do

    if curl -fsS --max-time 2 \
        -o /dev/null http://localhost:8080/web/; then

        ready=1
        break

    fi

    sleep 1

done

if [[ "$ready" != "1" ]]; then
    echo "Dashboard did not become ready."
    exit 1
fi

echo "[5/6] Starting Guard Dog..."

start_service guard bash guard/guard.sh

guard_pid=$SERVICE_PID

echo "[6/6] Starting Desktop Notifier..."

start_service notifier bash collector/notifier.sh

echo "=================================="
echo "رامبو فتح المحل يا رجالة!"
echo "Dashboard: http://localhost:8080"
echo "Logs: $LOG_DIR"
echo "Press Ctrl+C to stop SoofWare."
echo "=================================="

xdg-open http://localhost:8080 >/dev/null 2>&1 || true

# Stop the application if a critical service exits
wait -n "$collector_pid" "$brain_pid" "$guard_pid" || true

echo "A monitoring service has stopped unexpectedly."
exit 1
