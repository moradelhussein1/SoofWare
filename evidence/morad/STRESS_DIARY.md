# Morad - Collector Stress Diary

## Environment

- Hostname: morad-VirtualBox
- Username: morad
- Operating system: Ubuntu Linux
- Virtualization: Oracle VirtualBox
- Allocated CPU cores: 4
- Available RAM: approximately 3398 MiB

## Experiment 1 - CPU Stress

### Initial sensor test

Expected:
CPU utilization increases during stress and decreases afterward.

Actual:
Multiple readings reached 100%.
After stress, CPU usage returned to 12.67%.

Result:
CPU reaction and recovery observed.

Exact command and timestamps:
Not retained in the available evidence.

### Integration experiment

Date: 2026-12-18
Start UTC: 00:25:12
End UTC: 00:25:57

Command:

    stress-ng --cpu 4 --cpu-load 85 --timeout 45s --metrics-brief

Actual results:
- Peak recorded Collector CPU usage: 46.76%.
- Mean of eight elevated recorded CPU readings: 44.02%.
- Both readings remained below the 75% warning threshold.
- stress-ng completed successfully.
- Temperature alerts were generated using physical host readings.

Observation:
The recorded CPU utilization was lower than expected from
the stressor's reported CPU time.

Follow-up validation:
Four completed near-synchronized comparisons against Linux top
produced a mean absolute difference of approximately
0.34 percentage points under low-load conditions.

Status:
Low-load calculation comparison passed.
High-load CPU integration remains inconclusive.

## Experiment 2 - Memory Stress

Command:

    stress-ng --vm 1 --vm-bytes 512M --vm-keep --timeout 20s

Expected:
RAM utilization increases and recovers after allocated memory
is released.

Actual results:

- Before: 41.54%.
- Maximum observed during test: 57.64%.
- After: 40.75%.
- stress-ng completed successfully.

Status:
RAM metric response and recovery passed.

Exact start and end timestamps:
Not retained in the available evidence.

## Experiment 3 - Disk Stress

Method:
Create a temporary 1 GiB test file and remove it afterward.

Expected:
Disk usage increases during file creation and returns to
its original level after deletion.

Actual results:

- Before: 37.23% used.
- During: 40.77% used.
- After: 37.23% used.

Status:
Disk metric response and cleanup passed.

Exact command and timestamps:
Not retained in the available evidence.

## Evidence Limitations

These experiments use actual observations.

Missing timestamps, commands and screenshots must not
be fabricated.

RAMbo mood screenshots should be added after Dashboard
integration.

The RAM and disk experiments validate metric response;
they do not demonstrate a warning threshold crossing.

