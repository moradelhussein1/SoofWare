
/* Read Alert Files */

async function readAlerts(file) {

    const response = await fetch(
        "../data/" + file,
        { cache: "no-store" }
    );

    if (!response.ok) {
        throw new Error(file + " unavailable");
    }

    const text = await response.text();

    const alerts = [];

    text.split(/\r?\n/).forEach(function(line) {

        if (line.trim() === "") {
            return;
        }

        try {

            const alert = JSON.parse(line);

            if (alert && typeof alert.event === "string"
                && Number.isFinite(Date.parse(alert.timestamp))) {

                alerts.push(alert);

            }

        } catch (error) {

            console.warn("Invalid alert record");

        }

    });

    return alerts;
}


/* Display Recent Alerts */

function displayAlerts(alerts) {

    const container =
        document.getElementById("alerts-list");

    container.replaceChildren();

    alerts.sort(function(a, b) {

        return Date.parse(b.timestamp)
            - Date.parse(a.timestamp);

    });

    alerts.slice(0, 5).forEach(function(alert) {

        const card = document.createElement("div");

        card.className = "alert-item";

        if (["INFO", "WARNING", "CRITICAL"]
            .includes(alert.severity)) {

            card.classList.add(alert.severity);

        }

        const title = document.createElement("h3");

        title.textContent =
            alert.severity + " - " + alert.event;

        const message = document.createElement("p");

        message.textContent =
            alert.message ?? "No details available";

        const arabic = document.createElement("p");

        arabic.lang = "ar";
        arabic.dir = "rtl";

        arabic.textContent =
            alertMessages[alert.event] ?? "";

        const details = document.createElement("p");

        details.textContent =
            "Value: " + (alert.value ?? "N/A")
            + " | Threshold: "
            + (alert.threshold ?? "N/A");

        const time = document.createElement("div");

        time.className = "alert-time";

        time.textContent =
            new Date(alert.timestamp).toLocaleString()
            + " | Source: " + (alert.source ?? "Unknown");

        card.append(
            title,
            message,
            arabic,
            details,
            time
        );

        container.appendChild(card);

    });

}


/* Load Combined Alerts */

async function loadAlerts() {

    const status =
        document.getElementById("alerts-status");

    try {

        const results = await Promise.allSettled([

            readAlerts("alerts.log"),

            readAlerts("guard_alerts.log")

        ]);

        const alerts = [];

        const unavailable = [];

        const sources = ["Collector", "Guard Dog"];

        results.forEach(function(result, index) {

            if (result.status === "fulfilled") {

                alerts.push(...result.value);

            } else {

                unavailable.push(sources[index]);

            }

        });

        displayAlerts(alerts);

        let message = alerts.length > 0
            ? "Showing latest " + Math.min(alerts.length, 5)
                + " alerts"
            : "No valid alert records available";

        if (unavailable.length > 0) {

            message += " | Unavailable: "
                + unavailable.join(", ");

        }

        status.textContent = message;

    } catch (error) {

        displayAlerts([]);

        status.textContent = "Alerts unavailable";

    } finally {

        setTimeout(loadAlerts, 5000);

    }

}

loadAlerts();
