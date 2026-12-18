
/* Display Process Information */

function displayProcesses(processes, tableId, metric) {

    const table = document.getElementById(tableId);

    table.replaceChildren();

    if (!Array.isArray(processes)) {

        const row = table.insertRow();
        const cell = row.insertCell();

        cell.colSpan = 3;
        cell.textContent = "Data unavailable";

        return;
    }

    if (processes.length === 0) {

        const row = table.insertRow();
        const cell = row.insertCell();

        cell.colSpan = 3;
        cell.textContent = "No processes reported";

        return;
    }

    processes.slice(0, 5).forEach(function(process) {

        const row = table.insertRow();

        row.insertCell().textContent =
            process.pid ?? "N/A";

        row.insertCell().textContent =
            process.name ?? "N/A";

        row.insertCell().textContent =
            Number.isFinite(process[metric])
                ? process[metric].toFixed(1) + "%"
                : "N/A";

    });
}


/* Read Process Data */

async function loadProcesses() {

    const status =
        document.getElementById("process-status");

    try {

        const response = await fetch(
            "../data/processes.json",
            { cache: "no-store" }
        );

        if (!response.ok) {

            throw new Error("Process data unavailable");

        }

        const data = await response.json();

        const age =
            Date.now() - Date.parse(data.timestamp);

        if (!Number.isFinite(age)
            || age > 15000 || age < 0) {

            throw new Error("Process data is stale");

        }

        displayProcesses(
            data.top_cpu,
            "top-cpu",
            "cpu_percent"
        );

        displayProcesses(
            data.top_ram,
            "top-ram",
            "ram_percent"
        );

        status.textContent = "Process data updated";

    } catch (error) {

        displayProcesses(null, "top-cpu", "cpu_percent");

        displayProcesses(null, "top-ram", "ram_percent");

        status.textContent = error.message;

    } finally {

        setTimeout(loadProcesses, 5000);

    }

}

loadProcesses();
