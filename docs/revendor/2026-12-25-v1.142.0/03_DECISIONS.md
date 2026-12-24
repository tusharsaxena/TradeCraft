# Decisions

The round's brief is payload only: nothing is adopted and no issue is filed. Each candidate is deferred
to TradeCraft's next settings coverage pass (`/dev-copilot:wow-settings-coverage`), which decides it
against options-ui's coverage rules.

| Candidate | Decision | Rationale |
|---|---|---|
| WaypointArrow `alpha` + Arrow opacity row | deferred (next settings coverage pass) | New player-facing setting; belongs in the coverage pass with its row, default and smoke row. |
| Toast `d.alpha` / `SetAlpha` | deferred (next settings coverage pass) | Same. |
| Toast `d.channel` | deferred (next settings coverage pass) | The toast plays no sound today; only relevant if a sound is added. |
