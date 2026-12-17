
# SoofWare - Decision Log

## Initial Design Decisions

| ID | Decision | Alternatives | Selected Approach | Reason |
|---|---|---|---|---|
| DEC-01 | Historical storage | CSV, JSON Lines, InfluxDB | CSV | Simple Bash and AWK processing |
| DEC-02 | Current data exchange | REST API, Database, JSON files | JSON files | Reduces unnecessary complexity |
| DEC-03 | Prediction method | Moving average, Linear trend, Machine learning | Moving average and trend | Explainable and suitable for recorded system metrics |
| DEC-04 | Frontend technology | React, Vue, Vanilla JavaScript | Vanilla JavaScript | Matches course requirements and simplifies development |
| DEC-05 | Extra metric | Open files, Users, Zombie processes | Zombie processes | Demonstrates process lifecycle and supports VM fallback |
| DEC-06 | Creature | Robot, Cat, Sheep | Original Egyptian sheep | Distinctive and expressive personality |
| DEC-07 | Project language | English, Arabic, Mixed | English technical terms with Egyptian dialogue | Technical clarity and originality |
| DEC-08 | Container architecture | Three services, Four services | Four services | Separates component responsibilities |
| DEC-09 | Version control | Shared main, Individual branches | Branch per component | Independent development and reviewed integration |
| DEC-10 | Security approach | Automatic remediation, Detection only | Detection and reporting | Prevents unsafe system modification |
| DEC-11 | Desktop notifications | Direct container access, Host script | Separate host script | Avoids weakening container security |
| DEC-12 | Initial project scope | Database and distributed monitoring, File-based monitoring | File-based monitoring | Complete core functionality and approved bonuses first |

## Future Decisions

Record additional component decisions during development.

Each entry should include:

- Date.
- Component.
- Decision owner.
- Problem or requirement.
- Available alternatives.
- Selected approach.
- Reason for selection.
- Result or verification.

Team members must review these initial decisions
and explain their choices in their own words.
