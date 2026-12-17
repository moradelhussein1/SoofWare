
# SoofWare - System Design

## 1. Project Identity

- Project Name: SoofWare
- Mascot Name: RAMbo
- Project Type: Linux System Monitoring Virtual Pet
- Slogan: إحنا مش بنراقب السيستم، إحنا بنراعيه.

SoofWare is a Linux system monitoring application that
represents the health of an operating system through
an interactive Egyptian virtual sheep named RAMbo.

RAMbo monitors system resources, detects unusual behavior,
estimates future resource usage, and communicates system
conditions through facial expressions, Egyptian comedy,
alerts, animations, and interactive reports.

The project combines operating system concepts,
Bash scripting, process management, security monitoring,
data analysis, web development, and containerization.

## 2. Project Objectives

- Monitor Linux system resources in real time.
- Detect abnormal resource consumption.
- Predict potential resource problems within 30 minutes.
- Detect security-related anomalies.
- Represent system conditions through an interactive pet.
- Maintain historical records for analysis and reporting.
- Provide desktop notifications.
- Provide historical analytics and achievements.
- Support deployment using Docker Compose.

## 3. Team Responsibilities

### Morad - Collector / Senses

Branch: senses
Directory: collector/

Responsibilities:

- CPU usage monitoring.
- RAM usage monitoring.
- Disk usage monitoring.
- Load average monitoring.
- Network activity monitoring.
- CPU temperature detection.
- Zombie process monitoring.
- Additional system metrics.
- Top CPU and RAM processes.
- Historical data collection.
- Threshold-based alerts.
- Recovery events.
- Desktop notifications.
- Collector Dockerfile.

### Habiba - Brain / المخ

Branch: brain
Directory: brain/

Responsibilities:

- Historical data analysis.
- Moving average calculations.
- Normal system behavior analysis.
- Trend detection.
- 30-minute predictions.
- Prediction explanations.
- System health score.
- Weekly memory.
- Achievement calculations.
- Prediction testing and evaluation.
- Brain Dockerfile.

### Mohamed - Face and Skeleton

Branch: face
Directory: web/

Responsibilities:

- Original RAMbo character and visual design.
- Seven mood expressions.
- Interactive web dashboard.
- Mood selection and priority.
- Real-time charts.
- Historical mood timeline.
- Last-hour HTML report.
- Egyptian user interface messages.
- Sound effects.
- Time-of-day reactions.
- Achievement presentation.
- Dark and light themes.
- CSV export.
- Nginx configuration.
- Web Dockerfile.
- Docker Compose integration.
- README documentation.

### Shahd - Guard Dog / شيخ الغفر

Branch: guard-dog
Directory: guard/

Responsibilities:

- Failed login detection.
- New listening port detection.
- Unexpected high-CPU process detection.
- File integrity monitoring.
- Security event logging.
- Security status reporting.
- Security check testing.
- Guard Dog Dockerfile.
- Container security and permissions.

### Shared Responsibilities

Every team member must:

- Understand the complete system architecture.
- Design at least one original ASCII mood face.
- Test their own component.
- Review another member's pull requests.
- Perform three real stress experiments.
- Document decisions, bugs, and AI usage.
- Participate in integration and discussion preparation.

## 4. System Architecture

The system consists of four independent components:

1. Collector
2. Brain
3. Web
4. Guard Dog

The Collector reads Linux system information and produces
current measurements, historical records, process
information, and system alerts.

The Brain analyzes historical records and produces
predictions, health scores, weekly memory, and achievements.

The Guard Dog performs defensive security checks
and produces security status and event records.

The Web component reads the shared data files and presents
system conditions through RAMbo and the dashboard.

All components communicate through shared persistent
storage managed by Docker Compose.

No database server is required in the initial release.

Detailed data formats are defined in DATA_CONTRACTS.md.

## 5. Design Decision A - Log Format

Selected historical format: CSV with header.

CSV was selected because it is:

- Easy to generate using Bash.
- Easy to process using AWK.
- Human-readable.
- Suitable for charts and statistical analysis.
- Easy to inspect during the project discussion.
- Easy to export.

JSON is used for current snapshots and structured outputs.

JSON Lines is used for system and security event logs.

All timestamps are stored in UTC using ISO 8601.

Each shared file has one responsible writer.

Runtime data must not be committed to Git.

### Shared Data Files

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

JSON snapshots must be written atomically using a temporary
file followed by a rename.

Missing measurements must not be replaced with fake values.

## 6. System Configuration

| Setting | Initial Value |
|---|---|
| Collection interval | 5 seconds |
| Dashboard refresh interval | 5 seconds |
| Brain evaluation interval | 30 seconds |
| Guard Dog scan interval | 10 seconds |
| Prediction horizon | 30 minutes |
| Report period | 60 minutes |
| Weekly memory period | 7 days |
| Minimum history retention | 7 days |
| Recent alerts displayed | 5 |
| Top processes displayed | 5 |
| Notification cooldown | 60 seconds |
| Sleeping inactivity period | 5 minutes |
| Metrics stale timeout | 15 seconds |

Configuration values must be adjustable.

Staleness limits for other components must account for
their individual update intervals.

## 7. Collector - System Senses

### Required System Metrics

| Metric | Linux Source |
|---|---|
| CPU Usage | /proc/stat |
| RAM Usage | /proc/meminfo or free |
| Disk Usage | df |
| Load Average | /proc/loadavg |
| Network Activity | /proc/net/dev |
| CPU Temperature | sensors or /sys |
| Zombie Processes | ps |

