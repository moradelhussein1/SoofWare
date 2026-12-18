
/* Sleeping Mood Settings */

const sleepSettings = {
    cpuLimit: 10,
    loadLimit: 0.2,
    networkLimit: 1024,
    duration: 300000
};

let idleStart = null;
let lastIdleSample = null;


/* Reset Sleeping Timer */

function resetSleepTimer() {

    idleStart = null;

    lastIdleSample = null;

}


/* Check Sleeping Conditions */

function checkSleeping(data, resourceMood, guard) {

    const load =
        isNumber(data.load_1m)
        && isNumber(data.cpu_cores)
        && data.cpu_cores > 0
            ? data.load_1m / data.cpu_cores
            : null;

    const network =
        isNumber(data.network_rx_bps)
        && isNumber(data.network_tx_bps)
        && data.network_rx_bps >= 0
        && data.network_tx_bps >= 0
            ? data.network_rx_bps
                + data.network_tx_bps
            : null;

    const guardWarning =
        ["WARNING", "CRITICAL"].includes(guard?.status)
        || Object.values(guard?.checks ?? {}).some(
            status => ["WARNING", "CRITICAL"].includes(status)
        );

    const idle =
        resourceMood === "HAPPY"
        && !guardWarning
        && isNumber(data.cpu_percent)
        && data.cpu_percent >= 0
        && data.cpu_percent < sleepSettings.cpuLimit
        && isNumber(load)
        && load >= 0
        && load < sleepSettings.loadLimit
        && isNumber(network)
        && network < sleepSettings.networkLimit;

    const timestamp = Date.parse(data.timestamp);

    if (!idle || !Number.isFinite(timestamp)) {

        resetSleepTimer();

        return false;

    }

    if (lastIdleSample !== null
        && (timestamp - lastIdleSample > 10000
            || timestamp < lastIdleSample)) {

        resetSleepTimer();

    }

    if (idleStart === null) {

        idleStart = timestamp;

    }

    lastIdleSample = timestamp;

    return timestamp - idleStart
        >= sleepSettings.duration;

}

/* Read Component Data */

async function readMoodData(file, maxAge) {

    try {

        const response = await fetch(
            "../data/" + file,
            { cache: "no-store" }
        );

        if (!response.ok) {
            return null;
        }

        const data = await response.json();

        const age = Date.now() - Date.parse(data.timestamp);

        if (!Number.isFinite(age)
            || age > maxAge || age < 0) {

            return null;

        }

        return data;

    } catch (error) {

        return null;

    }

}


/* Check Future Predictions */

function hasPredictedWarning(prediction, thresholds) {

    if (!prediction
        || prediction.status !== "ready"
        || prediction.horizon_minutes !== 30) {

        return false;

    }

    const current = prediction.current_value;
    const future = prediction.predicted_value;

    if (!isNumber(current) || !isNumber(future)) {
        return false;
    }

    const limits = {
        cpu_percent: thresholds.cpu_warning,
        ram_percent: thresholds.ram_warning,
        temperature_c: thresholds.temperature_warning,
        zombie_count: thresholds.zombie_warning,
        swap_percent: thresholds.swap_warning
    };

    if (prediction.metric === "disk_free_percent") {

        return current > thresholds.disk_free_warning
            && future <= thresholds.disk_free_warning;

    }

    const limit = limits[prediction.metric];

    return isNumber(limit)
        && current < limit
        && future >= limit;

}


/* Select RAMbo's Primary Mood */


async function selectMood(data, thresholds) {

    const [guard, prediction] = await Promise.all([

        readMoodData("guard_status.json", 30000),

        readMoodData("prediction.json", 90000)

    ]);

    const guardAvailable = guard
        && isNumber(guard.active_threats)
        && guard.active_threats >= 0;

    const coverage =

        (guardAvailable
            ? "Guard Dog: " + guard.active_threats
                + " reported active anomalies"
            : "Guard Dog unavailable")

        + " | " +

        (prediction
            ? "Brain: " + prediction.status
            : "Brain unavailable");


    // Priority 1: SCARED

    if (guardAvailable && guard.active_threats > 0) {

        resetSleepTimer();

        return { mood: "SCARED", coverage };

    }


    // Priority 2, 3 and 4: Resource moods

    const resourceMood = detectMood(data, thresholds);

    if (["FEVERISH", "HUNGRY", "TIRED"]
        .includes(resourceMood)) {

        resetSleepTimer();

        return { mood: resourceMood, coverage };

    }


    // Priority 5: WORRIED

    if (hasPredictedWarning(prediction, thresholds)) {

        resetSleepTimer();

        return { mood: "WORRIED", coverage };

    }


    // Priority 6: SLEEPING

    if (checkSleeping(data, resourceMood, guard)) {

        return { mood: "SLEEPING", coverage };

    }


    // Priority 7: HAPPY or unavailable

    return { mood: resourceMood, coverage };

}
