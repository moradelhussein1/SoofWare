
/* Display Additional Metrics */

function systemValue(id, value, unit = "") {

    document.getElementById(id).textContent =
        Number.isFinite(value)
            ? value + unit
            : "N/A";

}


/* Format System Uptime */

function formatUptime(seconds) {

    if (!Number.isFinite(seconds) || seconds < 0) {
        return "N/A";
    }

    const days = Math.floor(seconds / 86400);

    const hours = Math.floor(
        (seconds % 86400) / 3600
    );

    const minutes = Math.floor(
        (seconds % 3600) / 60
    );

    return days + "d "
        + hours + "h "
        + minutes + "m";

}


/* Update Additional Metrics */

function updateExtraMetrics(data) {

    const loads = [
        data.load_1m,
        data.load_5m,
        data.load_15m
    ];

    document.getElementById("load-average")
        .textContent = loads.map(function(value) {

            return Number.isFinite(value)
                ? value.toFixed(2)
                : "N/A";

        }).join(" / ");

    document.getElementById("uptime")
        .textContent = formatUptime(data.uptime_seconds);

    systemValue("swap", data.swap_percent, "%");

    systemValue("cores", data.cpu_cores);

    systemValue(
        "total-processes",
        data.total_processes
    );

    systemValue(
        "running-processes",
        data.running_processes
    );

    systemValue(
        "logged-users",
        data.logged_in_users
    );

}


/* Guard Dog Status */

function displayGuardStatus(id, status) {

    const element = document.getElementById(id);

    const allowed = [
        "OK",
        "WARNING",
        "CRITICAL",
        "UNAVAILABLE"
    ];

    if (!allowed.includes(status)) {

        status = "UNAVAILABLE";

    }

    element.textContent = status;

    element.className = "guard-" + status;

}


/* Read Guard Dog Data */

async function loadGuardStatus() {

    try {

        const data = await readMoodData(
            "guard_status.json",
            30000
        );

        displayGuardStatus(
            "guard-status",
            data?.status
        );

        document.getElementById("active-threats")
            .textContent =
                "Active Anomalies: " +
                (Number.isFinite(data?.active_threats)
                    ? data.active_threats
                    : "N/A");

        displayGuardStatus(
            "guard-logins",
            data?.checks?.failed_logins
        );

        displayGuardStatus(
            "guard-ports",
            data?.checks?.listening_ports
        );

        displayGuardStatus(
            "guard-processes",
            data?.checks?.processes
        );

        displayGuardStatus(
            "guard-files",
            data?.checks?.file_integrity
        );

    } finally {

        setTimeout(loadGuardStatus, 5000);

    }

}

loadGuardStatus();
