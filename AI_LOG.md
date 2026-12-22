
# SoofWare - AI Usage Log

## Purpose

This document records the use of AI tools during
the planning, development, testing, and documentation
of SoofWare.

Team members remain responsible for understanding,
reviewing, testing, and explaining their work.

## Usage History

| Contributor | AI Tool | Request | What Was Kept | What Was Changed |
|---|---|---|---|---|
| Morad | ChatGPT | Project planning and task distribution | Modular architecture and development roadmap | Team responsibilities were reassigned |
| Morad | ChatGPT | Project identity and mascot suggestions | Egyptian sheep concept and SoofWare name | Mascot renamed to RAMbo |
| Morad | ChatGPT | Ubuntu and Git setup assistance | Environment setup and authentication instructions | VirtualBox settings adjusted based on troubleshooting |
| Morad | ChatGPT | Egyptian dashboard dialogue | Comic interface and bilingual presentation | Multiple messages and achievement names revised |
| Morad | ChatGPT | Architecture and shared data contracts | CSV and JSON communication approach | Scope refined to defer InfluxDB and multi-machine statistics |
| Morad | ChatGPT | System design documentation | Initial design structure and agreed requirements | Personality, messages and project scope customized |
| Morad | ChatGPT | Habiba onboarding guide | GitHub workflow and Brain implementation guidance | Adapted to Habiba's assigned component |
| Morad | ChatGPT | Repository documentation | Initial README and project setup guidance | Review and update as implementation progresses |

## Logging Rules

Every team member must record significant AI usage.

Each new entry should contain:

- Contributor.
- Date.
- AI tool.
- Request or question.
- Suggestions that were accepted.
- Suggestions that were modified or rejected.
- Verification performed, when applicable.

AI-generated suggestions must be reviewed
before being included in the project.

Experimental results, bug stories and testing evidence
must come from actual team work.

## BRN-01 - Historical Data Validation

- Contributor: Habiba
- Date: 2026-12-17 to 2026-12-18
- AI Tool: ChatGPT
- Request: Assistance with implementing and understanding historical CSV validation using Bash and AWK.

### Accepted Suggestions
- File existence, readability and empty file checks.
- CSV header validation according to DATA_CONTRACTS.md.
- UTC timestamp and calendar validation.
- Numeric field and percentage validation.
- Missing measurement handling without replacing values with zero.
- Malformed row detection.
- Filtering invalid historical records.
- Configurable stale data detection.
- Synthetic test fixture creation.
- Ubuntu and VirtualBox troubleshooting.

### Modified or Rejected Suggestions
- Separate AWK validation blocks were combined into one block.
- Invalid records are excluded from future calculations.
- Missing numeric measurements remain empty.
- Implementation was limited to BRN-01.
- Timestamp and numeric formats follow the current contract examples and require confirmation during integration.

### Verification Performed
- Bash syntax checks.
- Missing, empty and non-empty file tests.
- Valid and invalid CSV header tests.
- Invalid timestamp and numeric field tests.
- Malformed row and combined validation tests.
- Missing measurement and zero value tests.
- Header-only file test.
- Fresh and stale data tests.

The observed test outputs matched the expected results
at each development stage.

All test fixtures are synthetic.
No real stress experiments or Collector integration
tests were performed during this task.

## BRN-02 - Historical Statistics and Baseline

- Contributor: Habiba
- Date: 2026-12-18
- AI Tool: ChatGPT
- Request: Implement historical statistics and baseline calculations using Bash and AWK.

### Accepted Suggestions
- Create a separate baseline.awk script.
- Reuse BRN-01 validation before statistical analysis.
- Calculate average, minimum, maximum and count for CPU, RAM and free disk space.
- Preserve missing measurements without converting them to zero.
- Add a --baseline execution mode.
- Handle insufficient historical data.

### Modified or Rejected Suggestions
- Use the arithmetic mean as a preliminary baseline.
- Use all available valid historical measurements without a fixed time window.
- Keep the baseline separate from health scoring and prediction.
- No changes were made to the shared data contracts.

