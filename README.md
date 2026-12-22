
<div align="center">

# 🐑 SoofWare

### Meet RAMbo — Your System Has Feelings

**إحنا مش بنراقب السيستم، إحنا بنراعيه.**

![Linux](https://img.shields.io/badge/Linux-Ubuntu-E95420)
![Bash](https://img.shields.io/badge/Bash-Scripting-4EAA25)
![JavaScript](https://img.shields.io/badge/JavaScript-Frontend-F7DF1E)
![Docker](https://img.shields.io/badge/Docker-Containers-2496ED)
![Status](https://img.shields.io/badge/Status-In%20Development-yellow)

</div>

## Overview

SoofWare is an Egyptian-themed Linux system monitoring
application that transforms operating system health
into an interactive virtual sheep named RAMbo.

RAMbo collects real system measurements, detects anomalies,
estimates future resource problems, and communicates
system conditions through facial expressions,
Egyptian comedy, alerts, and interactive reports.

Developed as an Operating Systems course project at the
Arab Academy for Science, Technology and Maritime Transport.

## Meet the Team

| Member | Component | Branch |
|---|---|---|
| Morad | Collector - Senses | senses |
| Habiba | Brain | brain |
| Mohamed | Face and Skeleton | face |
| Shahd | Guard Dog | guard-dog |

## System Architecture

```mermaid
flowchart TD
    OS[Ubuntu Linux]
    C[Collector - Morad]
    B[Brain - Habiba]
    G[Guard Dog - Shahd]
    D[(Shared CSV and JSON Files)]
    W[Web Dashboard - Mohamed]
    R[RAMbo]

    OS --> C
    OS --> G
    C --> D
    G --> D
    D --> B
    B --> D
    D --> W
    W --> R
```

## Project Features

### System Monitoring

- CPU usage.
- RAM usage.
- Disk usage.
- Network activity.
- Load average.
- CPU temperature.
- Zombie processes.
- Swap usage.
- System uptime.
- CPU core count.
- Running and total processes.
- Logged-in users.
- Top CPU and RAM processes.

### Intelligent Analysis

- Moving averages.
- Normal behavior analysis.
- Trend detection.
- 30-minute predictions.
- Statistical prediction explanations.
- System health score.
- Weekly memory.

### Security Monitoring

- Failed login detection.
- New listening port detection.
- Unexpected high-CPU process detection.
- SHA-256 file integrity monitoring.
- Security alerts.

### Interactive Dashboard

- Seven unique RAMbo moods.
- Live system measurements.
- Egyptian comic dialogue.
- Historical charts.
- Recent alerts.
- Mood history.
- Last-hour HTML reports.
- CSV export.
- Dark and light themes.

### Bonus Features

- Weekly memory.
- Mood sound effects.
- Time-of-day reactions.
- Linux desktop notifications.
- Achievement system.

Database integration and multi-machine statistics
are deferred until the initial project is complete.

## RAMbo's Moods

| Mood | Trigger | Egyptian Title |
|---|---|---|
| HAPPY | Healthy system conditions | السيستم زي الفل |
| TIRED | High resource usage | أنا اتهريت |
| HUNGRY | Low disk space | جعان يا جدعان |
| FEVERISH | High temperature or zombie fallback | أنا بولع |
| SCARED | Security anomaly | فيه حاجة مريبة |
| WORRIED | Predicted resource problem | قلبي مش مطمن |
| SLEEPING | Sustained low activity | سيبوني أنام |

Final character faces and their designers
will be documented here after they are created.

## Technology Stack

- Ubuntu Linux
- Bash
- AWK
- HTML
- CSS
- JavaScript
- Nginx
- CSV
- JSON
- Docker
- Docker Compose
- Git and GitHub

## Project Structure

```text
SoofWare/
├── collector/
├── brain/
├── guard/
├── web/
│   ├── css/
│   ├── js/
│   └── assets/
├── data/
├── evidence/
│   ├── stress-diary/
│   ├── bug-stories.md
│   └── decisions.md
├── docker-compose.yml
├── DESIGN.md
├── DATA_CONTRACTS.md
├── AI_LOG.md
├── .gitignore
└── README.md
```

## Getting Started

### Prerequisites

- Ubuntu Linux or an Ubuntu Virtual Machine.
- Git.
- Bash.
- AWK.
- Docker Engine.
- Docker Compose.

### Clone Repository

```bash
git clone https://github.com/moradelhussein1/SoofWare.git
cd SoofWare
```

Access to the private repository is required.

### Run the Application

Once implementation and Docker integration are complete:

```bash
docker compose up --build
```

The planned dashboard address is:

http://localhost:8080

The final port and deployment instructions
will be verified during integration.

### Stop the Application

```bash
docker compose down
```

## Development Workflow

Each member develops their own component
on their assigned branch.

All changes must be integrated through reviewed
pull requests.

Direct development commits to main are avoided.

## Documentation

- [System Design](DESIGN.md)
- [Shared Data Contracts](DATA_CONTRACTS.md)
- [AI Usage Log](AI_LOG.md)
- [Testing Evidence](evidence/)

## Project Status

The project is currently under development.

Planned features are not yet considered implemented
until they are tested and integrated.

---

<div align="center">

Made in Egypt. Powered by Linux. Fueled by برسيم.

</div>
# SoofWare
An Egyptian-themed Linux system monitoring pet featuring real-time metrics, predictive analytics, security monitoring, and an interactive dashboard powered by Bash and Docker.

## Running SoofWare

### Real Monitoring

    ./start.sh

Dashboard: http://localhost:8080

The launcher starts Collector, Brain, Guard Dog,
Desktop Notifier and the Dockerized Web Dashboard.

Press Ctrl+C to stop the running services.

### Automated Testing

Keep the real monitoring application running, then execute:

    ./test.sh

The final test runner includes component tests and
live API integration checks.

Last verified result: 10 suites passed, 0 failed.

### Live Resource Testing

    ./demo.sh

Runs bounded resource tests against the monitored Ubuntu system.
These tests may not reach every mood threshold.

### Simulation Mode

    ./simulation.sh

Simulation Dashboard: http://localhost:8081

Simulation Mode uses isolated synthetic monitoring data
to demonstrate dashboard behavior without stressing the system.

Available moods:

- HAPPY
- TIRED
- HUNGRY
- FEVERISH
- SCARED
- WORRIED
- SLEEPING

Analytics, achievements and security events in simulation
are illustrative and do not represent actual monitoring results.

The simulated sleeping duration is 15 seconds.
The real monitoring sleeping duration remains five minutes.

Synthetic data is never added to real monitoring history.