### Additional System Metrics

| Metric | Linux Source |
|---|---|
| System Uptime | /proc/uptime |
| Swap Usage | free |
| CPU Core Count | nproc or /proc/cpuinfo |
| Total Processes | ps |
| Running Processes | ps |
| Logged-in Users | who |
| Top CPU Processes | ps |
| Top RAM Processes | ps |
| Listening Ports | ss - Guard Dog |

### Measurement Rules

CPU usage is calculated from changes in CPU time counters
between two measurements.

RAM usage is calculated using total and available memory.

Disk monitoring targets the monitored system's root filesystem.

Network upload and download rates are calculated using
differences between network counters and elapsed time.

Network rates are stored in bytes per second.

Load averages are not percentages.

The Collector records the 1-minute, 5-minute,
and 15-minute load averages.

Temperature readings must come from valid hardware sensors.

Zombie processes are detected using Linux process states.

All metrics must represent the intended Ubuntu system,
rather than accidentally monitoring only Docker containers.

## 8. Design Decision B - Thresholds

The following are provisional development thresholds.

They must be calibrated using real stress experiments
performed by the team.

| Metric | Warning | Critical |
|---|---|---|
| CPU Usage | >= 75% | >= 90% |
| RAM Usage | >= 80% | >= 95% |
| Free Disk Space | <= 20% | <= 10% |
| Normalized Load | >= 0.8 | >= 1.2 |
| CPU Temperature | >= 75 C | >= 85 C |
| Zombie Processes | >= 1 | >= 5 |
| Swap Usage | >= 50% | >= 80% |

Normalized Load =
1-minute Load Average / Logical CPU Core Count

Network thresholds will be determined after observing
normal and high network activity.

Temperature thresholds must be appropriate for the
monitored hardware.

Thresholds must be configurable and not duplicated
as independent hardcoded values across components.

### Alert Behavior

- Generate an alert when a threshold is crossed.
- Generate an alert when severity increases.
- Display alerts in the Collector output.
- Save alerts to alerts.log.
- Avoid unnecessary repeated notifications.
- Apply a notification cooldown.
- Record recovery events.
- Use consecutive readings when appropriate.
- Use recovery hysteresis to prevent rapid mood switching.

## 9. Design Decision C - RAMbo Personality

RAMbo is an original Egyptian virtual sheep.

The name combines:

- RAM: Random Access Memory.
- Ram: A male sheep.

RAMbo has an original visual appearance and must not
copy an existing cartoon or movie character.

Personality:

- Egyptian.
- Humorous.
- Expressive.
- Sometimes dramatic.
- Protective of the operating system.

Technical terminology is displayed in English.

Character dialogue and complementary dashboard labels
are written in Egyptian Arabic.

### Special Habit

RAMbo sneezes when network activity becomes
unusually high.

Sneezing is a temporary animation and does not
replace the current mood or hide important alerts.

### Approved Mood Dialogue

| Mood | Egyptian Title | Dialogue |
|---|---|---|
| HAPPY | السيستم زي الفل | كله في السليم يا معلم، هات شاي بقى. |
| TIRED | أنا اتهريت | ارحم المعالج يا بني، هو أنا شغال عندك؟ |
| HUNGRY | جعان يا جدعان | الهارد اتملى، مش لاقي حتة أحط فيها برسيم. |
| FEVERISH | أنا بولع | أنا خروف مش سيخ شاورما! |
| SCARED | فيه حاجة مريبة | مين اللي بيلف حوالين السيستم؟ |
| WORRIED | قلبي مش مطمن | حاسس إن فيه مصيبة جاية في السكة. |
| SLEEPING | سيبوني أنام | محدش يصحيني إلا لو السيستم ولع. |

Each mood must have an original ASCII face
and a graphical expression.

Every team member contributes at least one face.

The README records the actual designer of each face.

## 10. Mood Detection

### HAPPY

Default mood when sufficiently valid monitoring data
is available and no abnormal conditions are active.

### TIRED

Triggered by high CPU usage or normalized load.

High RAM usage or swap usage may also trigger
this mood as an additional project feature.

### HUNGRY

Triggered when available disk space reaches
the configured warning threshold.

### FEVERISH

Triggered when CPU temperature reaches its threshold.

When temperature is unavailable, zombie process count
is used as the alternative trigger.

### SCARED

Triggered when the Guard Dog detects an active
security-related anomaly.

### WORRIED

Triggered when the Brain predicts a potential
threshold crossing within the next 30 minutes.

### SLEEPING

Triggered after five consecutive minutes of low activity.

Provisional sleeping conditions:

- CPU usage below 10%.
- Normalized load below 0.2.
- Network activity below its configured idle threshold.
- No active warning or critical conditions.

The sleeping thresholds will be calibrated during testing.

## 11. Mood Priority

When multiple conditions exist, RAMbo displays
one primary mood.

Priority from highest to lowest:

1. SCARED
2. FEVERISH
3. HUNGRY
4. TIRED
5. WORRIED
6. SLEEPING
7. HAPPY

Other active conditions remain visible in the dashboard.

Unavailable or stale data is represented by a separate
monitoring connection status.

Missing data must never be interpreted as
a healthy system condition.

## 12. Design Decision D - Extra Metric

Selected metric: Zombie Process Count.

A zombie process is a terminated process whose parent
has not yet collected its exit status.

Zombie monitoring demonstrates process lifecycle
and operating system process management concepts.

