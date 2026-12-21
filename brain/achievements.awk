# BRN-10: Achievement calculations

BEGIN {
    split("", conflictingSlots)
    FS = ","

    if (collectionInterval == 0)
        collectionInterval = 5
}

# Convert UTC timestamp to epoch seconds
function achievementEpoch(timestamp) {

    return mktime(substr(timestamp, 1, 4) " " substr(timestamp, 6, 2) " " substr(timestamp, 9, 2) " " substr(timestamp, 12, 2) " " substr(timestamp, 15, 2) " " substr(timestamp, 18, 2), 1)
}

# Skip CSV header
NR == 1 {
    next
}

{
    timestamp = $1

    if (timestamp < historyStart || timestamp > now)
        next

    epoch = achievementEpoch(timestamp)

    slot = int(epoch / collectionInterval)

    # Store the first validated reading per slot
    if (slot in readings) {
        duplicateRows++

        if (readings[slot] != $0)
            conflictingSlots[slot] = 1

        next
    }

    readings[slot] = $0
    validRows++
}

END {

    PROCINFO["sorted_in"] = "@ind_num_asc"

    for (slot in readings) {

        split(readings[slot], fields, ",")

        print "Timestamp:", fields[1]
        print "CPU:", fields[4]
        print "RAM:", fields[5]
        print "Temperature:", fields[12]
        print "Zombies:", fields[13]
        print "-------------------------"
    }

    print "Unique Readings:", validRows + 0
    print "Duplicate Readings:", duplicateRows + 0
    print "Conflicting Slots:", length(conflictingSlots)
}

# Check whether a metric is available and normal
function isNormal(metric, value) {

    return classifyMetric(value, warnings[metric], criticals[metric], directions[metric]) == "normal"
}

# No Fever condition
function noFever(temperature, zombies) {

    if (temperature != "")
        return isNormal("temperature_c", temperature)

    if (zombies != "")
        return isNormal("zombie_count", zombies)

    return 0
}

# Cool Processor condition
function coolProcessor(cpu) {

    return isNormal("cpu_percent", cpu)
}

# No Zombies condition
function noZombies(zombies) {

    return zombies != "" && zombies == 0
}

# Healthy resource conditions
function healthySystem(cpu, ram, disk, temperature, load, cores, swap, zombies) {

    if (!isNormal("cpu_percent", cpu))
        return 0

    if (!isNormal("ram_percent", ram))
        return 0

    if (!isNormal("disk_free_percent", disk))
        return 0

    if (!isNormal("normalized_load", normalizedLoad(load, cores)))
        return 0

    if (!isNormal("swap_percent", swap))
        return 0

    if (!noZombies(zombies))
        return 0

    if (!noFever(temperature, zombies))
        return 0

    return 1
}

# Initialize achievement durations in seconds
function initializeAchievements() {

    requiredSeconds["no_fever_24h"] = 86400

    requiredSeconds["cool_processor_24h"] = 86400

    requiredSeconds["rambo_survivor_24h"] = 86400

    requiredSeconds["no_zombies_24h"] = 86400

    requiredSeconds["healthy_week_7d"] = 604800
}

# Calculate achievement progress percentage
function calculateProgress(id, seconds, progress) {

    if (!(id in requiredSeconds))
        return 0

    if (seconds <= 0)
        return 0

    progress = seconds / requiredSeconds[id] * 100

    if (progress > 100)
        progress = 100

    return progress
}

# Determine whether the required duration is reached
function isUnlocked(id, seconds) {

    if (!(id in requiredSeconds))
        return 0

    return seconds >= requiredSeconds[id]
}

# Record the first verified unlock timestamp
function recordUnlock(id, seconds, timestamp) {

    if (isUnlocked(id, seconds) && !(id in unlockTimes))
        unlockTimes[id] = timestamp
}

# Return the recorded unlock timestamp
function getUnlockTime(id) {

    if (id in unlockTimes)
        return unlockTimes[id]

    return "null"
}

# Return achievement status
function getUnlockStatus(id) {

    if (id in unlockTimes)
        return "true"

    return "false"
}

# Update continuous verified healthy duration
function updateStreak(id, condition, timestamp, epoch, gap) {

    epoch = achievementEpoch(timestamp)

    if (!condition) {

        streakSeconds[id] = 0

        delete previousHealthyEpoch[id]

        return 0
    }

    if (!(id in previousHealthyEpoch)) {

        streakSeconds[id] = 0

        previousHealthyEpoch[id] = epoch

        return 0
    }

    gap = epoch - previousHealthyEpoch[id]

    if (gap == 0)
        return streakSeconds[id]

    if (gap < 0 || gap > collectionInterval) {

        streakSeconds[id] = 0

    } else {

        streakSeconds[id] += gap
    }

    previousHealthyEpoch[id] = epoch

    recordUnlock(id, streakSeconds[id], timestamp)

    return streakSeconds[id]
}

# Load thresholds from shared configuration
function loadAchievementThresholds(config, count, entries, parts, i) {

    count = split(config, entries, ";")

    for (i = 1; i <= count; i++) {

        split(entries[i], parts, ",")

        warnings[parts[1]] = parts[2] + 0

        criticals[parts[1]] = parts[3] + 0

        directions[parts[1]] = parts[4]
    }
}

# Evaluate achievement conditions for a historical reading
function processAchievementReading(fields, conflict, healthy, timestamp) {

    timestamp = fields[1]

    if (conflict) {

        for (achievementId in requiredSeconds)
            updateStreak(achievementId, 0, timestamp)

        return
    }

    healthy = healthySystem(fields[4], fields[5], fields[6], fields[12], fields[7], fields[16], fields[14], fields[13])

    updateStreak("no_fever_24h", noFever(fields[12], fields[13]), timestamp)

    updateStreak("cool_processor_24h", coolProcessor(fields[4]), timestamp)

    updateStreak("rambo_survivor_24h", healthy, timestamp)

    updateStreak("no_zombies_24h", noZombies(fields[13]), timestamp)

    updateStreak("healthy_week_7d", healthy, timestamp)
}

END {

    if (analysisMode == 1) {

        initializeAchievements()

        loadAchievementThresholds(thresholds)

        if (staleSeconds == "")
            staleSeconds = 15

        PROCINFO["sorted_in"] = "@ind_num_asc"

        latestEpoch = 0

        for (slot in readings) {

            split(readings[slot], fields, ",")

            processAchievementReading(fields, slot in conflictingSlots)

            latestEpoch = achievementEpoch(fields[1])
        }

        # Stale monitoring must not extend current progress
        if (latestEpoch == 0 || achievementEpoch(now) - latestEpoch > staleSeconds) {

            for (achievementId in requiredSeconds)
                streakSeconds[achievementId] = 0

            print "Monitoring Status: unavailable"

        } else {

            print "Monitoring Status: ready"
        }

        print "=== Achievement Results ==="

        PROCINFO["sorted_in"] = "@ind_str_asc"

        for (achievementId in requiredSeconds) {

            progress = calculateProgress(achievementId, streakSeconds[achievementId])

            if (getUnlockStatus(achievementId) == "true")
                progress = 100

            print "ID:", achievementId

            print "Unlocked:", getUnlockStatus(achievementId)

            printf "Progress: %.4f%%\n", progress

            print "Unlocked At:", getUnlockTime(achievementId)

            print "Healthy Seconds:", streakSeconds[achievementId] + 0

            print "-------------------------"
        }
    }
}