### Verification Performed
- Normal synthetic data test.
- Missing measurement and zero value test.
- Invalid record filtering test.
- Header-only and insufficient data test.
- Bash syntax and Git whitespace checks.

Observed averages and measurement counts matched
the expected synthetic test results.

Real Collector integration and experimental baseline
evaluation are pending.
## Morad - Collector Development

AI assistance:
- Explained Linux procfs and system resource measurements.
- Assisted with Bash function implementation and debugging.
- Suggested the VirtualBox temperature workaround.
- Assisted with PowerShell and Ubuntu host relay scripts.
- Helped implement atomic JSON writing and CSV generation.
- Assisted with alert state, hysteresis and recovery logic.
- Generated automated test scripts and Docker configuration.
- Helped prepare component documentation.

Human verification:
- Morad executed the implementation on Ubuntu VirtualBox.
- Morad performed resource stress experiments.
- Actual command outputs were used for debugging.
- All 11 alert test assertions passed.
- Ubuntu and Docker measurements were compared successfully
  in normal monitoring conditions.

Limitations:
- Elevated CPU load validation requires further investigation.
- Synthetic alert test fixtures are not experimental readings.
- Cross-machine deployment and final team integration remain
  subject to testing.


## BRN-05 - Thirty-Minute Predictions

- Contributor: Habiba
- Date: 2026-12-18
- AI Tool: ChatGPT
- Request: Implement thirty-minute resource predictions using Bash and AWK.

### Accepted Suggestions
- Reuse validated historical data and linear trend calculations.
- Extrapolate CPU, RAM and free disk space for thirty minutes.
- Limit predicted percentages to the range from 0 to 100.
- Read configurable thresholds from config/thresholds.json.
- Detect predicted warning and critical threshold crossings.
- Determine predicted mood and risk level.
- Generate human-readable prediction explanations.
- Handle missing, insufficient and stale measurements.

### Modified or Rejected Suggestions
- Use linear extrapolation without machine learning.
- Preserve missing measurements instead of treating them as zero.
- Apply mood priority when multiple resource problems are predicted.
- Use a preliminary risk mapping based on predicted severity.
- Return null when no reliable mood or risk prediction is available.
- Keep JSON output implementation separate for BRN-06.

### Verification Performed
- Increasing CPU usage test.
- Increasing RAM usage test.
- Stable disk space test.
- Missing measurement test.
- Insufficient historical data test.
- Stale historical data test.
- Decreasing resource usage test.
- Low disk space prediction test.
- Malformed CSV row validation test.

All nine listed synthetic test checks produced the expected results.

### Limitations
- Risk mapping requires confirmation against the shared data contract.
- Predictions are extrapolated from the latest valid measurement.
- Linear extrapolation does not guarantee future resource usage.
- No real resource stress experiments were performed.
- Collector integration and JSON output verification are pending.

### Final Review
- Added explanations for insufficient historical data.
- Updated risk mapping to classify new threshold crossings as HIGH.
- Verified the CPU prediction example from 65% to 85% using synthetic data.
- Verified insufficient data explanations.
- Both additional synthetic tests produced the expected results.
- Final risk mapping remains subject to team confirmation.

## BRN-06 - Prediction JSON Generation

### AI Assistance
- Assisted with prediction metric selection and status classification.
- Assisted with implementing prediction.sh using Bash, AWK and jq.
- Assisted with atomic file writing and JSON contract validation.
- Suggested synthetic test cases and terminal verification commands.

### Implementation
- Updated brain/trend.awk to select the prediction metric.
- Added ready, insufficient_data and unavailable statuses.
- Created brain/prediction.sh to generate prediction.json.
- Created brain/validate_prediction.jq to validate the JSON structure.
- Added atomic writing using a temporary file and rename.
- Added an optional output path for isolated testing.
- Missing or unavailable predictions use null values.

### Verification
- Increasing CPU: PASS (TIRED, HIGH).
- Decreasing usage: PASS (HAPPY, LOW).
- Low disk space: PASS (HUNGRY, HIGH).
- Insufficient data: PASS.
- Stale data: PASS.
- Missing history file: PASS.
- Stable data: PASS (HAPPY, LOW).
- Malformed data: PASS.
- Invalid prediction rejection: PASS.
- Bash syntax check: PASS.
- Git diff whitespace check: PASS.

