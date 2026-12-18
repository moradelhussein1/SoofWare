
/* Read CSV Fields */

function parseCSVLine(line) {

    const fields = [];
    let field = "";
    let quoted = false;

    for (let i = 0; i < line.length; i++) {

        const char = line[i];

        if (char === '"') {

            if (quoted && line[i + 1] === '"') {
                field += '"';
                i++;
            } else {
                quoted = !quoted;
            }

        } else if (char === "," && !quoted) {

            fields.push(field);
            field = "";

        } else {

            field += char;

        }
    }

    fields.push(field);

    return quoted ? [] : fields;
}


/* Validate Chart Values */

function chartValue(value) {

    if (value == null || value.trim() === "") {
        return null;
    }

    const number = Number(value);

    return Number.isFinite(number)
        && number >= 0
        && number <= 100
        ? number : null;
}


/* Read Historical Data */

async function loadHistory() {

    const status =
        document.getElementById("chart-status");

    try {

        const response = await fetch(
            "../data/history.csv",
            { cache: "no-store" }
        );

        if (!response.ok) {
            throw new Error("Historical data unavailable");
        }

        const text = await response.text();

        const rows = text.trim().split(/\r?\n/);

        const headers = parseCSVLine(rows.shift());

        const timeIndex = headers.indexOf("timestamp");

        const cpuIndex = headers.indexOf("cpu_percent");

        const ramIndex = headers.indexOf("ram_percent");

        if ([timeIndex, cpuIndex, ramIndex].includes(-1)) {

            throw new Error("Invalid CSV format");

        }

        const now = Date.now();

        const start = now - 60 * 60 * 1000;

        const history = [];

        rows.forEach(function(row) {

            const values = parseCSVLine(row);

            if (values.length !== headers.length) {
                return;
            }

            const timestamp =
                Date.parse(values[timeIndex]);

            if (timestamp >= start && timestamp <= now) {

                history.push({

                    timestamp: timestamp,

                    cpu: chartValue(values[cpuIndex]),

                    ram: chartValue(values[ramIndex])

                });

            }

        });

        history.sort(
            (a, b) => a.timestamp - b.timestamp
        );

        drawChart(history, "cpu", "cpu-line", start);

        drawChart(history, "ram", "ram-line", start);

        const validRows = history.filter(
            row => row.cpu !== null || row.ram !== null
        );

        status.textContent = validRows.length > 0

            ? validRows.length + " historical records"

            : "No valid data from the last hour";

    } catch (error) {

        document.getElementById("cpu-line")
            .setAttribute("d", "");

        document.getElementById("ram-line")
            .setAttribute("d", "");

        status.textContent = error.message;

    } finally {

        setTimeout(loadHistory, 5000);

    }

}


/* Draw Chart Lines */

function drawChart(history, metric, id, start) {

    let path = "";

    let previousTime = null;

    history.forEach(function(row) {

        if (row[metric] === null) {

            previousTime = null;

            return;

        }

        const x = 45 +
            ((row.timestamp - start) / 3600000) * 535;

        const y = 200 -
            (row[metric] / 100) * 180;

        if (previousTime === null
            || row.timestamp - previousTime > 10000) {

            path += `M ${x} ${y} l 0 0 `;

        } else {

            path += `L ${x} ${y} `;

        }

        previousTime = row.timestamp;

    });

    document.getElementById(id)
        .setAttribute("d", path);

}


/* Start Historical Monitoring */

loadHistory();
