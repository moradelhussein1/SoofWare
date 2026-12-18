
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