VirtualBox may not expose physical CPU temperature
sensors to the Ubuntu guest operating system.

Therefore:

- Display real CPU temperature when available.
- Display N/A when temperature is unavailable.
- Use zombie count as the alternative Feverish trigger.
- Never generate fabricated temperature values.

Zombie count is not a measurement of temperature.

It is an alternative condition for the pet's mood.

## 13. Brain - المخ

The Brain uses Bash and AWK to analyze historical data.

Prediction methods:

- Moving averages.
- Analysis of recent historical observations.
- Normal system behavior estimation.
- Linear trend detection.
- Trend extrapolation.
- Threshold crossing estimation.

The prediction horizon is 30 minutes.

The Brain provides:

- Prediction timestamp.
- Prediction status.
- Predicted mood.
- Current metric value.
- Predicted metric value.
- Risk level.
- Human-readable explanation.

Prediction status values:

- ready
- insufficient_data
- unavailable

Risk levels:

- LOW
- MEDIUM
- HIGH

Predictions are statistical estimates derived from
recorded system measurements.

They do not represent guaranteed future events
or knowledge of the unseen.

The Brain must handle insufficient, missing,
invalid, and stale historical data.

Predictions must be evaluated using
the team's actual stress experiments.

Maximum prediction error and appropriate
trend windows will be evaluated during development.

## 14. System Health Score

The system health score ranges from 0 to 100.

Provisional metric weights:

| Metric | Weight |
|---|---|
| CPU Usage | 25% |
| RAM Usage | 20% |
| Disk Usage | 20% |
| Load Average | 10% |
| Temperature or Zombie Count | 10% |
| Security Status | 15% |

Each condition receives a penalty:

- Normal: 0
- Warning: 0.5
- Critical: 1

Health Score =
100 * (1 - Weighted Average Penalty)

Unavailable metrics are excluded and the remaining
weights are normalized when sufficient data exists.

Monitoring coverage must be displayed.

If sufficient valid information is unavailable,
the health score must be reported as unavailable.

The score is a project-specific indicator,
not an industry-standard health measurement.

## 15. Guard Dog - شيخ الغفر

The Guard Dog performs four defensive checks.

### Failed Login Detection

Monitor accessible authentication logs
for repeated unsuccessful login attempts.

### New Listening Port Detection

Compare currently listening ports
against an established baseline.

### Unexpected High-CPU Processes

Detect unexpected processes consuming unusually
high CPU resources.

High CPU usage alone does not prove
that a process is malicious.

### File Integrity Monitoring

Calculate SHA-256 hashes for selected monitored files.

Compare current hashes with an established baseline.

Report unexpected changes.

### Security Rules

- Monitor only authorized systems.
- Report anomalies rather than confirmed attacks.
- Record security events in guard_alerts.log.
- Publish current status in guard_status.json.
- Report unavailable security checks explicitly.
- Avoid duplicate alerts.
- Do not automatically kill processes.
- Do not modify monitored system files.
- Apply least-privilege container permissions.

## 16. Design Decision E - Report Style

The system provides a styled HTML report
covering the last 60 minutes.

The report includes:

- Report generation timestamp.
- Hostname and monitoring username.
- Average CPU usage.
- Maximum CPU usage.
- Average RAM usage.
- Maximum RAM usage.
- Minimum available disk space.
- Network activity statistics.
- Average system health score where available.
- Mood distribution.
- System alerts.
- Security events.
- Historical charts.
- Metrics summary table.

The report is styled using CSS.

CSV export is also supported.

Periods without monitoring data must be
identified rather than represented as zero usage.

## 17. Web Dashboard

The dashboard provides:

- Animated RAMbo character.
- Seven mood expressions.
- Current mood and Egyptian dialogue.
- Live system metrics.
- CPU and RAM usage charts.
- Disk usage visualization.
- Network upload and download rates.
- Temperature or N/A status.
- Zombie process count.
- Top CPU and RAM processes.
- Current system health score.
- Last five combined alerts.
- Security monitoring status.
- 30-minute predictions.
- Historical mood timeline.
- Weekly memory.
- Achievements.
- Monitoring connection status.
- Dark and light themes.
- Last-hour report.
- CSV export.

### Visual Design

The design uses a modern dashboard with
an Egyptian comic personality.

Primary colors:

- Background: #101A18
- Cards: #1C2B26
- Sheep Wool: #F2E9D8
- Healthy: #34D399
- Warning: #FBBF24
- Critical: #F87171

The dashboard is responsive and supports
desktop and mobile screen sizes.

All Arabic content supports UTF-8
and appropriate right-to-left rendering.

## 18. Approved Dashboard Messages

### System Metrics

| Technical Label | Egyptian Label |
|---|---|
| CPU Usage | المعالج عامل إيه؟ |
| RAM Usage | الرامات مستحملة؟ |
| Disk Usage | فاضل مكان للبرسيم؟ |
| CPU Temperature | أنا سخن؟ |
| Network Activity | مين ساحب النت؟ |
| Load Average | الدنيا زحمة؟ |
| Zombie Processes | مين خلص شغل ولسه قاعد؟ |
| Uptime | بقالي صاحي قد إيه؟ |
| Swap Usage | بدأنا نستلف ولا إيه؟ |
| CPU Cores | إحنا كام واحد في الشغل؟ |
| Total Processes | كام واحد شغال عندنا؟ |
| Running Processes | مين صاحي دلوقتي؟ |
| Logged-in Users | مين معانا في القعدة؟ |
| Top CPU Processes | مين هادد حيل المعالج؟ |
| Top RAM Processes | مين واكل الرامات؟ |

