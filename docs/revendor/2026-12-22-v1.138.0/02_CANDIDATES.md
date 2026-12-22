# Candidates: LibKa0s v1.137.0 -> v1.138.0

Sources: `git -C ../LibKa0s log --oneline v1.137.0..v1.138.0` and the *To adopt* lines in the CHANGELOG v1.138.0 block.
This run's matrix (Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/04_EXECUTION_PLAN.md`, M3) decides them in advance.

| Class | Item | Evidence | Decision |
|---|---|---|---|
| A | #140: header title bounded against its controls (SkinPaintTitle 1) | CHANGELOG v1.138.0 *A header title bounded* | delivered |
| A | #143: `S.Font` role; mask textures in the paint recorder (kit 79) | CHANGELOG v1.138.0 | delivered |
| A | #154: diagnostics report one step per frame (where opted in) | CHANGELOG v1.138.0 | delivered |
| A | #160: kept tab bodies; first visit drawn above the fold | CHANGELOG v1.138.0 | delivered (suites checked in IR-R) |
| B | Icon crop at 0.08 through `Core.CropIcon` / `SetIcon` / `IconFloor` (TradeCraft `ZOOM` 7 rises) | CHANGELOG v1.138.0 *The icon crop* | adopt: this run |
| B | #141: shared waypoint provider (`ProviderRow`, `SetLine`, `MigrateProvider`) | CHANGELOG v1.138.0 *Who shows a waypoint* | adopt: this run |
| B | #142: tooltip line roles | CHANGELOG v1.138.0 *Several rules per tooltip* | adopt: this run |
| B | #153: `LibKa0s forever: yes.` | CHANGELOG v1.138.0 *The WoW Forever data opt-in* | done in the re-vendor commit |
| B | #155: `WithdrawLoad` when the feature stands down | CHANGELOG v1.138.0 *Withdrawing a ForeverDB ask* | adopt: this run |
| B | #158: `R.StartIndexing` for the idle warm | CHANGELOG v1.138.0 *The Recipes index build is stepped* | adopt: this run (consumer check) |
| B | #161: pooled reorder list, `IsDragging()` | CHANGELOG v1.138.0 *A pooled reorder list* | adopt: this run |
| B | #157: `ItemSources(id, { kinds })` / `ItemSourceCounts` (would win back the bytes in 01 blocker 3) | CHANGELOG v1.138.0 *Part of an item's sources* | deferred, out of scope |
| B | #159: stepped export job | CHANGELOG v1.138.0 | deferred, out of scope |
| B | #162: `W.VirtualBand` | CHANGELOG v1.138.0 | deferred, out of scope |
| B | #156: `IndexReady("itemNames")` | CHANGELOG v1.138.0 | deferred, out of scope (TradeCraft does not search item names) |
