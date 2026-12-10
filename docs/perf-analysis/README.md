# Perf analysis — Ka0s TradeCraft

The standing store of **in-game** performance captures (performance-§8). Each capture is a frozen
bundle `docs/perf-analysis/<YYYYMMDD-HHMMSS>/`, stamped in local time from the record's own
timestamp, holding three artifacts:

- `report.md` — the report the player copied out of the client after `/tc perf finish`;
- `dump.json` — the verbatim one-line JSON capture from the same run (`TradeCraftPerfDB`; schema:
  LibKa0s-Perf-1.0's capture contract, `docs/api/Perf` in the LibKa0s repo);
- `ANALYSIS.md` — the write-up.

Bundles are produced by `/dev-copilot:wow-perf-analysis` from a real client paste, never assembled
from the offline scenarios or the source, and never edited after they are written. Offline runs live
in [`docs/automated-tests/`](../automated-tests/README.md) (automated-tests-§7).

## Taking a capture

In game: `/tc perf` shows the steps; start, play the scenario, then `/tc perf finish` and copy the
report and the dump out of the panel.

## Capture index

| Stamp | Addon version | Label | What it measured | Bundle |
|---|---|---|---|---|
| `20261210-122656` | 0.2.0 | `2026-12-10 12:25` | First capture, on **WoW Forever** (interface 16001). Solo level-48 hunter, Desolace, 42.1 s active arm: **0.145–0.284 ms/s** of accounted addon cost, all of it the bag path (3 bag bumps, each a ~1.5–2 ms mats bar rebuild). Delta +0.08 ms/frame, **unresolved**. `tree`, `known`, `rows`, `filter`, `badges` and `tracker` never fired: no Professions window, no Recipe tree, nothing tracked. | [20261210-122656](20261210-122656/ANALYSIS.md) |

The ±0.3 ms/frame resolution floor on `fps.deltaMsPerFrame` was calibrated on 60–80 s arms; Forever
captures run ~30–40 s arms, so the floor on them is wider by an unmeasured amount. Read the buckets
as the addon's cost.
