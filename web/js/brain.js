
/* Read Brain Data */

async function readBrainFile(file) {

    const response = await fetch(
        "../data/" + file,
        { cache: "no-store" }
    );

    if (!response.ok) {
        throw new Error("Brain data unavailable");
    }

    const data = await response.json();

    const age = Date.now() - Date.parse(data.timestamp);

    if (!Number.isFinite(age)
        || age > 90000 || age < 0) {

        throw new Error("Brain data is stale");

    }

    return data;
}


/* Update Text */

function brainText(id, value) {

    document.getElementById(id).textContent = value;

}


/* Display Predictions */

async function loadPrediction() {

    try {

        const data =
            await readBrainFile("prediction.json");

        if (data.status !== "ready") {

            throw new Error(
                data.status === "insufficient_data"
                    ? "Insufficient prediction data"
                    : "Prediction unavailable"
            );

        }

        brainText(
            "predicted-mood",
            data.predicted_mood ?? "N/A"
        );

        brainText(
            "risk-level",
            "Risk Level: " + (data.risk_level ?? "N/A")
        );

        brainText(
            "prediction-metric",
            "Metric: " + (data.metric ?? "N/A")
        );

        brainText(
            "current-value",
            "Current Value: " +
            (data.current_value ?? "N/A")
        );

        brainText(
            "predicted-value",
            "Predicted Value: " +
            (data.predicted_value ?? "N/A")
        );

        brainText(
            "prediction-reason",
            data.reason ?? "No explanation available"
        );

    } catch (error) {

        brainText("predicted-mood", "N/A");

        brainText("risk-level", "Risk Level: N/A");

        brainText("prediction-metric", "Metric: N/A");

        brainText("current-value", "Current Value: N/A");

        brainText("predicted-value", "Predicted Value: N/A");

        brainText("prediction-reason", error.message);

    }

}


/* Display Health Score */

async function loadHealthScore() {

    const progress =
        document.getElementById("health-progress");

    try {

        const data =
            await readBrainFile("analytics.json");

        const score = data.health_score;

        if (!Number.isFinite(score)
            || score < 0 || score > 100) {

            throw new Error("Health score unavailable");

        }

        brainText("health-score", score + "%");

        progress.style.width = score + "%";

        brainText(
            "health-status",
            "Monitoring coverage not reported"
        );

    } catch (error) {

        brainText("health-score", "N/A");

        progress.style.width = "0%";

        brainText("health-status", error.message);

    }

}


/* Refresh Brain Information */

async function loadBrain() {

    await Promise.all([
        loadPrediction(),
        loadHealthScore()
    ]);

    setTimeout(loadBrain, 5000);

}

loadBrain();
