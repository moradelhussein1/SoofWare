#!/usr/bin/env bash

set -o pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/../.." && pwd)"

RUNTIME_DIR="$PROJECT_DIR/.runtime/host"

mkdir -p "$RUNTIME_DIR" || exit 1

echo "SoofWare Ubuntu Host Relay Started"

trap 'echo "Host Relay stopped."; exit 0' INT TERM

while true; do

    raw=""
    payload=""

    if command -v VBoxControl >/dev/null 2>&1; then

        vbox_path=$(command -v VBoxControl)

        raw=$(timeout 2s sudo -n "$vbox_path" \
            guestproperty get \
            /SoofWare/HostTemperature 2>/dev/null) || raw=""

        payload=$(printf '%s\n' "$raw" |
            sed -n 's/^Value: //p')
    fi

    users=$(who | awk '
        { users[$1] = 1 }
        END { print length(users) }
    ') || users="null"

    timestamp=$(date +%s)

    temp_file=$(mktemp "$RUNTIME_DIR/.host_status.XXXXXX") ||
        exit 1

    if jq -n \
        --argjson timestamp "$timestamp" \
        --arg payload "$payload" \
        --argjson users "$users" \
        '{
            timestamp: $timestamp,
            temperature_payload: (
                if $payload == ""
                then null
                else $payload
                end
            ),
            logged_in_users: $users
        }' > "$temp_file" &&
        chmod 644 "$temp_file" &&
        mv "$temp_file" "$RUNTIME_DIR/host_status.json"; then

        echo "[$(date +%H:%M:%S)] Host data updated"
    else
        rm -f "$temp_file"
        echo "Failed to update host data" >&2
    fi

    sleep 5

done
