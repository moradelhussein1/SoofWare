# SoofWare | RAMbo
## Technical documentation and submission handoff

**Project:** AAST CCIT Operating Systems, Project 12 (SysPet)  
**Repository:** https://github.com/moradelhussein1/SoofWare (private)  
**Snapshot:** December 22, 2026. Based on the supplied assignment, design, source excerpts and reported execution results; verify against the current checkout before submission.

### 1. Product

SoofWare is a Linux resource monitor with an original Egyptian sheep mascot, RAMbo. It transforms current resource pressure, statistical predictions and defensive security anomalies into seven visual moods. Egypt-inspired dialogue is a presentation layer; data keys and event IDs remain stable. The monitored system is the Ubuntu VirtualBox guest, except optional physical Windows host CPU temperature. This is not an enterprise security product or a guarantee of future system health.

### 2. Ownership and history

| Component | Owner / assigned role | Branch and directory |
|---|---|---|
| Senses and integration | Morad | senses, collector/; feat/unified-launcher |
| Brain | Habiba | brain, brain/ |
| Face and skeleton | Mohamed | face, web/ |
| Guard | Shahd (assigned); implementation observed with Morad | guard-dog / feat/guard-monitor, guard/ |

Guard PR #17 was merged at 7442e33. Brain analytics tests and service were merged through PRs #14-16. The 3D/Franco/welcome updates and final launcher PR require confirmation against the latest remote. The README must credit actual contributions and each member's original ASCII face. Do not claim unobserved work.

### 3. Architecture

```text
Ubuntu /proc, /sys, df, ps, ss, journalctl, sha256sum
     |                                  |
 Collector + notifier                 Guard
     |                                  |
 metrics.json, history.csv            guard_status.json
 processes.json, alerts.log           guard_alerts.log
     |
     v
 Brain (history validation, baseline, MA, trend, analytics)
     |
 prediction.json, analytics.json
     |
     +-- shared data/ (single writer per file) --+
                                                |
                                          Nginx / Web
                                      dashboard + report
```

The Windows host temperature bridge uses LibreHardwareMonitor and a PowerShell publisher of VirtualBox guest property /SoofWare/HostTemperature. Guest reads and validates temperature|epoch seconds, rejects stale readings, optionally passes host_status.json through a mounted host relay. Native temperature takes precedence. If unavailable, temperature is null and fever mood can use zombie count. No invented temperature.

### 4. Run and verify

Requires Ubuntu, Bash, GNU AWK, jq, iproute2, procps, util-linux, coreutils, Docker Engine, curl, a browser; Python 3 is used only by the isolated simulation and optional test helpers, not core monitoring. Check native notifier dependency and graphical session for desktop notifications. On a clone verify permissions and dependencies per component READMEs. Windows bridge optional; each teammate uses their own GitHub access and SSH key/HTTPS.

```bash
git clone git@github.com:moradelhussein1/SoofWare.git
cd SoofWare
git switch main
git pull --ff-only origin main
./start.sh
# in a second terminal, with monitoring still active:
./test.sh
# optional, separate synthetic data:
./simulation.sh
# optional, bounded resource tests:
./demo.sh
```