### Decisions and Limitations
- Metric selection follows predicted mood priority.
- CPU is selected when CPU and RAM have equal risk.
- Risk level represents the highest predicted risk across metrics.
- Healthy predictions use null for the selected metric and values.
- These selection and nullable-field decisions require team confirmation.
- JSON generation currently depends on the trend text output.
- Tests used synthetic data, not real system stress experiments.
- Live Collector integration and concurrent reader testing remain pending.
- Analytics features are outside the current implementation scope.

## BRN-07 - Automated Brain Testing

### AI Assistance
- Assisted with designing the automated test suite.
- Suggested test cases and expected results.
- Assisted with Bash assertions and JSON validation.
- Assisted with testing atomic writing failure handling.

### Implementation
- Created tests/brain/run_tests.sh.
- Added synthetic_stable.csv.
- Reused existing synthetic CSV test files.
- Added automatic pass and fail counters.
- Added final test summary and exit codes.
- Used temporary files to avoid modifying runtime data.

### Verification Results
- Prerequisite checks: 4 passed.
- Historical data validation: 10 passed.
- Baseline statistics: 5 passed.
- Moving averages: 8 passed.
- Linear trends and predictions: 32 passed.
- Prediction JSON validation: 9 passed.
- Atomic writing failure handling: 3 passed.
- Missing and zero values: 6 passed.

### Final Results
- Passed: 77
- Failed: 0
- Total verification checks: 77
- Exit code: 0
- Bash syntax check: PASS.

### Decisions and Limitations
- All data tests used synthetic CSV files.
- No real system stress experiments were performed.
- Atomic writing tests verified preservation of previous JSON after validation failure.
- Concurrent reader testing remains pending.
- Live Collector integration remains pending.
- Some baseline assertions check values without matching metric names.
- Risk mapping and nullable-field decisions require team confirmation.
- Analytics features remain outside the current scope.

## BRN-08 - System Health Score

### AI Assistance
- Assisted with designing the weighted health score formula.
- Assisted with implementing metric classification using AWK.
- Suggested dynamic threshold loading using jq.
- Assisted with handling missing, invalid and stale readings.
- Suggested automated tests and expected results.
- Corrected AWK function call syntax.

### Implementation
- Created brain/health_score.awk.
- Created brain/health_current.awk.
- Created brain/health_score.sh.
- Created tests/brain/run_health_tests.sh.
- Reused existing historical data validation.
- Loaded thresholds dynamically from config/thresholds.json.
- Added support for quoted timestamps.
- Selected the latest valid and fresh historical reading.
- Added monitoring coverage and health status reporting.

### Health Score Formula

Health Score = (Earned Weight / Available Weight) * 100

Metric weights:
- CPU usage: 25
- RAM usage: 20
- Disk free space: 20
- Temperature: 15
- Normalized load: 10
- Swap usage: 5
- Zombie processes: 5

Metric classification:
- Normal: full metric weight.
- Warning: half metric weight.
- Critical: zero metric weight.
- Unavailable: excluded from available weight.

Normalized load = load_1m / cpu_cores

### Configuration
- BRAIN_THRESHOLDS_FILE: threshold configuration path.
- BRAIN_MIN_HEALTH_COVERAGE: minimum coverage, default 60%.
- BRAIN_STALE_SECONDS: freshness limit, default 15 seconds.
- BRAIN_REFERENCE_TIME: optional reference time for testing.

### Verification Results
- Healthy system: PASS.
- Warning and critical boundaries: PASS.
- Low disk space boundaries: PASS.
- Missing temperature: PASS.
- Insufficient coverage: PASS.
- Stale readings: PASS.
- Invalid numeric values: PASS.
- Quoted timestamps: PASS.
- Normalized load: PASS.
- Missing history: PASS.
- Dynamic thresholds: PASS.
- Future timestamps: PASS.
- Latest reading selection: PASS.
- Zero CPU cores: PASS.
- Missing primary metrics: PASS.

