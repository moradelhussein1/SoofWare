#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

mkdir -p \
    "$PROJECT_DIR/.runtime/docker-test" \
    "$PROJECT_DIR/.runtime/host" || exit 1

exec sudo env \
    SOOFWARE_UID="$(id -u)" \
    SOOFWARE_GID="$(id -g)" \
    SOOFWARE_HOSTNAME="$(hostname)" \
    SOOFWARE_MONITORING_USER="$(id -un)" \
    SOOFWARE_COLLECTOR_DATA_DIR="${SOOFWARE_COLLECTOR_DATA_DIR:-$PROJECT_DIR/.runtime/docker-test}" \
    docker compose \
    -p soofware-collector-test \
    -f "$PROJECT_DIR/docker-compose.collector.yml" \
    "$@"
