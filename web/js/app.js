
/* ==============================
   RAMbo Facial Expressions
================================ */

const expressions = {

    HAPPY: `
        <path d="M57 83 Q63 70 69 83"/>
        <path d="M91 83 Q97 70 103 83"/>
        <path d="M70 99 Q80 114 90 99"/>
    `,

    TIRED: `
        <path d="M57 81 L69 84"/>
        <path d="M91 84 L103 81"/>
        <path d="M73 103 L87 103"/>
    `,

    HUNGRY: `
        <circle cx="63" cy="81" r="4"/>
        <circle cx="97" cy="81" r="4"/>
        <ellipse cx="80" cy="103" rx="8" ry="10"/>
    `,

    FEVERISH: `
        <path d="M57 75 L69 87 M57 87 L69 75"/>
        <path d="M91 75 L103 87 M91 87 L103 75"/>
        <path d="M69 104 Q74 96 80 104 T91 104"/>
    `,

    SCARED: `
        <circle cx="63" cy="81" r="8"/>
        <circle cx="97" cy="81" r="8"/>
        <ellipse cx="80" cy="104" rx="6" ry="8"/>
    `,

    WORRIED: `
        <path d="M57 76 L69 72"/>
        <path d="M91 72 L103 76"/>
        <circle cx="63" cy="84" r="3"/>
        <circle cx="97" cy="84" r="3"/>
        <path d="M70 107 Q80 94 90 107"/>
    `,

    SLEEPING: `
        <path d="M57 81 Q63 88 69 81"/>
        <path d="M91 81 Q97 88 103 81"/>
        <circle cx="80" cy="103" r="5"/>
    `
};


/* ==============================
   Change RAMbo Mood
================================ */

function setMood(mood) {

    const information = moodMessages[mood];

    document.getElementById("mood").textContent =
        information.title;

    document.getElementById("mood").style.color =
        information.color;

    document.getElementById("dialogue").textContent =
        information.dialogue;

    const expression =
        document.getElementById("expression");

    expression.innerHTML = expressions[mood];

    expression.setAttribute("stroke", information.color);

    document.querySelectorAll(".mood-list span")
        .forEach(function(item) {

            item.classList.remove("active");
            item.style.backgroundColor = "";

        });

    const activeMood = document.getElementById(mood);

    activeMood.classList.add("active");

    activeMood.style.backgroundColor = information.color;
}


/* ==============================
   Clear Mood
================================ */

function clearMood() { 

    resetSleepTimer();

    document.getElementById("mood").textContent =
        "Mood unavailable";

    document.getElementById("mood").style.color =
        "#A1A1AA";

    document.getElementById("dialogue").textContent = "";

    const expression =
        document.getElementById("expression");

    expression.innerHTML = `
        <path d="M57 81 L69 81"/>
        <path d="M91 81 L103 81"/>
        <path d="M73 103 L87 103"/>
    `;

    expression.setAttribute("stroke", "#A1A1AA");

    document.querySelectorAll(".mood-list span")
        .forEach(function(item) {

            item.classList.remove("active");
            item.style.backgroundColor = "";

        });
}


/* ==============================
   Validate Measurements
================================ */

function isNumber(value) {

    return typeof value === "number"
        && Number.isFinite(value);
}


/* ==============================
   Display Measurements
================================ */

function displayValue(id, value, unit = "") {

    document.getElementById(id).textContent =
        isNumber(value)
            ? value.toFixed(1) + unit
            : "N/A";
}


/* ==============================
   Update System Metrics
================================ */

function updateMetrics(data) {

    updateExtraMetrics(data);

    displayValue("cpu", data.cpu_percent, "%");

    displayValue("ram", data.ram_percent, "%");

    displayValue(
        "disk",
        isNumber(data.disk_free_percent)
            ? 100 - data.disk_free_percent
            : null,
        "%"
    );

    displayValue(
        "temperature",
        data.temperature_c,
        "°C"
    );

    document.getElementById("zombies").textContent =
        isNumber(data.zombie_count)
            ? data.zombie_count
            : "N/A";

    const download = isNumber(data.network_rx_bps)
        ? (data.network_rx_bps / 1024).toFixed(1)
        : "N/A";

    const upload = isNumber(data.network_tx_bps)
        ? (data.network_tx_bps / 1024).toFixed(1)
        : "N/A";

    document.getElementById("network").textContent =
        "↓ " + download + " | ↑ " + upload + " KiB/s";
}


/* ==============================
   Load Threshold Configuration
================================ */

