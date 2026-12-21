# BRN-08: Calculate current health from validated CSV

BEGIN {
    initializeWeights()

    count = split(thresholds, entries, ";")

    for (i = 1; i <= count; i++) {
        split(entries[i], parts, ",")

        warnings[parts[1]] = parts[2] + 0
        criticals[parts[1]] = parts[3] + 0
        directions[parts[1]] = parts[4]
    }
}

NR == 1 {
    next
}

{
    if ($1 > now || $1 < cutoff)
        next

    if (latestTime != "" && $1 < latestTime)
        next

    latestTime = $1

    values["cpu_percent"] = $4
    values["ram_percent"] = $5
    values["disk_free_percent"] = $6
    values["temperature_c"] = $12
    values["normalized_load"] = normalizedLoad($7, $16)
    values["swap_percent"] = $14
    values["zombie_count"] = $13
}

END {
    score = calculateHealth(values, warnings, criticals, directions, minCoverage)

    if (score == "null")
        print "Health Score: null"
    else
        printf "Health Score: %.2f\n", score

    printf "Monitoring Coverage: %d\n", healthCoverage

    if (latestTime == "")
        print "Health Status: unavailable"
    else if (score == "null")
        print "Health Status: insufficient_data"
    else if (healthCoverage < 100)
        print "Health Status: partial"
    else
        print "Health Status: ready"
}
