
# SoofWare - AI Usage Log

## Purpose

This document records the use of AI tools during
the planning, development, testing, and documentation
of SoofWare.

Team members remain responsible for understanding,
reviewing, testing, and explaining their work.

## Usage History

| Contributor | AI Tool | Request | What Was Kept | What Was Changed |
|---|---|---|---|---|
| Morad | ChatGPT | Project planning and task distribution | Modular architecture and development roadmap | Team responsibilities were reassigned |
| Morad | ChatGPT | Project identity and mascot suggestions | Egyptian sheep concept and SoofWare name | Mascot renamed to RAMbo |
| Morad | ChatGPT | Ubuntu and Git setup assistance | Environment setup and authentication instructions | VirtualBox settings adjusted based on troubleshooting |
| Morad | ChatGPT | Egyptian dashboard dialogue | Comic interface and bilingual presentation | Multiple messages and achievement names revised |
| Morad | ChatGPT | Architecture and shared data contracts | CSV and JSON communication approach | Scope refined to defer InfluxDB and multi-machine statistics |
| Morad | ChatGPT | System design documentation | Initial design structure and agreed requirements | Personality, messages and project scope customized |
| Morad | ChatGPT | Habiba onboarding guide | GitHub workflow and Brain implementation guidance | Adapted to Habiba's assigned component |
| Morad | ChatGPT | Repository documentation | Initial README and project setup guidance | Review and update as implementation progresses |

## Logging Rules

Every team member must record significant AI usage.

Each new entry should contain:

- Contributor.
- Date.
- AI tool.
- Request or question.
- Suggestions that were accepted.
- Suggestions that were modified or rejected.
- Verification performed, when applicable.

AI-generated suggestions must be reviewed
before being included in the project.

Experimental results, bug stories and testing evidence
must come from actual team work.

## Morad - Collector Development

AI assistance:
- Explained Linux procfs and system resource measurements.
- Assisted with Bash function implementation and debugging.
- Suggested the VirtualBox temperature workaround.
- Assisted with PowerShell and Ubuntu host relay scripts.
- Helped implement atomic JSON writing and CSV generation.
- Assisted with alert state, hysteresis and recovery logic.
- Generated automated test scripts and Docker configuration.
- Helped prepare component documentation.

Human verification:
- Morad executed the implementation on Ubuntu VirtualBox.
- Morad performed resource stress experiments.
- Actual command outputs were used for debugging.
- All 11 alert test assertions passed.
- Ubuntu and Docker measurements were compared successfully
  in normal monitoring conditions.

Limitations:
- Elevated CPU load validation requires further investigation.
- Synthetic alert test fixtures are not experimental readings.
- Cross-machine deployment and final team integration remain
  subject to testing.

