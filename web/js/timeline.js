
(function() {

    const colors = {
        HAPPY: "#34D399",
        TIRED: "#FBBF24",
        HUNGRY: "#FB923C",
        FEVERISH: "#F87171",
        SCARED: "#DC2626",
        WORRIED: "#C084FC",
        SLEEPING: "#60A5FA",
        UNAVAILABLE: "#808080"
    };

    const observedMoods = [];

    const hour = 3600000;

    const interval = 5000;


    /* Record Observed Moods */

    window.recordMoodObservation = function(mood, coverage) {

        observedMoods.push({

            timestamp: Date.now(),

            mood: mood ?? "UNAVAILABLE",

            coverage: coverage

        });

    };


    /* Display Mood Colors */

    function displayLegend() {

        const legend =
            document.getElementById("timeline-legend");

        Object.entries(colors).forEach(function([mood, color]) {

            const item = document.createElement("span");

            item.textContent = "● " + mood;

            item.style.color = color;

            legend.appendChild(item);

        });

    }


    /* Draw Timeline */

    function drawTimeline(records, id, now) {

        const container = document.getElementById(id);

        const start = now - hour;

        const slots = new Array(720).fill(null);

        records.forEach(function(record) {

            if (record.timestamp < start
                || record.timestamp > now) {
                return;
            }

            const index = Math.min(
                719,
                Math.floor(
                    (record.timestamp - start) / interval
                )
            );

            slots[index] = record;

        });

        container.replaceChildren();

        slots.forEach(function(record, index) {

            const segment = document.createElement("div");

            const mood = record?.mood ?? "UNAVAILABLE";

            segment.className = "timeline-segment";

            segment.style.backgroundColor =
                colors[mood] ?? colors.UNAVAILABLE;

            segment.title =
                new Date(start + index * interval)
                    .toLocaleTimeString()
                + " | " + mood
                + (record?.coverage
                    ? " | " + record.coverage
                    : "");

            container.appendChild(segment);

        });

    }


    /* Convert CSV Values */

    function timelineNumber(value) {

        if (value == null || value.trim() === "") {

            return null;

        }

        const number = Number(value);

        return Number.isFinite(number)
            ? number : null;

    }


    /* Load Historical Moods */

    async function loadMoodTimeline() {

        const status =
            document.getElementById("timeline-status");

        const now = Date.now();

        const start = now - hour;

        while (observedMoods.length > 0
            && observedMoods[0].timestamp < start) {

            observedMoods.shift();

        }

        drawTimeline(
            observedMoods, "live-timeline", now
        );

        try {

            const response = await fetch(
                "../data/history.csv",
                { cache: "no-store" }
            );

            if (!response.ok) {

                throw new Error("Historical data unavailable");

            }

            const thresholds = await loadThresholds();

            const text = await response.text();

            const rows = text.trim().split(/\r?\n/);

            const headers = parseCSVLine(rows.shift());

            const timeIndex = headers.indexOf("timestamp");

            if (timeIndex === -1) {

                throw new Error("Invalid CSV format");

            }

            const records = [];

            rows.forEach(function(row) {

                const values = parseCSVLine(row);

                if (values.length !== headers.length) {

                    return;

                }

                const timestamp =
                    Date.parse(values[timeIndex]);

                if (!Number.isFinite(timestamp)
                    || timestamp < start
                    || timestamp > now) {

                    return;

                }

                const data = {};

                headers.forEach(function(header, index) {

                    data[header] =
                        timelineNumber(values[index]);

                });

                const mood = detectMood(data, thresholds);

                records.push({

                    timestamp: timestamp,

                    mood: mood ?? "UNAVAILABLE",

                    coverage: "Resource estimate only"

                });

            });

            drawTimeline(
                records, "resource-timeline", now
            );

            status.textContent = records.length > 0
                ? "Historical resource records: "
                    + records.length
                : "No records from the last hour";

        } catch (error) {

            drawTimeline([], "resource-timeline", now);

            status.textContent = error.message;

        } finally {

            setTimeout(loadMoodTimeline, 5000);

        }

    }

    displayLegend();

    loadMoodTimeline();

})();
