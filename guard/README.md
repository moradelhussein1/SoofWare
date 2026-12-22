# SoofWare - Guard Dog

Guard Dog is the security monitoring component of SoofWare.
It detects system anomalies and provides security information
to the RAMbo dashboard.

## Security Checks

- Failed authentication events within the last five minutes.
- New listening TCP and UDP port numbers.
- Running processes matching a configurable watchlist.
- File content changes and deletions using SHA-256 hashes.

## Security Classification

- OK: No monitored anomalies detected and all checks available.
- WARNING: A monitored anomaly requires review.
- CRITICAL: A higher-severity condition was detected.
- UNAVAILABLE: Required security measurements are unavailable.

Active threats represent the number of security checks
currently classified as WARNING or CRITICAL.

Detected anomalies do not necessarily indicate confirmed attacks.

## Native Execution

From the project root:

    ./guard/guard.sh

Single collection:

    ./guard/guard.sh --once

## Docker Execution

Build the image:

    sudo docker build -f guard/Dockerfile \
        -t soofware-guard:dev .

Run continuously:

    ./guard/run-docker.sh

Single collection:

    ./guard/run-docker.sh --once

Docker monitoring uses host PID and network namespaces,
read-only host mounts, a non-root user, dropped capabilities
and no-new-privileges.

## Configuration

- config/guard_watchlist.txt
- config/guard_integrity_files.txt

Environment variables:

- GUARD_INTERVAL: Collection interval, default 5 seconds.
- GUARD_LOGIN_WINDOW_MINUTES: Authentication window, default 5.
- GUARD_LOGIN_WARNING: Warning threshold, default 3.
- GUARD_LOGIN_CRITICAL: Critical threshold, default 5.
- GUARD_STATE_DIR: Runtime baseline storage.
- GUARD_DATA_DIR: Output data directory.
- GUARD_PROCESS_WATCHLIST: Custom process watchlist.
- GUARD_INTEGRITY_WATCHLIST: Custom integrity watchlist.
- GUARD_HOST_ROOT: Optional host filesystem prefix.
- GUARD_JOURNAL_DIRECTORY: Optional mounted journal directory.

## Output Files

- data/guard_status.json
- data/guard_alerts.log

JSON snapshots are published atomically.
Alerts use Egyptian Arabic messages and JSON Lines.

Repeated alerts are suppressed within a running Guard instance.
Recovery events are generated for confirmed changes to normal status.

## Baselines

Port and file integrity baselines are stored in runtime directories.

Initialize baselines only when the monitored system is in
a known and trusted state and expected services are running.

Baseline changes require explicit review.
Runtime baselines must not be committed to Git.

## Automated Testing

    ./tests/guard/run_tests.sh

The test suite contains 27 automated checks covering authentication,
ports, processes, file integrity, classification, alerts,
recovery, missing measurements and JSON permissions.

Last verified result: 27 passed, 0 failed.

## Limitations

- Authentication events are not necessarily unique login attempts.
- Port monitoring tracks numeric ports, not complete socket identities.
- Process watchlist matches do not prove malicious behavior.
- File integrity checks detect content changes and deletions,
  not all metadata changes.
- A compromised baseline can undermine integrity detection.
- Alert suppression state is reset when Guard restarts.
- Host namespace and filesystem access can expose sensitive information.

Guard Dog is a monitoring component, not an automated intrusion
prevention system. It does not kill processes, block network
connections or modify monitored system files.