async function loadThresholds() {

    const response = await fetch(
        "../config/thresholds.json",
        { cache: "no-store" }
    );

    if (!response.ok) {

        throw new Error(
            "Threshold configuration unavailable"
        );

    }

    const config = await response.json();

    const thresholds = {
        cpu_warning: config?.cpu_percent?.warning,
        ram_warning: config?.ram_percent?.warning,
        disk_free_warning: config?.disk_free_percent?.warning,
        load_warning: config?.normalized_load?.warning,
        temperature_warning: config?.temperature_c?.warning,
        zombie_warning: config?.zombie_count?.warning,
        swap_warning: config?.swap_percent?.warning
    };

    const required = [
        "cpu_warning",
        "ram_warning",
        "disk_free_warning",
        "load_warning",
        "temperature_warning",
        "zombie_warning",
        "swap_warning"
    ];

    if (!thresholds || required.some(
        key => !isNumber(thresholds[key])
    )) {

        throw new Error("Invalid threshold configuration");

    }

    return thresholds;
}


/* ==============================
   Automatic Resource Mood Detection
================================ */

function detectMood(data, thresholds) {

    const normalizedLoad =
        isNumber(data.load_1m)
        && isNumber(data.cpu_cores)
        && data.cpu_cores > 0
            ? data.load_1m / data.cpu_cores
            : null;


    // FEVERISH

    if (isNumber(data.temperature_c)
        && data.temperature_c >=
        thresholds.temperature_warning) {

        return "FEVERISH";

    }

    if (data.temperature_c == null
        && isNumber(data.zombie_count)
        && data.zombie_count >=
        thresholds.zombie_warning) {

        return "FEVERISH";

    }


    // HUNGRY

    if (isNumber(data.disk_free_percent)
        && data.disk_free_percent <=
        thresholds.disk_free_warning) {

        return "HUNGRY";

    }


    // TIRED

    if (isNumber(data.cpu_percent)
        && data.cpu_percent >= thresholds.cpu_warning) {

        return "TIRED";

    }

    if (isNumber(normalizedLoad)
        && normalizedLoad >= thresholds.load_warning) {

        return "TIRED";

    }

    if (isNumber(data.ram_percent)
        && data.ram_percent >= thresholds.ram_warning) {

        return "TIRED";

    }

    if (isNumber(data.swap_percent)
        && data.swap_percent >= thresholds.swap_warning) {

        return "TIRED";

    }


    // HAPPY - resource monitoring only

    if (isNumber(data.cpu_percent)
        && isNumber(data.ram_percent)
        && isNumber(data.disk_free_percent)
        && isNumber(data.swap_percent)
        && isNumber(normalizedLoad)
        && (isNumber(data.temperature_c)
            || isNumber(data.zombie_count))) {

        return "HAPPY";

    }

    return null;
}


/* ==============================
   Read Collector Data
================================ */

async function loadMetrics() {

    const status =
        document.getElementById("connection-status");

    try {

        const response = await fetch(
            "../data/metrics.json",
            { cache: "no-store" }
        );

        if (!response.ok) {

            throw new Error("Metrics unavailable");

        }

        const data = await response.json();

        const timestamp = Date.parse(data.timestamp);

        const age = Date.now() - timestamp;

        if (!Number.isFinite(timestamp)
            || age > 15000
            || age < 0) {

            throw new Error("Monitoring data is stale");

        }

        updateMetrics(data);

        try {

            const thresholds = await loadThresholds();

            const { mood: currentMood, coverage } =
                   await selectMood(data, thresholds);

                   window.recordMoodObservation?.(currentMood, coverage);

                   recordMoodObservation(currentMood, coverage);

            if (currentMood) {

                setMood(currentMood);

            } else {

                clearMood();

            }

            status.textContent =
                "Collector connected | " + coverage 

            status.style.color = "#BCC9C2";

        } catch (error) {

            clearMood();

            status.textContent =
                "Collector connected - " + error.message;

            status.style.color = "#FBBF24";

        }

    } catch (error) {

        clearMood();

        updateMetrics({});

        status.textContent = error.message;

        status.style.color = "#F87171";

    } finally {

        setTimeout(loadMetrics, 5000);

    }

}


/* ==============================
   Demo Mode
================================ */

const demoMode =
    new URLSearchParams(window.location.search)
        .get("demo") === "1";

if (demoMode) {

    document.getElementById("connection-status")
        .textContent = "Demo preview - not live data";

    document.querySelectorAll(".mood-list span")
        .forEach(function(item) {

            item.style.cursor = "pointer";

            item.addEventListener("click", function() {

                setMood(item.id);

            });

        });

} else {

    loadMetrics();

}