### Dashboard Sections

| Technical Section | Egyptian Name |
|---|---|
| Brain | المخ |
| Guard Dog | شيخ الغفر |
| Weekly Memory | أيام ما يعلم بيها إلا ربنا |
| Health Score | أنا عايش بنسبة كام؟ |
| Achievements | شهادات التقدير |
| Mood History | يوميات خروف |
| System Report | كشف الحساب |
| Recent Alerts | إيه اللي حصل؟ |
| Settings | ظبط الدنيا |

## 19. Approved System Alert Messages

| Event | Message |
|---|---|
| High CPU | يا عم ارحم المعالج، ده مش موتور توك توك! |
| High RAM | إنت فاتح كل ده ليه يا بني؟ |
| Low Disk Space | زقوا يا جدعان، مفيش مكان! |
| Critical Temperature | حد يجيبلي مروحة! |
| Zombie Detected | اللي خلص شغل يتفضل يمشي! |
| High Network Usage | إنت بتنزل الإنترنت كله ولا إيه؟ |
| High Swap Usage | خلصنا اللي معانا وبدأنا نستلف. |
| CPU Recovered | أخيراً خدت نفسي، ربنا يهديك. |
| System Recovered | كانت غمة وربنا شالها. |
| Temperature Unavailable | الترمومتر ضاع يا جدعان. |
| Collector Stopped | هو أنا اتنسيت ولا إيه؟ |
| System Started | صباح الفل يا رجالة، فتحنا المحل. |

Every dashboard alert includes:

- Timestamp.
- Technical event name.
- Severity.
- Actual measured value when applicable.
- Threshold when applicable.
- Egyptian comic message.

Comic messages must never hide technical information.

## 20. Approved Brain Messages - المخ

| Event | Message |
|---|---|
| CPU Overload Predicted | بالراحة يا معلم، المعالج مش هيستحمل كتير كده. |
| RAM Overload Predicted | لو كملنا كده الرامات مش هتكفينا. |
| Disk Shortage Predicted | الحق فضي الهارد قبل ما ننام في الشارع. |
| Healthy Prediction | حسب الحسابات، الدنيا تمام لحد دلوقتي. |
| Insufficient Data | استنى يا معلم، أنا لسه بحسبها. |
| Increasing Trend | الموضوع بيكبر وأنا مش مرتاح. |
| Decreasing Trend | أهي بدأت تحلو واحدة واحدة. |

Predictions include the technical statistical
explanation alongside the Egyptian message.

## 21. Approved Security Messages - شيخ الغفر

| Event | Message |
|---|---|
| Failed Login | مين بيخبط على الباب ومش معاه المفتاح؟ |
| Repeated Failed Logins | هو إنت مش زهقت؟ |
| New Listening Port | مين فتح الباب ده من غير إذن؟ |
| Suspicious Process | إنت تبع مين يا أسطى؟ |
| File Modified | مين لعب في الورق وأنا مش موجود؟ |
| No Active Security Events | كله تمام يا ريس، المنطقة متأمنة. |
| Security Event Resolved | تم التعامل يا فندم. |

Security messages are displayed with the actual
event type, severity, timestamp, and relevant details.

## 22. Approved Bonus Features

### 22.1 Weekly Memory

RAMbo remembers the worst monitored day
during the last seven days.

The worst day is determined using the lowest
average daily health score.

Days with insufficient monitoring coverage
are excluded or clearly identified as incomplete.

### 22.2 Mood Sound Effects

Play a suitable sound when RAMbo changes mood.

Requirements:

- Sound changes according to mood.
- Provide sound enable and mute controls.
- Do not repeat a sound on every dashboard refresh.
- Respect browser audio playback restrictions.

### 22.3 Time-of-Day Reaction

RAMbo reacts differently during morning,
afternoon, evening, and night.

Proposed greetings:

- Morning: صباح الفل يا رجالة.
- Afternoon: الدنيا ماشية معاكم؟
- Evening: مساء البرسيم على الحبايب.
- Night: تصبحوا على خير يا جدعان.

These greetings may be refined by the team.

The dashboard may automatically change
between light and dark themes.

Time-based reactions must not override active warnings.

### 22.4 Desktop Notifications

Use notify-send to display notifications
on the Ubuntu desktop.

A separate host-side notification script monitors
new system and security alerts.

Notifications include technical details
and RAMbo's Egyptian message.

Desktop notifications are optional when no graphical
desktop session is available.

Container security must not be weakened
to enable desktop notifications.

### 22.5 Achievements

RAMbo earns achievements based on actual monitoring data.

| Achievement | Unlock Condition |
|---|---|
| كله تحت السيطرة | 24 hours without security alerts |
| خروف حديد | 24 hours without Feverish conditions |
| المعالج خد أجازة | One hour without CPU warnings |
| شبعان ومرتاح | 24 hours without disk warnings |
| اللي خلص يمشي | 24 hours without zombie processes |
| كبير الخرفان | Seven healthy days |

Achievement records include:

- Achievement identifier.
- Achievement status.
- Progress percentage.
- Unlock timestamp.

Achievements require sufficient valid monitoring history.

Missing data, stopped monitoring and unavailable
security checks must not count as healthy monitoring time.

## 23. Egyptian Message Architecture

DESIGN.md is the official reference for
all approved Egyptian messages.

The Web component will centralize dashboard
messages in:

web/js/messages.js