### Final Results
- Health score checks passed: 27
- Health score checks failed: 0
- Previous Brain checks passed: 77
- Previous Brain checks failed: 0
- Total verification checks: 104

### Decisions and Limitations
- Accepted AI assistance for metric classification and weighted scoring.
- Modified generated AWK code to correct syntax errors.
- Missing metrics are excluded instead of being treated as healthy.
- Partial monitoring coverage is reported separately from the score.
- Minimum monitoring coverage defaults to 60%.
- The updated metric weights and minimum coverage require team confirmation.
- Existing validation requires usable CPU, RAM or disk measurements.
- All verification used synthetic CSV data.
- Live Collector integration remains pending.
- Dashboard coverage display requires coordination with the Web team.
- Analytics JSON integration will be implemented in BRN-11.
- No runtime data files were modified or committed.

## BRN-09 - Weekly Memory

### AI Assistance
AI was used to assist with the design, implementation,
testing, and debugging of the weekly memory feature.

### Implementation
- Analyze historical records from the last 168 hours.
- Group readings by UTC calendar date.
- Reuse BRN-08 weighted health score functions.
- Calculate average daily health scores.
- Identify the day with the lowest eligible health score.
- Identify the metric contributing most to health loss.
- Calculate temporal monitoring coverage.
- Exclude days with insufficient monitoring coverage.
- Distinguish complete, partial, and insufficient history.
- Prevent duplicate monitoring slots from affecting averages.
- Support quoted timestamps and historical CSV validation.

### Accepted AI Suggestions
- Reusing existing health score functions.
- Using unique monitoring slots to calculate coverage.
- Using weighted metric penalties to explain the worst day.
- Generating synthetic historical data for automated testing.

### Modified AI Suggestions
- Adjusted coverage calculations for partial calendar days.
- Updated complete-week detection using expected monitoring slots.
- Excluded duplicate slots from daily score calculations.
- Used configurable coverage thresholds.

### Rejected Approaches
- Treating missing readings as healthy measurements.
- Selecting a worst day from insufficient monitoring data.
- Counting duplicate readings as additional monitoring coverage.
- Fabricating historical scores for missing days.

### Implementation Decisions
- Rolling weekly window: 168 hours.
- Calendar grouping: UTC.
- Default collection interval: 5 seconds.
- Default minimum daily monitoring coverage: 80%.
- Default minimum metric coverage: 60%.
- First valid reading is retained per monitoring slot.
- Equal daily scores are resolved using the earliest date.
- Equal metric penalties are resolved alphabetically.
- A complete week requires all expected monitoring slots.

### Verification
- BRN-01 to BRN-07: 77/77 checks passed.
- BRN-08: 27/27 checks passed.
- BRN-09: 30/30 checks passed.
- Total: 134/134 checks passed.
- Bash syntax validation passed.

### Limitations and Pending Integration
- Coverage thresholds require team confirmation.
- Testing was performed using synthetic historical records.
- Live Collector integration remains to be verified.
- The rolling window may span eight UTC calendar dates.
- Historical validation requires usable CPU, RAM, or disk data.
- Weekly status is currently reported through text output.
- Publishing analytics.json is deferred to BRN-11.
- No Collector, Web, or existing prediction files were modified.
- No runtime data files are included in the commit.

## BRN-10 — Achievement Analysis

### Implementation
- Created brain/achievements.awk.
- Created brain/achievements.sh.
- Created tests/brain/run_achievement_tests.sh.
- Implemented five achievement types:
  - No Fever: 24 hours.
  - Cool Processor: 24 hours.
  - RAMbo Survivor: 24 hours.
  - No Zombies: 24 hours.
  - Healthy Week: 7 days.
- Calculated achievement progress using validated historical readings.
- Used dynamic thresholds from config/thresholds.json.
- Recorded the first verified unlock timestamp within the analysis window.
- Prevented missing readings and monitoring gaps from increasing progress.
- Handled identical and conflicting duplicate readings.
- Supported missing temperature through the documented zombie fallback.
- Reset current streak progress when monitoring becomes stale.

### AI Assistance Accepted
- Achievement calculation functions.
- Continuous healthy duration tracking.
- Dynamic threshold loading.
- Synthetic history generation.
- Automated achievement tests.

