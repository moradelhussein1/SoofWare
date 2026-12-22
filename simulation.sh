#!/usr/bin/env bash
set -e

cd "$(dirname "${BASH_SOURCE[0]}")"

mkdir -p .runtime

SIM_DIR=$(mktemp -d "$PWD/.runtime/simulation.XXXXXX")
chmod 755 "$SIM_DIR"

CONTAINER="soofware-simulation-$$"
STARTED=0

cleanup() {
    if [[ "$STARTED" == "1" ]]; then
        sudo docker stop "$CONTAINER" >/dev/null 2>&1 || true
    fi

    rm -rf -- "$SIM_DIR"
    echo "Simulation stopped."
}

trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

sudo -v

sudo docker build -t soofware-web:simulation ./web

python3 - "$SIM_DIR" <<'PY'
import sys
import re
from pathlib import Path

directory = Path(sys.argv[1])
html = Path("web/index.html").read_text()

banner = '''
<div style="background:#f59e0b;color:#111;
padding:10px;text-align:center;font-weight:bold;">
SIMULATION MODE — Synthetic Monitoring Data — Idle demo: 15s (real: 5min)
</div>
'''

html = re.sub(
    r'(<body\b[^>]*>)',
    lambda m: m.group(1) + banner,
    html,
    count=1,
    flags=re.I
)

(directory / "index.html").write_text(html)

# Use a shorter idle duration only in the simulation dashboard.
moods = Path("web/js/moods.js").read_text()

moods, count = re.subn(
    r"(duration\s*:\s*)300000\b",
    r"\g<1>15000",
    moods,
    count=1
)

if count != 1:
    raise SystemExit("Sleeping duration configuration not found.")

(directory / "moods.js").write_text(moods)

PY

sudo docker run -d --rm \
    --name "$CONTAINER" \
    -p 127.0.0.1:8081:8080 \
    --mount "type=bind,src=$SIM_DIR,dst=/srv/soofware/data,readonly" \
    --mount "type=bind,src=$SIM_DIR/index.html,dst=/srv/soofware/web/index.html,readonly" \
    --mount "type=bind,src=$SIM_DIR/moods.js,dst=/srv/soofware/web/js/moods.js,readonly" \
    --mount "type=bind,src=$PWD/config,dst=/srv/soofware/config,readonly" \
    soofware-web:simulation

STARTED=1

python3 - "$SIM_DIR" <<'PY'
import sys
import os
import csv
import json
import threading
import subprocess
from datetime import datetime, timezone, timedelta
from pathlib import Path

directory = Path(sys.argv[1])
lock = threading.Lock()
stop = threading.Event()

sys.stdin = open("/dev/tty")
scenario = "1"
previous_scenario = None

base = {
    "hostname": "RAMbo-Simulation",
    "username": "demo",
    "cpu_percent": 12,
    "ram_percent": 35,
    "disk_free_percent": 65,
    "load_1m": 0.4,
    "load_5m": 0.3,
    "load_15m": 0.2,
    "network_rx_bps": 0,
    "network_tx_bps": 0,
    "temperature_c": 45,
    "zombie_count": 0,
    "swap_percent": 0,
    "uptime_seconds": 7200,
    "cpu_cores": 4,
    "total_processes": 180,
    "running_processes": 2,
    "logged_in_users": 1
}

scenarios = {
    "1": ("HAPPY", {}),
    "2": ("TIRED - CPU", {"cpu_percent": 95}),
    "3": ("TIRED - RAM", {"ram_percent": 92}),
    "4": ("HUNGRY", {"disk_free_percent": 8}),
    "5": ("FEVERISH - Temperature", {"temperature_c": 88}),
    "6": ("FEVERISH - Zombie Fallback", {
        "temperature_c": None,
        "zombie_count": 3
    }),
    "7": ("TIRED - Load", {"load_1m": 6.4}),
    "8": ("TIRED - Swap", {"swap_percent": 85}),
    "9": ("Network Activity", {
        "network_rx_bps": 5500000,
        "network_tx_bps": 1200000
    }),
    "10": ("WORRIED - Prediction", {
        "cpu_percent": 65
    }),
    "11": ("SCARED - Security", {}),
    "12": ("Temperature Unavailable", {
        "temperature_c": None
    }),
    "13": ("SLEEPING", {
        "cpu_percent": 2,
        "load_1m": 0.04,
        "network_rx_bps": 0,
        "network_tx_bps": 0
    })
}