Technical identifiers remain in English.

The system should map event identifiers
to their corresponding Egyptian messages.

Example:

Event identifier: CPU_HIGH
Severity: WARNING
Technical text: High CPU Usage
Egyptian message: يا عم ارحم المعالج، ده مش موتور توك توك!

Changing a user interface message must not
affect monitoring, prediction, or security logic.

The Collector's desktop notification script can read
the same approved message mapping or use a synchronized
copy agreed by the team.

## 24. Deferred Features

The following features are postponed until
the core system and approved bonuses are completed:

- InfluxDB database integration.
- Multi-machine statistics.

The initial release uses CSV and JSON files only.

## 25. Docker Architecture

Docker Compose manages four services:

- collector
- brain
- web
- guard

All services communicate through shared persistent storage.

The Web service uses Nginx.

The Web service has read-only access
to monitoring data.

The Collector and Guard Dog require carefully scoped
access to the monitored Ubuntu system.

Containers should run as non-root with read-only
system access wherever possible.

Required writable directories are limited
to appropriate runtime output locations.

Privileged containers should not be required.

Host visibility must be tested for:

- CPU information.
- RAM information.
- Filesystem usage.
- Network interfaces.
- Process information.
- Temperature sensors.
- Authentication logs.
- System hostname.

The system must not silently report container-only
measurements as monitored host measurements.

## 26. Error Handling and Reliability

The system must handle:

- Missing temperature sensors.
- Unavailable system metrics.
- Missing historical records.
- Invalid data records.
- Missing JSON files.
- Unavailable security checks.
- Insufficient prediction data.
- Container restarts.
- Stale monitoring data.
- Network counter resets.
- Repeated alert conditions.

Errors must be reported clearly.

Unavailable metrics should be represented as null
in JSON and empty fields in CSV.

Historical data must persist across container restarts.

Snapshots must be written atomically.

Interrupted or incomplete historical records
must be handled safely.

Historical mood, health and achievement calculations
must use valid recorded history and verified coverage.

If additional historical fields are necessary,
the team must update DATA_CONTRACTS.md together
before implementing the change.

## 27. Testing Strategy

### Individual Stress Experiments

Every team member performs at least three experiments
on their own Ubuntu system.

Required experiments:

1. CPU stress.
2. Disk stress.
3. Memory stress.

Each experiment documents:

- Commands used.
- Start and end times.
- Hostname.
- Username.
- Screenshots of RAMbo changing mood.
- Matching historical data records.
- Expected results.
- Actual results.
- Observations.

The experiments must be performed safely.

### Functional Testing

- CPU usage calculation.
- RAM usage calculation.
- Disk threshold detection.
- Network activity calculation.
- Zombie process detection.
- Temperature fallback.
- All seven moods.
- Mood priority.
- Warning and critical alerts.
- Recovery events.
- Prediction generation.
- Security event detection.
- Health score calculation.

### Bonus Feature Testing

- Weekly memory.
- Sound effects.
- Time-of-day reactions.
- Desktop notifications.
- Achievement calculations.

### Integration Testing

- Collector to Brain communication.
- Collector to Web communication.
- Brain to Web communication.
- Guard Dog to Web communication.
- Docker Compose integration.
- Shared storage persistence.
- Host metric accuracy.

### Reliability Testing

- Missing data.
- Invalid records.
- Alert duplication.
- Stale monitoring state.
- Service restart.
- Unavailable sensors.
- Clean-machine deployment.

## 28. Evidence Pack

The evidence directory contains:

- Individual stress diaries.
- Experiment screenshots.
- Matching historical data.
- Prediction evaluation results.
- At least three genuine team bug stories.
- Component design decisions.

Each bug story includes:

- Actual error.
- Screenshot or error output.
- Initial assumption.
- Actual root cause.
- Applied fix.
- Verification evidence.

Evidence must come from actual project development.

Synthetic test data must be clearly labeled
and must not be presented as experimental evidence.

## 29. Git and GitHub Workflow

The team uses one shared GitHub repository.

Development branches:

| Branch | Owner |
|---|---|
| senses | Morad |
| brain | Habiba |
| face | Mohamed |
| guard-dog | Shahd |

The main branch contains integrated and reviewed work.

Rules:

- Avoid direct development commits to main.
- Each component is developed on its assigned branch.
- Changes are merged through pull requests.
- Another team member reviews every pull request.
- Commits must represent meaningful progress.
- Avoid committing generated runtime data.
- Never commit credentials or private keys.
- Resolve integration conflicts collaboratively.

The assignment requires at least 15 meaningful
commits across at least three weeks.

The team aims to exceed the minimum through
regular, genuine development commits.

### Pull Request Reviewers

| Developer | Reviewer |
|---|---|
| Morad | Habiba |
| Habiba | Shahd |
| Shahd | Mohamed |
| Mohamed | Morad |

AI assistance must be documented in AI_LOG.md.

## 30. Technology Stack

| Technology | Purpose |
|---|---|
| Ubuntu Linux | Operating environment |
| Bash | Monitoring and automation |
| AWK | Data processing and prediction |
| procfs and sysfs | Linux system information |
| CSV | Historical metrics |
| JSON | Structured data |
| JSON Lines | Event logs |
| HTML | Dashboard structure |
| CSS | Styling and animation |
| JavaScript | Dashboard behavior |
| Nginx | Web server |
| Docker | Containerization |
| Docker Compose | Service orchestration |
| Git | Version control |
| GitHub | Team collaboration |
| notify-send | Desktop notifications |

