#!/usr/bin/env bash

set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

mkdir -p data .runtime/guard-docker

machine_id=$(cat /etc/machine-id)

if [[ -d "/var/log/journal/$machine_id" ]]; then

    journal_dir="/var/log/journal/$machine_id"

elif [[ -d "/run/log/journal/$machine_id" ]]; then

    journal_dir="/run/log/journal/$machine_id"

else

    echo "Host journal directory not found."
    exit 1

fi

group_args=()

for group in adm systemd-journal; do
    if id -nG | tr ' ' '\n' | grep -Fxq "$group"; then

        gid=$(getent group "$group" | cut -d: -f3)

        [[ -n "$gid" ]] &&
            group_args+=(--group-add "$gid")

    fi
done

sudo docker run --rm \
    --name soofware-guard \
    --pid host \
    --network host \
    --user "$(id -u):$(id -g)" \
    "${group_args[@]}" \
    --cap-drop ALL \
    --security-opt no-new-privileges=true \
    --read-only \
    --tmpfs /tmp \
    --mount "type=bind,src=$PWD/data,dst=/app/data" \
    --mount "type=bind,src=$PWD/.runtime/guard-docker,dst=/app/state" \
    --mount "type=bind,src=$journal_dir,dst=/host-journal,readonly" \
    --mount "type=bind,src=/etc,dst=/host/etc,readonly" \
    soofware-guard:dev \
    bash /app/guard/guard.sh "$@"