def write_json(filename, data):
    destination = directory / filename
    temporary = directory / ("." + filename + ".tmp")

    temporary.write_text(
        json.dumps(data, ensure_ascii=False, indent=2)
    )

    temporary.chmod(0o644)
    os.replace(temporary, destination)

def publish():
    global previous_scenario
    with lock:
        selected = scenario

        timestamp = datetime.now(timezone.utc).strftime(
            "%Y-%m-%dT%H:%M:%SZ"
        )

        metrics = {
            "timestamp": timestamp,
            **base,
            **scenarios[selected][1]
        }

        write_json("metrics.json", metrics)

        history = directory / "history.csv"
        new_file = not history.exists()

        with history.open("a", newline="") as f:
            writer = csv.DictWriter(
                f,
                fieldnames=list(metrics.keys())
            )

            if new_file:
                writer.writeheader()

            writer.writerow(metrics)

        history.chmod(0o644)

        processes = [
            {
                "pid": 1200,
                "name": "demo-process",
                "cpu_percent": 5,
                "ram_percent": 3
            }
        ]

        write_json("processes.json", {
            "timestamp": timestamp,
            "top_cpu": processes,
            "top_ram": processes
        })

        prediction = {
            "timestamp": timestamp,
            "status": "ready",
            "horizon_minutes": 30,
            "predicted_mood": "HAPPY",
            "risk_level": "LOW",
            "metric": None,
            "current_value": None,
            "predicted_value": None,
            "reason": "Simulated normal resource prediction."
        }

        if selected == "10":
            prediction.update({
                "predicted_mood": "TIRED",
                "risk_level": "HIGH",
                "metric": "cpu_percent",
                "current_value": 65,
                "predicted_value": 95,
                "reason": "Simulated CPU threshold crossing."
            })

        write_json("prediction.json", prediction)

        guard = {
            "timestamp": timestamp,
            "status": "OK",
            "active_threats": 0,
            "failed_logins": 0,
            "new_listening_ports": [],
            "suspicious_processes": [],
            "modified_files": [],
            "checks": {
                "failed_logins": "OK",
                "listening_ports": "OK",
                "processes": "OK",
                "file_integrity": "OK"
            }
        }

        if selected == "11":
            guard["status"] = "CRITICAL"
            guard["active_threats"] = 1
            guard["failed_logins"] = 10
            guard["checks"]["failed_logins"] = "CRITICAL"

        write_json("guard_status.json", guard)

        # Simulation analytics extension

        scores = {
            "1": 100,
            "2": 75,
            "3": 90,
            "4": 80,
            "5": 85,
            "6": 90,
            "7": 90,
            "8": 95,
            "9": 100,
            "10": 100,
            "11": 100,
            "12": 95,
            "13": 100
        }

        demo_day = (
            datetime.now(timezone.utc) - timedelta(days=2)
        ).strftime("%Y-%m-%d")

        achievement_ids = [
            "cool_processor_24h",
            "healthy_week_7d",
            "no_fever_24h",
            "no_zombies_24h",
            "rambo_survivor_24h"
        ]

        progress = [65, 42, 100, 80, 55]

        if selected in ["2", "7"]:
            progress[0] = 0

        if selected in ["5", "6"]:
            progress[2] = 0

        if selected == "6":
            progress[3] = 0

        if scores[selected] < 100:
            progress[4] = 0

        achievements = []

        for achievement_id, value in zip(
            achievement_ids, progress
        ):
            achievements.append({
                "id": achievement_id,
                "unlocked": value == 100,
                "progress_percent": value,
                "unlocked_at": timestamp
                    if value == 100 else None
            })

        write_json("analytics.json", {
            "timestamp": timestamp,
            "health_score": scores[selected],
            "weekly_memory": {
                "worst_day": demo_day,
                "health_score": 42,
                "reason": "Simulated high CPU and RAM usage"
            },
            "achievements": achievements
        })

        def append_alert(filename, alert):
            path = directory / filename

            with path.open("a", encoding="utf-8") as f:
                f.write(json.dumps(
                    alert, ensure_ascii=False
                ) + "\n")

        alert_specs = {
            "2": (
                "CRITICAL", "CPU_HIGH",
                "cpu_percent", 95, 90,
                "يا عم ارحم المعالج، ده مش موتور توك توك!"
            ),
            "3": (
                "WARNING", "RAM_HIGH",
                "ram_percent", 92, 80,
                "رامبو محتاج ياخد نفسه!"
            ),
            "4": (
                "CRITICAL", "DISK_LOW",
                "disk_free_percent", 8, 10,
                "زقوا يا جدعان، مفيش مكان!"
            ),
            "5": (
                "CRITICAL", "TEMPERATURE_HIGH",
                "temperature_c", 88, 85,
                "حد يجيبلي مروحة بس!"
            ),
            "6": (
                "WARNING", "ZOMBIE_DETECTED",
                "zombie_count", 3, 1,
                "اللي خلص شغل يتفضل يمشي!"
            ),
            "7": (
                "CRITICAL", "LOAD_HIGH",
                "normalized_load", 1.6, 1.2,
                "مين هادد حيل المعالج؟"
            ),
            "8": (
                "CRITICAL", "SWAP_HIGH",
                "swap_percent", 85, 80,
                "رامبو مش لاحق يا جدعان!"
            ),
            "12": (
                "INFO", "TEMPERATURE_UNAVAILABLE",
                "temperature_c", None, None,
                "الترمومتر ضاع يا جدعان."
            )
        }

        if selected != previous_scenario:

            if selected in alert_specs:

                severity, event, metric, value, threshold, message = (
                    alert_specs[selected]
                )

                append_alert("alerts.log", {
                    "timestamp": timestamp,
                    "source": "collector",
                    "severity": severity,
                    "event": event,
                    "metric": metric,
                    "value": value,
                    "threshold": threshold,
                    "message": message
                })

            if selected == "11":

                append_alert("guard_alerts.log", {
                    "timestamp": timestamp,
                    "source": "guard",
                    "severity": "CRITICAL",
                    "event": "FAILED_LOGINS",
                    "message": "مين اللي بيجرب المفتاح في الباب؟"
                })

            if previous_scenario == "11" and selected != "11":

                append_alert("guard_alerts.log", {
                    "timestamp": timestamp,
                    "source": "guard",
                    "severity": "INFO",
                    "event": "FAILED_LOGINS_RECOVERED",
                    "message": "الحمد لله، عدت على خير!"
                })

            previous_scenario = selected


def publisher():
    while not stop.wait(5):
        publish()

for filename in ["alerts.log", "guard_alerts.log"]:
    path = directory / filename
    path.touch()
    path.chmod(0o644)

publish()

worker = threading.Thread(target=publisher, daemon=True)
worker.start()

print("\nSimulation Dashboard: http://localhost:8081")

try:
    subprocess.Popen(
        ["xdg-open", "http://localhost:8081"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL
    )
except OSError:
    pass

try:
    while True:
        print("\n====================================")
        print("     SoofWare - RAMbo Simulation")
        print("====================================")

        for key, (name, _) in scenarios.items():
            print(f"{key:>2}. {name}")

        print(" 0. Exit Simulation")
        print("====================================")

        choice = input("Choose a scenario: ").strip()

        if choice == "0":
            break

        if choice not in scenarios:
            print("Invalid choice.")
            continue

        with lock:
            scenario = choice

        publish()

        print("Scenario activated:", scenarios[choice][0])
        print("Dashboard updates within 5 seconds.")

except (KeyboardInterrupt, EOFError):
    pass
finally:
    stop.set()
    worker.join()

PY