### AI Assistance Modified
- Initialized conflictingSlots as an AWK array to prevent runtime errors.
- Corrected multiline AWK syntax in the automated test generator.
- Added strict monitoring gap handling.
- Added conflicting duplicate detection.

### AI Assistance Rejected
- Fabricating missing measurements.
- Counting unavailable monitoring as healthy time.
- Unlocking achievements without sufficient historical evidence.
- Committing generated runtime data.

### Testing Results
- Existing Brain tests: 77 passed, 0 failed.
- Health Score tests: 27 passed, 0 failed.
- Weekly Memory tests: 30 passed, 0 failed.
- Achievement tests: 26 passed, 0 failed.
- Total: 160 passed, 0 failed.
- Full 24-hour synthetic monitoring test passed.
- Full 7-day synthetic monitoring test passed.

### Limitations and Coordination
- Achievement analysis currently uses a rolling seven-day window.
- Permanent achievement persistence requires team agreement.
- Achievement IDs and durations require dashboard and design coordination.
- Cool Processor uses the new 24-hour requirement instead of the
  original one-hour design.
- Survivor and Healthy Week currently evaluate resource health,
  not security monitoring.
- Monitoring gaps greater than the configured collection interval
  reset the healthy streak.
- Invalid rows are excluded by the shared historical validator.
- Conflicts involving rejected duplicate rows are not detected.
- Additional manual tests passed: invalid history, future timestamps,
  and dynamic threshold configuration.
- Testing used synthetic data; live Collector integration remains pending.
- Analytics JSON publication will be implemented in BRN-11.

## BRN-11 - Analytics JSON Integration

### AI Assistance
AI assisted with integrating Health Score, Weekly Memory,
and Achievements into a unified analytics JSON file.

### Accepted
- JSON generation using jq.
- Schema validation before publication.
- Atomic file replacement.
- UTC timestamp formatting.
- File permissions set to 644.
- Temporary file cleanup.
- Preservation of previous JSON when generation fails.

### Modified
- Added a shared history snapshot so all analytics
  components process the same historical data.
- Added configurable output paths for isolated testing.
- Combined validation, atomic writing, tests, and
  documentation into one commit.

### Rejected
- Direct writing to analytics.json without validation.
- Fabricating scores when historical data is unavailable.
- Publishing invalid or incomplete JSON.
- Committing generated runtime data.

### Verification
- Original Brain: 77 passed.
- Health Score: 27 passed.
- Weekly Memory: 30 passed.
- Achievements: 26 passed.
- Analytics: 28 passed.
- Total: 188 passed, 0 failed.

### Integration Notes
- Default output: data/analytics.json.
- Missing health scores are represented as null.
- Achievement IDs follow the BRN-10 implementation.
- Monitoring coverage is not published as an additional
  JSON field pending dashboard contract coordination.
- Live Collector and Nginx integration remain unverified.
- Continuous 30-second refresh will be implemented in BRN-13.
- The history snapshot ensures consistent input between
  analytics components but does not lock Collector writes.


## BRN-12 - Comprehensive Automated Testing

### AI Assistance
AI assisted with reviewing existing test coverage,
adding missing integration tests, and creating
a unified test runner.

### Accepted
- Added 15 extended integration tests.
- Tested warning and critical health scores.
- Tested missing temperature measurements.
- Tested stale, invalid, and future historical readings.
- Verified analytics JSON schema.
- Created a unified runner for all six test suites.

### Modified
- Reused existing test suites instead of duplicating tests.
- Extended testing to cover final analytics JSON output.

### Rejected
- Removing existing regression tests.
- Treating missing measurements as healthy readings.
- Using fabricated runtime monitoring data.
- Committing generated runtime files.

### Verification
- Original Brain: 77/77 passed.
- Health Score: 27/27 passed.
- Weekly Memory: 30/30 passed.
- Achievements: 26/26 passed.
- Analytics: 28/28 passed.
- Extended Integration: 15/15 passed.

Total: 203 passed, 0 failed.

### Run All Tests
./tests/brain/run_all_tests.sh

### Limitations
Tests use synthetic historical data.
Live Collector and Nginx integration remain unverified.

