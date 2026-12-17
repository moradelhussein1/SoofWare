
# SoofWare - Shared Data Contracts

## 1. General Rules

- All runtime data is stored in the shared data/ directory.
- Each file has exactly one responsible writer.
- All timestamps use ISO 8601 in UTC.
- CPU, RAM and disk percentages range from 0 to 100.
- Unavailable sensor values are represented as null in JSON
  and empty fields in CSV.
- JSON snapshots must be written atomically using a temporary
  file followed by a rename.
- Historical records and alerts are appended.
- Runtime data must not be committed to Git.
- All components must handle missing or stale data gracefully.
- Metrics describe the monitored Ubuntu system, not merely
  the individual Docker container.

## 2. Collection Settings

- Collection interval: 5 seconds
- Dashboard refresh interval: 5 seconds
- Prediction horizon: 30 minutes
- Report period: 60 minutes
- Weekly memory period: 7 days
- Recent alerts displayed: 5
- Top processes displayed: 5

## 3. File Ownership

| File | Writer |
|---|---|
| history.csv | Collector |
| metrics.json | Collector |
| processes.json | Collector |
| alerts.log | Collector |
| prediction.json | Brain |
| analytics.json | Brain |
| guard_status.json | Guard Dog |
| guard_alerts.log | Guard Dog |

The Web component reads these files without modifying them.

## 4. Historical Metrics

File: data/history.csv
Writer: Collector
Format: CSV with header
Separator: comma

Column order:

timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users

One row is appended every collection interval.

Network rates are measured in bytes per second.
Load averages are raw values, not percentages.
Disk free percentage refers to the monitored root filesystem.
Temperature is empty when hardware sensors are unavailable.
Username refers to the configured monitoring user.

## 5. Current Metrics

File: data/metrics.json
Writer: Collector

Example:

{
  "timestamp": "2026-12-17T16:00:00Z",
  "hostname": "morad-VirtualBox",
  "username": "morad",
  "cpu_percent": 25.4,
  "ram_percent": 48.2,
  "disk_free_percent": 35.8,
  "load_1m": 0.82,
  "load_5m": 0.65,
  "load_15m": 0.41,
  "network_rx_bps": 125000,
  "network_tx_bps": 32000,
  "temperature_c": null,
  "zombie_count": 0,
  "swap_percent": 0,
  "uptime_seconds": 3600,
  "cpu_cores": 4,
  "total_processes": 185,
  "running_processes": 3,
  "logged_in_users": 1
}

## 6. Process Monitoring

File: data/processes.json
Writer: Collector

Example:

{
  "timestamp": "2026-12-17T16:00:00Z",
  "top_cpu": [
    {
      "pid": 1250,
      "name": "firefox",
      "cpu_percent": 24.5,
      "ram_percent": 8.2
    }
  ],
  "top_ram": [
    {
      "pid": 1250,
      "name": "firefox",
      "cpu_percent": 24.5,
      "ram_percent": 8.2
    }
  ]
}

Each array contains up to five processes.
Process CPU percentages may exceed 100 on multicore systems.

## 7. System Alerts

File: data/alerts.log
Writer: Collector
Format: JSON Lines (one JSON object per line)

Example:

{"timestamp":"2026-12-17T16:00:00Z","source":"collector","severity":"WARNING","event":"CPU_HIGH","metric":"cpu_percent","value":85,"threshold":80,"message":"High CPU usage"}

Severity values:

- INFO
- WARNING
- CRITICAL

Alerts are generated when a threshold is crossed.
Repeated notifications are controlled by a cooldown.
Recovery events are recorded when conditions return to normal.

## 8. Brain Prediction

File: data/prediction.json
Writer: Brain

Example:

{
  "timestamp": "2026-12-17T16:00:00Z",
  "status": "ready",
  "horizon_minutes": 30,
  "predicted_mood": "TIRED",
  "risk_level": "HIGH",
  "metric": "cpu_percent",
  "current_value": 65,
  "predicted_value": 85,
  "reason": "CPU usage has been increasing steadily"
}

Risk levels:

- LOW
- MEDIUM
- HIGH

Status values:

- ready
- insufficient_data
- unavailable

Predicted values must be null when insufficient data exists.
The Brain must not fabricate predictions.

## 9. Analytics

File: data/analytics.json
Writer: Brain

Example:

{
  "timestamp": "2026-12-17T16:00:00Z",
  "health_score": 85,
  "weekly_memory": {
    "worst_day": "2026-12-15",
    "health_score": 42,
    "reason": "Repeated high CPU usage"
  },
  "achievements": [
    {
      "id": "no_fever_24h",
      "unlocked": false,
      "progress_percent": 35,
      "unlocked_at": null
    }
  ]
}

Health score ranges from 0 to 100.
Weekly memory uses available recorded history.
Achievements require sufficient valid monitoring data.

## 10. Guard Dog Status

File: data/guard_status.json
Writer: Guard Dog

Example:

{
  "timestamp": "2026-12-17T16:00:00Z",
  "status": "WARNING",
  "active_threats": 1,
  "failed_logins": 0,
  "new_listening_ports": [8080],
  "suspicious_processes": [],
  "modified_files": [],
  "checks": {
    "failed_logins": "OK",
    "listening_ports": "WARNING",
    "processes": "OK",
    "file_integrity": "OK"
  }
}

Check status values:

- OK
- WARNING
- CRITICAL
- UNAVAILABLE

Security events indicate detected anomalies,
not necessarily confirmed attacks.

## 11. Guard Dog Alerts

File: data/guard_alerts.log
Writer: Guard Dog
Format: JSON Lines

Example:

{"timestamp":"2026-12-17T16:00:00Z","source":"guard","severity":"WARNING","event":"NEW_PORT","message":"New listening port detected: 8080"}

## 12. Mood Identifiers

- HAPPY
- TIRED
- HUNGRY
- FEVERISH
- SCARED
- WORRIED
- SLEEPING

Mood identifiers are case-sensitive.

When multiple conditions are active, the Web component
uses the agreed mood priority defined in DESIGN.md.

## 13. Reliability

- Missing data must not be interpreted as a healthy system.
- Metrics older than 15 seconds are considered stale.
- Each component must tolerate missing files during startup.
- The dashboard must display monitoring connection status.
- Unavailable temperature sensors must not produce fake values.
- Zombie count is used as the alternative Feverish trigger
  when temperature is unavailable.
- Thresholds are configurable and calibrated using stress tests.
- The shared data directory persists across container restarts.

## 14. Deferred Features

- InfluxDB integration
- Multi-machine statistics

The initial implementation uses CSV and JSON only.
