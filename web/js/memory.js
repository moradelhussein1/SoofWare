
/* Achievement Names */

const achievementNames = {
    no_fever_24h: "خروف حديد"
};


/* Validate Percentage */

function validPercentage(value) {

    return Number.isFinite(value)
        && value >= 0
        && value <= 100;

}


/* Display Weekly Memory */

function displayWeeklyMemory(memory) {

    document.getElementById("worst-day").textContent =
        memory?.worst_day ?? "N/A";

    document.getElementById("worst-score").textContent =
        "Health Score: " +
        (validPercentage(memory?.health_score)
            ? memory.health_score + "%"
            : "N/A");

    document.getElementById("worst-reason").textContent =
        memory?.reason ?? "Weekly memory unavailable";

}


/* Display Achievements */

function displayAchievements(achievements) {

    const container =
        document.getElementById("achievements-list");

    const status =
        document.getElementById("achievements-status");

    container.replaceChildren();

    if (!Array.isArray(achievements)) {

        status.textContent = "Achievement data unavailable";

        return;

    }

    let unlockedCount = 0;
    let validCount = 0;

    achievements.forEach(function(achievement) {

        if (!achievement
            || typeof achievement.id !== "string") {
            return;
        }

        validCount++;

        const card = document.createElement("div");

        card.className = "achievement";

        const title = document.createElement("h3");

        title.textContent =
            achievementNames[achievement.id]
            ?? achievement.id;

        const state = document.createElement("p");

        if (achievement.unlocked === true) {

            card.classList.add("unlocked");

            state.textContent = "Unlocked";

            unlockedCount++;

        } else if (achievement.unlocked === false) {

            state.textContent = "Locked";

        } else {

            state.textContent = "Status unavailable";

        }

        const progress = achievement.progress_percent;

        const percentage = document.createElement("p");

        percentage.textContent =
            validPercentage(progress)
                ? progress + "%"
                : "Progress: N/A";

        card.append(title, state, percentage);

        if (validPercentage(progress)) {

            const bar = document.createElement("div");

            bar.className = "achievement-bar";

            const fill = document.createElement("div");

            fill.className = "achievement-progress";

            fill.style.width = progress + "%";

            bar.appendChild(fill);

            card.appendChild(bar);

        }

        if (achievement.unlocked_at) {

            const date = Date.parse(
                achievement.unlocked_at
            );

            if (Number.isFinite(date)) {

                const time = document.createElement("p");

                time.textContent =
                    "Unlocked at: " +
                    new Date(date).toLocaleString();

                card.appendChild(time);

            }

        }

        container.appendChild(card);

    });

    status.textContent = validCount > 0
        ? unlockedCount + " / " + validCount
            + " achievements unlocked"
        : "No achievement records available";

}


/* Read Analytics Data */

async function loadMemory() {

    try {

        const data =
            await readBrainFile("analytics.json");

        displayWeeklyMemory(data.weekly_memory);

        displayAchievements(data.achievements);

    } catch (error) {

        displayWeeklyMemory(null);

        displayAchievements(null);

    } finally {

        setTimeout(loadMemory, 5000);

    }

}

loadMemory();