## 31. Implementation Phases

### Phase 1 - Environment Setup

- Ubuntu setup.
- Git installation.
- GitHub authentication.
- Repository cloning.

### Phase 2 - Project Foundation

- Project structure.
- Shared data contracts.
- System design.
- Approved user interface messages.
- Documentation.
- Development branches.

### Phase 3 - Core Implementation

- Collector.
- Brain.
- Guard Dog.
- Web dashboard.
- Docker integration.

### Phase 4 - Bonus Features

- Weekly memory.
- Mood sound effects.
- Time-of-day reactions.
- Desktop notifications.
- Achievements.

### Phase 5 - Testing and Delivery

- Stress experiments.
- Threshold calibration.
- Prediction evaluation.
- Integration testing.
- Bug stories.
- Final documentation.
- Discussion preparation.

### Phase 6 - Optional Extensions

- InfluxDB.
- Multi-machine statistics.

This phase is optional and begins only after
the approved project scope is complete.

## 32. Definition of Done

The project is considered complete when:

- All required metrics are collected correctly.
- Additional system metrics are implemented.
- All seven moods work correctly.
- Threshold alerts and recovery events work.
- The Brain estimates future resource problems.
- Predictions include technical explanations.
- All four Guard Dog checks work or clearly
  report unavailable permissions.
- The dashboard displays the approved messages.
- Live metrics and historical charts work.
- The last-hour HTML report works.
- CSV export works.
- All five approved bonus features work.
- Docker Compose runs on a clean machine.
- Historical data persists across restarts.
- Required stress diaries are complete.
- At least three real bug stories are documented.
- Design decisions and AI usage are documented.
- Git history and reviewed pull requests are complete.
- The original RAMbo creature is registered with the TA.
- Every team member contributes an original ASCII face.
- Every team member can explain their implementation.

## 33. Design Status

This document defines the agreed initial project scope,
architecture, responsibilities, personality, and messages.

Threshold values, health score weights, prediction windows,
monitoring intervals, and recovery behavior are provisional
until validated using actual measurements.

Significant design changes must be reviewed by the team,
documented, and tracked through Git.

# SoofWare - System Design

## 1. Project Overview

Project Name: SoofWare
Mascot Name: RAMbo
Slogan: Your System Has Feelings

SoofWare is a Linux system monitoring application that
represents the health of an operating system through an
interactive virtual sheep called RAMbo.

RAMbo monitors system resources, detects abnormal behavior,
predicts future problems, and communicates system conditions
through facial expressions, Egyptian comedy, alerts,
and interactive reports.

The project combines operating system concepts, Bash scripting,
process monitoring, security checks, data analysis,
web development, and containerization.

## 2. Project Objectives

- Monitor Linux system resources in real time.
- Detect abnormal resource consumption.
- Predict potential problems within the next 30 minutes.
- Detect security-related anomalies.
- Present system information through an interactive virtual pet.
- Maintain historical records for analysis and reporting.
- Provide an easy-to-deploy Docker Compose environment.

## 3. Team Responsibilities

### Morad - Collector / Senses

- CPU usage
- RAM usage
- Disk usage
- Load average
- Network activity
- CPU temperature
- Zombie processes
- Additional system metrics
- Top CPU and RAM processes
- Historical data collection
- Threshold-based alerts
- Desktop notifications

### Habiba - Brain

- Historical data analysis
- Moving average calculations
- Trend detection
- 30-minute mood prediction
- Prediction explanations
- System health score
- Weekly memory
- Achievement calculations

### Mohamed - Face and Skeleton

- Original RAMbo character design
- Seven mood expressions
- Interactive web dashboard
- Real-time charts
- Historical mood timeline
- Last-hour HTML report
- Sound effects
- Time-of-day reactions
- Achievement presentation
- CSV export
- Docker Compose integration

### Shahd - Guard Dog

- Failed login detection
- New listening port detection
- Suspicious high-CPU process detection
- File integrity monitoring
- Security event logging
- Security status reporting
- Container security

Every team member contributes at least one original mood
face and participates in testing and documentation.

## 4. System Architecture

The system consists of four independent components:

1. Collector
2. Brain
3. Web
4. Guard Dog

The Collector reads Linux system information and writes
historical records, current metrics, and system alerts.

The Brain analyzes historical data and produces predictions,
health scores, weekly memory, and achievements.

The Guard Dog monitors security-related events and writes
security status and alert records.

The Web component reads the shared files and presents
the current system condition through RAMbo.

All components communicate through a shared data directory.

Detailed file formats are defined in DATA_CONTRACTS.md.

## 5. Design Decision A - Log Format

Selected format: CSV with header.

CSV is used for historical metrics because it is:

- Easy to generate using Bash.
- Easy to process using AWK.
- Human-readable.
- Suitable for charts and statistical calculations.
- Easy to export and inspect during the project discussion.

JSON is used for current snapshots and structured outputs.

JSON Lines is used for system and security alert logs.

The collection interval is five seconds.

All timestamps are stored in UTC using ISO 8601.

The exact field names and field order are defined
in DATA_CONTRACTS.md.

## 6. Design Decision B - Thresholds

The following values are initial development thresholds.

They are provisional and must be calibrated using actual
stress experiments performed by the team.

| Metric | Warning | Critical |
|---|---|---|
| CPU usage | >= 75% | >= 90% |
| RAM usage | >= 80% | >= 95% |
| Free disk space | <= 20% | <= 10% |
| Normalized load | >= 0.8 | >= 1.2 |
| CPU temperature | >= 75 C | >= 85 C |
| Zombie processes | >= 1 | >= 5 |
| Swap usage | >= 50% | >= 80% |

