# Execution plan: LibKa0s v1.139.1 -> v1.140.0

1. `LN-RV-TradeCraft`: both payloads after the prune and the provenance line.
2. `LN-AD-TradeCraft` (the run's brief): tests first (registration with `shared = { "foreverdb", "recipes" }`,
   `enabled()` false when the setting is off, stood down, perf-held or in test mode, the setting's default),
   then the `Announce:Host` call at OnEnable, the `Unhost` at stand-down, the setting on the General
   page, its locale keys, `docs/settings-panel.md` and a smoke row.
