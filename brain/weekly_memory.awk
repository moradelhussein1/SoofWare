# BRN-09: Weekly memory analysis

BEGIN {
    FS = ","

    initializeWeights()
    if (collectionInterval == 0)
        collectionInterval = 5

    if (minDailyCoverage == 0)
        minDailyCoverage = 80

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
    timestamp = $1

    if (timestamp < weekStart || timestamp > now)
        next

    day = substr(timestamp, 1, 10)

    dailyRows[day]++
    totalRows++

    values["cpu_percent"] = $4
    values["ram_percent"] = $5
    values["disk_free_percent"] = $6
    values["temperature_c"] = $12
    values["normalized_load"] = normalizedLoad($7, $16)
    values["swap_percent"] = $14
    values["zombie_count"] = $13

    score = calculateHealth(values, warnings, criticals, directions, minCoverage)

    if (score == "null") {
        insufficientRows[day]++
        next
    }

    slotKey = int(timestampEpoch(timestamp) / collectionInterval)

    if ((day, slotKey) in seenSlots)
        next

    dailyScoreSum[day] += score
    dailyCoverageSum[day] += healthCoverage
    dailyValidRows[day]++
    recordPenalties(day)
    recordMonitoringSlot(day, timestamp)
}

END {
    PROCINFO["sorted_in"] = "@ind_str_asc"

    for (day in dailyRows) {

        print "Day:", day

        if (dailyValidRows[day] == 0) {
            print "Daily Health Score: null"
            print "Status: insufficient_data"
        } else {
            average = dailyScoreSum[day] / dailyValidRows[day]
            coverage = dailyCoverageSum[day] / dailyValidRows[day]

            printf "Daily Health Score: %.2f\n", average
            printf "Average Metric Coverage: %.2f\n", coverage
        }

        print "Total Readings:", dailyRows[day]
        print "Valid Score Readings:", dailyValidRows[day] + 0
        print "Insufficient Readings:", insufficientRows[day] + 0
        print "-------------------------"
    }
}

# Calculate each metric contribution to health loss
function recordPenalties(day, metric, condition, points, penalty) {

    for (metric in weights) {

        condition = classifyMetric(values[metric], warnings[metric], criticals[metric], directions[metric])

        points = retainedWeight(condition, weights[metric])

        if (points < 0)
            continue

        penalty = (weights[metric] - points) / healthCoverage * 100

        dailyPenalty[day, metric] += penalty
    }
}

# Identify the worst monitored day
END {
    worstDay = ""
    worstScore = 101

    for (day in dailyValidRows) {

        if (dailyValidRows[day] == 0 || getDailyCoverage(day) < minDailyCoverage)
            continue

        average = dailyScoreSum[day] / dailyValidRows[day]

        if (average < worstScore || (average == worstScore && day < worstDay)) {
            worstScore = average
            worstDay = day
        }
    }

    print "=== Weekly Memory Summary ==="

    if (worstDay == "") {
        print "Worst Day: null"
        print "Health Score: null"
        print "Reason: Insufficient monitoring data"
    } else {

        reasons["cpu_percent"] = "High CPU usage"
        reasons["ram_percent"] = "High RAM usage"
        reasons["disk_free_percent"] = "Low disk free space"
        reasons["temperature_c"] = "High CPU temperature"
        reasons["normalized_load"] = "High normalized load"
        reasons["swap_percent"] = "High swap usage"
        reasons["zombie_count"] = "Zombie processes detected"

        worstMetric = ""
        highestPenalty = 0

        for (metric in weights) {

            penalty = dailyPenalty[worstDay, metric]

            if (penalty > highestPenalty || (penalty > 0 && penalty == highestPenalty && metric < worstMetric)) {
                highestPenalty = penalty
                worstMetric = metric
            }
        }

        if (worstMetric == "")
            reason = "No threshold violations in valid readings"
        else
            reason = reasons[worstMetric]

        print "Worst Day:", worstDay
        printf "Health Score: %.2f\n", worstScore
        print "Reason:", reason
    }
}

# Track unique five-second monitoring intervals
function recordMonitoringSlot(day, timestamp, epoch, slot) {

    epoch = mktime(substr(timestamp, 1, 4) " " substr(timestamp, 6, 2) " " substr(timestamp, 9, 2) " " substr(timestamp, 12, 2) " " substr(timestamp, 15, 2) " " substr(timestamp, 18, 2), 1)

    slot = int(epoch / collectionInterval)

    if (!((day, slot) in seenSlots)) {
        seenSlots[day, slot] = 1
        dailyMonitoringSlots[day]++
    }
}

END {
    print "=== Monitoring Coverage ==="

    PROCINFO["sorted_in"] = "@ind_str_asc"

    for (day in dailyRows) {

        monitoringCoverage = getDailyCoverage(day)

        printf "Day: %s | Slots: %d | Coverage: %.4f%%\n", day, dailyMonitoringSlots[day], monitoringCoverage
    }
}

# Convert UTC timestamp to epoch seconds
function timestampEpoch(timestamp) {

    return mktime(substr(timestamp, 1, 4) " " substr(timestamp, 6, 2) " " substr(timestamp, 9, 2) " " substr(timestamp, 12, 2) " " substr(timestamp, 15, 2) " " substr(timestamp, 18, 2), 1)
}

# Calculate coverage within the weekly observation window
function getDailyCoverage(day, dayStart, dayEnd, start, finish, expected) {

    dayStart = timestampEpoch(day "T00:00:00Z")
    dayEnd = dayStart + 86400

    start = timestampEpoch(weekStart)
    finish = timestampEpoch(now) + 1

    if (start < dayStart)
        start = dayStart

    if (finish > dayEnd)
        finish = dayEnd

    if (finish <= start)
        return 0

    expected = int((finish - 1) / collectionInterval) - int(start / collectionInterval) + 1

    if (expected <= 0)
        return 0

    return dailyMonitoringSlots[day] / expected * 100
}

END {
    eligibleDays = 0
    observedDays = 0

    for (day in dailyRows) {

        observedDays++

        if (getDailyCoverage(day) >= minDailyCoverage && dailyValidRows[day] > 0)
            eligibleDays++
    }

    print "=== Weekly Coverage Status ==="
    print "Observed Days:", observedDays
    print "Eligible Days:", eligibleDays

    if (eligibleDays == 0)
        print "Weekly Status: insufficient_data"
    else if (length(seenSlots) == expectedWeeklySlots() && eligibleDays == observedDays)
        print "Weekly Status: complete"
    else
        print "Weekly Status: partial"
}

# Calculate expected monitoring slots for the weekly window
function expectedWeeklySlots(start, finish) {

    start = timestampEpoch(weekStart)
    finish = timestampEpoch(now)

    return int(finish / collectionInterval) - int(start / collectionInterval) + 1
}