## Animated RAMbo Welcome Introduction

- AI assistance: ChatGPT assisted with SVG animations,
  the welcome dialog, session storage and replay controls.
- The original 2D RAMbo design was preserved.
- Language support and other visual upgrades were excluded.
- Full integration testing remains pending.

## GRD-01 to GRD-10 - Guard Dog Implementation

- Contributor: Morad
- Date: 2026-12-22
- AI Tool: ChatGPT

### Accepted Suggestions

- Authentication monitoring using journalctl and jq.
- Listening port monitoring using ss and baseline comparison.
- Configurable suspicious process watchlist.
- SHA-256 file integrity monitoring.
- Security classification and Egyptian Arabic alerts.
- Atomic JSON publication.
- Duplicate alert prevention and recovery events.
- Unavailable measurement handling.
- Process locking to prevent duplicate Guard instances.
- Docker host monitoring with restricted privileges.
- Automated tests using isolated synthetic data.

### Modified or Rejected Suggestions

- Suspicious processes are treated as anomalies rather
  than confirmed malicious processes.
- Automatic process termination and port blocking were excluded.
- Real system files were not modified during testing.
- Port baselines require explicit review before changes.
- Fixed AWK port validation to force numeric comparison
  instead of potentially comparing port values as strings.
- Updated regression testing to cover port 8080.

### Verification

- 27 automated checks passed.
- Live listening port detection verified.
- Native security status generation verified.
- Docker single-collection monitoring verified with all
  four security checks reporting OK.
- Runtime baseline files excluded from Git.

## BRN-13 - Dockerfile, Continuous Runner and Documentation

### Accepted AI Suggestions
- Implement a continuous Brain runner with a 30-second refresh interval.
- Support single-cycle execution using --once.
- Use Ubuntu 24.04 to match the Collector environment.
- Run the Brain container as non-root UID/GID 1000.
- Install Bash, GNU AWK, jq and Coreutils.
- Document dependencies, configuration, execution and analysis rules.

### Modified AI Suggestions
- Added error handling so continuous execution can retry failed cycles.
- Added a non-zero exit status for failed single-cycle execution.
- Fixed prediction.json permissions before atomic publication.
- Added support for quoted CSV timestamps.
- Preserved comma-separated CSV output and existing diagnostic messages.

### Rejected AI Suggestions
- Modifying shared Docker Compose without team coordination.
- Running the Brain container with privileged access.
- Fabricating predictions or health scores for unavailable data.
- Committing generated runtime JSON or CSV files.

### Testing Results
- All 203 automated regression tests passed.
- Zero automated regression test failures.
- Docker image build completed successfully.
- Non-root container execution verified.
- Missing history handled correctly.
- Continuous refresh and shutdown verified.
- Tested 17281 synthetic historical measurements.
- Quoted timestamp processing verified.
- Prediction and analytics JSON validation passed.
- Both output files use permissions 644.

### Limitations
- Live multi-container integration requires team testing.
- Shared data directory permissions require coordination.
- Long analysis cycles may exceed the refresh interval.
- Health score weights and achievement rules require team agreement.
- Achievement persistence is limited to available historical data.

## Final System Integration

- Contributor: Morad
- Date: 2026-12-22
- AI Tool: ChatGPT

### Accepted Suggestions

- Unified launcher for all monitoring components.
- Collector readiness checks before Brain startup.
- Service process-group cleanup.
- Single-instance launcher locking.
- Integration with the continuous Brain runner.
- Automatic Guard Dog startup after the Web Server.
- Combined component and live API testing.
- Isolated synthetic-data simulation.
- Simulated analytics, achievements and security alerts.

### Modified Suggestions

- Sleeping duration reduced to 15 seconds only in simulation.
- Real-world sleeping duration preserved at five minutes.
- Real disk-filling stress tests replaced with bounded tests
  and isolated mood simulation for presentation purposes.

### Verification

- Final automated test report: 10 suites passed, 0 failed.
- Live Analytics API verified.
- Guard Dog Docker monitoring verified.
- Sleeping simulation verified.
- Runtime and simulation data kept separate.

