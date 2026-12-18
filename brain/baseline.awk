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

    for (i = 4; i <= 6; i++) {
        if ($i == "")
            continue

        value = $i + 0

        if (count[i] == 0) {
            minimum[i] = value
            maximum[i] = value
        }

        if (value < minimum[i])
            minimum[i] = value

        if (value > maximum[i])
            maximum[i] = value

        sum[i] += value
        count[i]++
        total++
    }
}

END {
    print "=== Historical Statistics and Baseline ==="

    for (i = 4; i <= 6; i++) {
        print ""
        print names[i]

        if (count[i] > 0) {
            average = sum[i] / count[i]

            printf "Average: %.2f%%\n", average
            printf "Minimum: %.2f%%\n", minimum[i]
            printf "Maximum: %.2f%%\n", maximum[i]
            printf "Count: %d\n", count[i]
            printf "Baseline: %.2f%%\n", average
        } else {
            print "Average: N/A"
            print "Minimum: N/A"
            print "Maximum: N/A"
            print "Count: 0"
            print "Baseline: N/A"
        }
    }

    if (total == 0) {
        print "Error: No usable historical measurements." > "/dev/stderr"
        exit 1
    }
}