Normalized load is calculated as:

Load average (1 minute) / Number of logical CPU cores

Network activity thresholds will be determined after
observing normal and high network usage.

Temperature thresholds must be adjusted for the
monitored hardware when temperature is available.

Thresholds must be configurable rather than hardcoded.

Initial alert behavior:

- Generate alerts when thresholds are crossed.
- Generate alerts when severity increases.
- Avoid repeated notifications for the same condition.
- Use a configurable notification cooldown of 60 seconds.
- Record recovery events when conditions return to normal.
- Use consecutive readings and recovery hysteresis to
  prevent rapid mood switching.

Final threshold values and their justification will be
documented after the stress experiments.

## 7. Design Decision C - Personality

Name: RAMbo

RAMbo is an original Egyptian virtual sheep.

The name combines:

- RAM: Random Access Memory.
- Ram: A male sheep.
- A humorous action-hero-inspired name.

The character must have an original appearance and must
not copy an existing cartoon or movie character.

Personality:

- Egyptian.
- Humorous.
- Expressive.
- Sometimes dramatic.
- Protective of the operating system.

Technical terms remain in English, while character
dialogue is written in Egyptian Arabic.

### Special Habit

RAMbo sneezes when network activity becomes unusually high.

The sneeze is a temporary animation and does not replace
the current system mood or hide important alerts.

### Mood Dialogue

| Mood | Dialogue |
|---|---|
| HAPPY | كله في السليم يا معلم |
| TIRED | الـ CPU جاب آخره يا جدعان |
| HUNGRY | مفيش مساحة ناكل فيها؟ |
| FEVERISH | أنا سخن ولا إيه؟ |
| SCARED | في حاجة مش مظبوطة هنا! |
| WORRIED | أنا مش مطمن للي جاي |
| SLEEPING | صحوني لما تخلصوا |

Each mood has an original sheep expression and
an ASCII representation.

## 8. Mood Detection

### HAPPY

Default mood when valid monitoring data is available
and no abnormal conditions are active.

### TIRED

Triggered by high CPU usage or high normalized load.

High RAM or swap usage may also trigger this mood
as an additional project feature.

### HUNGRY

Triggered when available disk space falls below
the configured threshold.

### FEVERISH

Triggered when CPU temperature exceeds its threshold.

When temperature is unavailable, zombie process count
is used as the alternative trigger.

### SCARED

Triggered when the Guard Dog reports an active
security-related anomaly.

### WORRIED

Triggered when the Brain predicts that a monitored
metric will cross its threshold within 30 minutes.

### SLEEPING

Triggered after five consecutive minutes of low activity.

Initial sleeping conditions:

- CPU usage below 10%.
- Normalized load below 0.2.
- Network activity below its configured idle threshold.
- No active warnings or critical conditions.

Sleeping thresholds will be calibrated during testing.

## 9. Mood Priority

When multiple mood conditions are active, RAMbo displays
one primary mood.

Initial priority from highest to lowest:

1. SCARED
2. FEVERISH
3. HUNGRY
4. TIRED
5. WORRIED
6. SLEEPING
7. HAPPY

Other active conditions remain visible in the dashboard.

Missing or stale monitoring data is represented by
a separate connection status, not a new pet mood.

The dashboard must never interpret missing data
as evidence of a healthy system.

## 10. Design Decision D - Extra Metric

Selected extra metric: Zombie Process Count.

A zombie process is a terminated process whose parent
has not yet collected its exit status.

Zombie processes are detected using Linux process
state information.

This metric demonstrates operating system concepts
related to process management and process lifecycle.

VirtualBox may not expose physical CPU temperature
sensors to the guest operating system.

Therefore:

- Real temperature is displayed when available.
- Unavailable temperature is represented as N/A.
- Zombie count is used as the alternative Feverish trigger.
- Temperature values must never be fabricated.

## 11. Additional System Metrics

The Collector also monitors:

- System uptime
- CPU core count
- Swap usage
- Total process count
- Running process count
- Logged-in user count
- Top five CPU-consuming processes
- Top five RAM-consuming processes

The Guard Dog additionally monitors listening ports.

## 12. Brain and Prediction

The Brain uses Bash and AWK to analyze historical data.

The initial prediction approach uses:

- Moving averages
- Recent historical observations
- Trend detection
- Linear trend extrapolation
- Configurable thresholds

The prediction horizon is 30 minutes.

The Brain returns:

- Predicted mood
- Current metric value
- Predicted metric value
- Risk level
- Human-readable explanation

The Brain must report insufficient data when reliable
trend calculations cannot be performed.

Predictions are estimates, not guaranteed future events.

The prediction method will be evaluated using
the team's stress experiment data.

## 13. System Health Score

The system health score ranges from 0 to 100.

Initial metric weights:

| Metric | Weight |
|---|---|
| CPU usage | 25% |
| RAM usage | 20% |
| Disk usage | 20% |
| Load average | 10% |
| Temperature or zombie count | 10% |
| Security status | 15% |

Each metric receives a penalty based on its condition:

- Normal: 0
- Warning: 0.5
- Critical: 1

Health Score = 100 * (1 - Weighted Average Penalty)

Unavailable metrics are excluded and the remaining
weights are normalized.

The dashboard indicates incomplete monitoring coverage.

