# Decisions: LibKa0s v1.135.0 -> v1.137.0

Pre-decided by the run's manifest (Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/plan-data/items.tsv`,
rows `PL-RV-TradeCraft`, `PL-R-TradeCraft`, `PL-TC-146`); no interview, and no GitHub issue filed for anything.

| Candidate | Decision | Source |
|---|---|---|
| ForeverDB scheduler (`ScheduleLoad`, `RequestLoad`, `LoadLine`) | adopt: PL-R-TradeCraft | items.tsv `PL-R-TradeCraft` (LibKa0s#150) |
| `unlimitedVendor` on the corrected `vendorInfo` | adopt: PL-TC-146 | items.tsv `PL-TC-146` (LibKa0s#146) |
| `W.SearchBox` clear mark + debounce | adopt: PL-R-TradeCraft | items.tsv (LibKa0s#148), owner ruling |
| Stepper / WhenIdle, LoadingState, OpenTimer + long-frame watch + timing section | adopt: PL-R-TradeCraft | items.tsv (LibKa0s#149) |
| `perf_budget.lua` window scenarios | adopt: PL-R-TradeCraft | 04_EXECUTION_PLAN M4 |
| VirtualList, kept tabs, idle font preload / picker warm, stepReports | adopt: PL-R-TradeCraft, where `01_AUDIT.md` section 5 lists it | 01_AUDIT.md section 6 (X-n) |
| Whole-module adoptions (class C), ForeverDB creature lookups | deferred, out of scope for this run | run brief |