Real launcher: localhost:8080, native Collector/Brain/Guard/notifier; Nginx in Docker. Ctrl+C to stop. Logs .runtime/demo/*.log. Simulation: localhost:8081, temporary isolated data, synthetic analytics/predictions/security events, no writes to real history. SLEEPING shortened to 15 seconds in simulation only; real 300 seconds. Close simulation menu with 0. No claim of real stress, prediction accuracy or actual achievements from synthetic values.

**Required acceptance gate:** assignment requires clean-machine `docker compose up` with at least collector, brain, web and real mood change. Individual packaging and hybrid launcher tests do not prove the full Compose deployment. Inspect docker-compose.yml and verify on a clean VM before defense; stop native writers before Docker writers. Typical commands: docker compose config --quiet; docker compose up --build; docker compose ps; docker compose logs; docker compose down. Confirm host measurements, mounts, permissions, status and actual fresh timestamps. No privileged container required by observed component approach.

### 5. Data contracts

| File | Writer | Format | Consumer |
|---|---|---|---|
| history.csv | Collector | CSV with header, append | Brain, report/chart |
| metrics.json | Collector | Atomic snapshot | Dashboard |
| processes.json | Collector | Atomic snapshot; top_cpu/top_ram arrays | Dashboard |
| alerts.log | Collector | JSON Lines | Dashboard, notifier |
| prediction.json | Brain | Atomic snapshot | Dashboard |
| analytics.json | Brain | Atomic snapshot | Dashboard |
| guard_status.json | Guard | Atomic snapshot | Dashboard |
| guard_alerts.log | Guard | JSON Lines | Dashboard |

Timestamp UTC ISO 8601; units percentages 0–100 except per-process CPU can exceed 100, raw load averages, network bytes/s, temperature degrees C, uptime seconds. Unavailable JSON null / CSV empty. History columns (ordered):
```text
timestamp,hostname,username,cpu_percent,ram_percent,disk_free_percent,load_1m,load_5m,load_15m,network_rx_bps,network_tx_bps,temperature_c,zombie_count,swap_percent,uptime_seconds,cpu_cores,total_processes,running_processes,logged_in_users
```
Prediction: timestamp, status ready/insufficient_data/unavailable, horizon_minutes=30, predicted_mood, risk_level LOW/MEDIUM/HIGH, metric, current_value, predicted_value, reason. Analytics: timestamp, health_score, weekly_memory {worst_day,health_score,reason}, achievements [{id,unlocked,progress_percent,unlocked_at}]. Guard: timestamp, status, active_threats, failed_logins, new_listening_ports, suspicious_processes, modified_files, checks. Active threats counts warning/critical checks, not attackers. Alerts fields: timestamp, source, severity, event, message; collector also metric/value/threshold.

Collector target interval 5s, Web 5s, Brain 30s, Guard 5s observed, history report last 60 minutes, memory 7 days; actual time can vary. Metrics stale after 15s, Brain after 90s; verify guard UI freshness limit, final test max age 15s. Atomic write temp on same filesystem + chmod 644 + rename; one writer per file. Keep runtime data and state out of Git.

### 6. Configuration and moods

| Metric | Direction | Warning | Critical | Hysteresis |
|---|---|---:|---:|---:|
| CPU % | High | 75 | 90 | 5 |
| RAM % | High | 80 | 95 | 5 |
| Disk free % | Low | 20 | 10 | 2 |
| Normalized 1m load | High | 0.8 | 1.2 | 0.1 |
| Temperature C | High | 75 | 85 | 3 |
| Zombies | High | 1 | 5 | 0 |
| Swap % | High | 50 | 80 | 5 |

Shared config/thresholds.json: warning_samples=2, critical_samples=1, recovery_samples=2, notification_cooldown_seconds=60. Calibration evidence should be included; no assertion that thresholds are hardware safety limits.
Mood priority: SCARED (active anomalies); FEVERISH (high temp, or zombie threshold only when null temp); HUNGRY (low disk free); TIRED (CPU/RAM/load/swap); WORRIED (forecast crosses warning); SLEEPING (CPU<10, load/cores<0.2, combined traffic<1024 B/s, healthy/no security warning, continuous 300s); HAPPY/default with sufficient valid data. Missing/stale data should be explicit. Collector alert state may differ from instantaneous mood due to hysteresis/confirmation.

### 7. Component internals and rationale

- Senses: CPU delta busy time from /proc/stat; RAM = (Total-Available)/Total; disk from df used/available; network counter delta / elapsed; load / cores, uptime, swap, users, zombie count and top processes. Threshold state machine avoids duplicate/recovery errors; notifier cooldown. Windows bridge checks age; native sensing preferred.
- Brain: validate history schema, UTC dates, numeric ranges, missing/zero; baseline, moving average, least-squares trend over recent observations, 30-minute extrapolation bounded 0–100, risk from warning/critical crossings. Forecast not guaranteed. Health score uses weighted penalty formulation; exact merged constants and coverage requirements must be confirmed in health_score.* (design and later requested weights differ). Weekly memory uses sufficient valid weekly data; achievement IDs cool_processor_24h, healthy_week_7d, no_fever_24h, no_zombies_24h, rambo_survivor_24h. run.sh publishes prediction and analytics.
- Guard: journal event count (default last 5m) thresholds3/5; compare current numeric ports to reviewed baseline; configurable exact process watchlist (nc/ncat/netcat/socat; not proof malicious); compare selected /etc file SHA-256 hashes for changes/deletion. Warn/critical aggregation, unavailable checks explicit, transition alerts. **Assignment asks for unknown high-CPU processes; verify/add CPU-aware detection beyond current watchlist before submission.** State persisted in .runtime; baseline must be built in trusted state, not automatically relearned. Alert suppression is in-memory per process.
- Web: HTML/CSS/JS; Nginx allowlisted paths, read-only data/config, no-store freshness logic. Nested thresholds adapter; latest-five alerts, charts, report and visual features must be checked in latest Web. 3D, Arabic/Franco switch and welcome animation requested and pending final verification; offline assets and lightweight fallback recommended. Every teammate credits an original ASCII mood face.

### 8. Quality and evidence

Verified terminal reports: Collector alert tests passed, original Brain 77 checks passed, extended Brain suite passed in final run; Guard 27 checks passed after port regression; final 10 suites passed (three component suites and seven live checks). Real data showed 1302 valid historical records, 2 rejected; health 100, weekly memory insufficient, achievements initial progress 0, prediction ready HAPPY/LOW and guard OK. Point-in-time results only; no measured prediction accuracy claimed.

Real bug stories:
1. Quoted CSV timestamps rejected by Brain. Normalize valid quoting, preserve actual history; verify accepted rows.
2. Atomic prediction JSON mode 600 gave Nginx 403. chmod 644 before rename and refresh continuously to prevent stale data.
3. AWK treated extracted port as string; 8080 compared against 65535 incorrectly. Numeric coercion +0 after validation, regression test with 8080.
4. VBoxControl path /usr/sbin not /usr/bin; validate actual path and narrowly scoped permission, stale property age.

Evidence pack: evidence/stress-diary/ (3 real tests per member with commands, times, screenshot username/hostname and actual matching history), evidence/bug-stories.md (>=3 team stories), evidence/decisions.md (options and reasoning). Document AI use accurately in AI_LOG.md. Verify Git history >=15 meaningful commits over >=3 weeks, reviewed PRs, actual TA access and creature registration; do not backdate or fabricate. The supplied assignment rubric is 20 marks: demo3, live change5, explain-a-line5, parts3, evidence2, Git1, creativity1.

### 9. Submission gates (remaining verification)

- Clean full Compose run and real mood-change demo, documented with logs.
- High-CPU unknown process check coverage; confirm or implement with reviewed baseline and configurable threshold.
- Each member's real evidence + ASCII face credit and TA access; check commit history requirement.
- Final UI merge, all moods and recovery, last-hour report, sounds/time reactions if claimed, architecture and fallback; rerun final tests.
- Verify no remaining service/container after stopping launcher; check runtime isolation and ignored files.
- Confirm actual final merged health score formula/config and coverage; inspect the two rejected historical rows instead of erasing valid history.
- Database and multi-machine deferred by agreement (optional ideas).

### References

Project12_SysPet(1).pdf (AAST CCIT supplied project specification, pp. 2–7); supplied SoofWare System Design and DATA_CONTRACTS.md; team code/terminal evidence through December 22, 2026. The private current repository was not directly inspected. Use the checked-out source as authoritative, and revise this documentation after the final merge.
