# BRN-03: Moving average calculations

BEGIN {
    names[4] = "CPU"
    names[5] = "RAM"
    names[6] = "Disk Free"
}

NR == 1 { next }

{
    if ($1 > now) {
        print "Skipped future timestamp:", $1 > "/dev/stderr"
        next
    }

    if (rows > 0 && $1 < previous) {
        print "Error: Historical rows are out of order." > "/dev/stderr"
        failed = 1
        exit 1
    }

    previous = $1
    slot = rows % window

    for (i = 4; i <= 6; i++) {

        if ((slot, i) in samples) {
            sum[i] -= samples[slot, i]
            count[i]--
            delete samples[slot, i]
        }

        if ($i != "") {
            value = $i + 0

            samples[slot, i] = value
            sum[i] += value
            count[i]++
        }
    }

    rows++
}

END {
    if (failed)
        exit 1

    print "=== Moving Averages ==="
    print "Window size:", window
    print "Rows in window:", (rows < window ? rows : window)

    for (i = 4; i <= 6; i++) {

        if (count[i] > 0)
            printf "%s Moving Average: %.2f%%\n", names[i], sum[i] / count[i]
        else
            printf "%s Moving Average: N/A\n", names[i]

        printf "%s Count: %d/%d\n", names[i], count[i] + 0, window

        total += count[i]
    }

    if (total == 0) {
        print "Error: No usable measurements in moving window." > "/dev/stderr"
        exit 1
    }
}
