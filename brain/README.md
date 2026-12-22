# SoofWare Brain

The Brain analyzes historical Linux system metrics and generates
predictions, health scores, weekly memory, and achievements.

## Dependencies

- Bash
- GNU AWK (gawk)
- jq
- GNU Coreutils
- Docker (optional for local execution)

## Input

data/history.csv

Thresholds are loaded from config/thresholds.json.

## Outputs

- data/prediction.json
- data/analytics.json

JSON files are validated before atomic publication.
Both output files use permissions 644.

## Local Execution

Run one analysis cycle:

    bash brain/run.sh --once

Run continuously:

    bash brain/run.sh

## Docker Execution

Run from the repository root:

    sudo docker build -f brain/Dockerfile -t soofware-brain .

    sudo docker run --rm \
        -v "$(pwd)/data:/app/data" \
        soofware-brain

The container runs as UID/GID 1000.
The shared data directory must be writable by this user
and readable by the dashboard service.

## Environment Variables

| Variable | Default |
|---|---|
| SOOFWARE_DATA_DIR | Project data directory |
| BRAIN_REFRESH_INTERVAL | 30 seconds |
| BRAIN_COLLECTION_INTERVAL | 5 seconds |
| BRAIN_STALE_SECONDS | 15 seconds |
| BRAIN_MA_WINDOW | 12 samples |
| BRAIN_TREND_WINDOW | 12 samples |
| BRAIN_MIN_HEALTH_COVERAGE | 60% |
| BRAIN_MIN_DAILY_COVERAGE | 80% |
| BRAIN_REFERENCE_TIME | Current UTC time |

BRAIN_REFERENCE_TIME can be set for deterministic testing.

## Prediction

The Brain uses moving averages and linear trend analysis
to estimate resource conditions over the next 30 minutes.

Unavailable or insufficient data does not produce
fabricated predictions.

## Health Score

| Metric | Weight |
|---|---|
| CPU | 25 |
| RAM | 20 |
| Disk Free | 20 |
| Temperature | 15 |
| Normalized Load | 10 |
| Swap | 5 |
| Zombie Processes | 5 |

Normal metrics retain their full weight.
Warning metrics retain half their weight.
Critical metrics retain zero weight.

Health Score = 100 * Earned Weight / Available Weight

Unavailable metrics are excluded.
Insufficient monitoring coverage produces a null score.

## Weekly Memory

Analyzes available observations from the previous seven days.
Identifies the worst eligible day and its main reason.
Incomplete monitoring is not treated as healthy monitoring.

## Achievements

- No Fever: 24 hours
- Cool Processor: 24 hours
- RAMbo Survivor: 24 hours
- No Zombies: 24 hours
- Healthy Week: 7 days

Achievements require valid continuous monitoring.
Missing observations and monitoring gaps cannot
contribute to a healthy streak.

Survivor and Healthy Week evaluate resource health.
Achievement history is limited to the available seven-day window.

## Automated Testing

    bash tests/brain/run_all_tests.sh

## Integration Notes

The Brain refreshes approximately every 30 seconds.
Long analysis cycles may exceed this interval.

The Brain container does not require privileged execution.

Shared Docker Compose configuration must be coordinated
with the Collector, Web, and Guard components.

Live multi-container integration requires team testing.