If insufficient valid data exists, the score is unavailable.

The health score is an internal project indicator,
not an industry-standard system health measurement.

## 14. Guard Dog Security

The Guard Dog performs four checks:

1. Failed authentication attempts.
2. Newly detected listening ports.
3. Unknown or suspicious high-CPU processes.
4. Unexpected changes to selected monitored files.

File integrity monitoring uses SHA-256 hashes.

Listening ports and monitored files are compared
against an established baseline.

Security events are treated as potential anomalies,
not confirmed attacks.

Unavailable permissions or log sources must be
reported explicitly.

Containers should run without root privileges and
use read-only system access wherever possible.

## 15. Design Decision E - Report Style

The system provides an HTML report covering
the last 60 minutes of monitoring.

The report includes:

- Report generation timestamp
- Monitored hostname and username
- Average CPU usage
- Maximum CPU usage
- Average RAM usage
- Minimum available disk space
- Average system health score
- Mood distribution
- System alerts
- Security events
- Interactive or static charts
- Summary table

The report uses a clean, professional layout
styled with CSS.

The dashboard also supports CSV export.

Missing monitoring periods are identified rather
than represented as zero usage.

## 16. Web Dashboard

The dashboard includes:

- Animated RAMbo character
- Current mood and dialogue
- Live system metrics
- CPU and RAM charts
- Disk usage visualization
- Network activity
- Top CPU and RAM processes
- Current system health score
- Last five combined alerts
- Security status
- Future mood prediction
- Historical mood timeline
- Weekly memory
- Achievements
- Monitoring connection status
- Dark and light themes

The dashboard refreshes every five seconds.

Technical labels are displayed in English.
RAMbo communicates in Egyptian Arabic.

## 17. Approved Bonus Features

### 17.1 Weekly Memory

RAMbo remembers the worst monitored day
during the last seven days.

The worst day is determined using the lowest
average daily health score.

Days with insufficient monitoring coverage
are excluded or clearly marked as incomplete.

### 17.2 Mood Sound Effects

Play an appropriate sound when the mood changes.

The dashboard provides sound enable and mute controls.

Sounds must not repeat during every dashboard refresh.

### 17.3 Time-of-Day Reaction

RAMbo reacts differently during morning,
afternoon, evening, and night.

The dashboard theme may also change with local time.

Time-based reactions must not override active alerts.

### 17.4 Desktop Notifications

Use notify-send to display Linux desktop notifications.

A separate host-side notification script reads
new system and security alerts.

Notifications are optional when no graphical
desktop session is available.

### 17.5 Achievements

RAMbo earns achievements based on valid
historical monitoring data.

Initial achievements:

- صحة حديد: 24 hours without Feverish conditions.
- ابن حلال: 24 hours without security alerts.
- المعلم فايق: One hour without high CPU alerts.
- شبعان ومرتاح: 24 hours without low disk alerts.
- صائد الزومبي: 24 hours without zombie processes.
- ملك السيستم: Seven healthy days.

Achievements require sufficient monitoring coverage.
Missing data must not count as healthy monitoring time.

## 18. Deferred Features

The following features are postponed until the
core project and approved bonuses are completed:

- InfluxDB database integration.
- Multi-machine statistics.

The initial system uses CSV and JSON files only.

## 19. Docker Architecture

Docker Compose manages four services:

- collector
- brain
- web
- guard

All services communicate through shared persistent storage.

The Web service uses Nginx.

The Web service has read-only access to monitoring data.

The Collector and Guard Dog require carefully scoped
access to the monitored Ubuntu system.

Host CPU, memory, filesystem, network, and process
visibility must be verified during integration.

The system must not silently report container-only
metrics as host metrics.

Privileged containers should not be required.

## 20. Testing Strategy

Every team member performs at least three stress experiments:

- CPU stress
- Disk stress
- Memory stress

Each experiment records:

- Commands used
- Start and end times
- Hostname and username
- Screenshots of RAMbo changing mood
- Matching historical data records
- Observed results

Additional testing includes:

- Zombie process detection
- Network activity
- Security event detection
- Missing temperature sensors
- Missing or stale data
- Container restart
- Alert cooldown
- Prediction accuracy
- Achievement calculation
- Clean-machine Docker Compose deployment

The team documents at least three real bug stories.

## 21. Version Control

Each component has its own development branch:

- senses
- brain
- face
- guard-dog

Changes are integrated through pull requests.

Each pull request must be reviewed by another team member.

The team avoids direct commits to main.

Commits must represent meaningful development progress.

AI assistance is documented in AI_LOG.md.

## 22. Technology Stack

- Ubuntu Linux
- Bash
- AWK
- Linux procfs and sysfs
- CSV
- JSON
- HTML
- CSS
- JavaScript
- Nginx
- Docker
- Docker Compose
- Git
- GitHub
- notify-send

## 23. Definition of Done

The project is considered complete when:

- All required system metrics are collected correctly.
- All seven moods are implemented.
- Alerts and recovery events work correctly.
- The Brain generates predictions with explanations.
- The Guard Dog performs its security checks.
- The dashboard displays live and historical information.
- The last-hour report works correctly.
- All five approved bonus features are implemented.
- Docker Compose runs successfully on a clean machine.
- Required evidence and documentation are complete.
- Every team member can explain their implementation.

## 24. Design Status

This document represents the initial project design.

Thresholds, health score weights, prediction parameters,
and monitoring behavior may be refined using real
experimental results.

All significant design changes must be documented
and tracked through Git.
