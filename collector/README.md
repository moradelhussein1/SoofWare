# RAMbo Collector

**Owner:** Morad

**Branch:** senses

## Overview

The Collector monitors the Ubuntu system, generates structured
monitoring data, and produces Egyptian Arabic system alerts.

## Requirements

- Ubuntu Linux
- Bash
- AWK
- jq
- procps
- iproute2
- util-linux
- libnotify-bin (optional desktop notifications)
- Docker Engine and Docker Compose V2 (for container deployment)

Install native dependencies:

    sudo apt update
    sudo apt install -y jq gawk procps iproute2 util-linux libnotify-bin

## Components

| File | Responsibility |
|---|---|
| metrics.sh | System metric collection |
| processes.sh | Top CPU and RAM processes |
| collector.sh | Collection orchestration |
| alerts.sh | Threshold alerts and recovery |
| notifier.sh | Desktop notifications and cooldown |
| Dockerfile | Collector container image |
| run-docker.sh | Standalone Compose launcher |
| host_bridge/temperature_bridge.ps1 | Windows temperature sender |
| host_bridge/ubuntu_relay.sh | Ubuntu-to-Docker host data relay |

## Native Execution

From the project root:

    ./collector/collector.sh

For desktop notifications, open another terminal:

    ./collector/notifier.sh

Stop either process using Ctrl+C.

## Temperature Monitoring

Native Linux CPU sensors are preferred.

VirtualBox may not expose physical CPU temperature sensors.
For Windows hosts, SoofWare supports real host CPU temperature
through LibreHardwareMonitor and VirtualBox Guest Properties.

### Windows setup

1. Install LibreHardwareMonitor.
2. Run it as administrator.
3. Enable its Remote Web Server on localhost, port 8085.
4. Copy temperature_bridge.ps1 to Windows.
5. Run the script using the actual VirtualBox VM name:

    .\temperature_bridge.ps1 -VMName "Ubuntu"

Keep LibreHardwareMonitor and the PowerShell bridge running.

### Ubuntu Guest Permissions

Find the VBoxControl executable:

    command -v VBoxControl

If guest property access requires root, use visudo to grant
passwordless access to the exact read-only property command.

Example for Morad's VM:

    morad ALL=(root) NOPASSWD: /usr/sbin/VBoxControl guestproperty get /SoofWare/HostTemperature

Use the actual Ubuntu username and executable path.

Do not grant unrestricted passwordless sudo.

### Ubuntu Host Relay

For Docker execution, start:

    ./collector/host_bridge/ubuntu_relay.sh

The relay writes an atomic snapshot to:

    .runtime/host/host_status.json

Temperature readings preserve their original timestamps.

Unavailable or expired readings return null.
The collector does not fabricate temperature values.

A Windows-host temperature represents the physical CPU,
not a separate virtual-machine temperature.

## Docker Execution

Install Docker Engine and Docker Compose V2.

Prepare the host filesystem probe:

    sudo install -d -m 0755 /soofware-root-probe

Verify the probe is on the root filesystem:

    stat -c '%n: device=%d' / /soofware-root-probe

Start the Ubuntu Host Relay before Docker when available.

Start the standalone Collector:

    ./collector/run-docker.sh up -d --build

Inspect logs:

    ./collector/run-docker.sh logs -f

Check status:

    ./collector/run-docker.sh ps

Stop:

    ./collector/run-docker.sh stop

The standalone Compose file writes test data to:

    .runtime/docker-test/

For final integration, the shared project data directory
must be mounted by the main Docker Compose configuration.

Do not run multiple collectors against the same data directory.

## Container Security

- Non-root collector user.
- No privileged container.
- Linux capabilities dropped.
- Read-only container filesystem.
- Read-only host relay and filesystem probe.
- Host PID and network namespaces are deliberately shared.
- No direct VirtualBox device access inside the container.

Host PID and network sharing reduces isolation and is used
only for monitoring the intended Ubuntu system.

## Output Files

- metrics.json: current metrics, written atomically.
- processes.json: top five CPU and RAM processes.
- history.csv: append-only historical records.
- alerts.log: JSON Lines system events.

Formats follow DATA_CONTRACTS.md.

## Alert Engine

Thresholds are defined in config/thresholds.json.

The engine supports:

- Warning and critical conditions.
- Consecutive-reading confirmation.
- Severity escalation.
- Recovery hysteresis.
- Duplicate prevention.
- Missing-value handling.
- Egyptian Arabic alert messages.

The desktop notification cooldown is 60 seconds.

Alert and notification states are held in memory and reset
when their respective processes restart.

## Testing

Run automated alert tests:

    ./tests/test_collector_alerts.sh

The tests use isolated temporary storage and do not modify
the production monitoring history.

## Known Limitations

- Process CPU percentages from ps are lifetime averages,
  not interval-based process CPU rates.
- The five-second interval is a scheduling target.
  Heavy VM load may delay collection.
- High-load CPU validation requires further investigation.
- Host temperature is distinct from Ubuntu resource metrics.
- The portable Windows bridge requires validation on other VMs.
- Shared configuration and the final Compose file must be
  coordinated with Brain and Web owners.

