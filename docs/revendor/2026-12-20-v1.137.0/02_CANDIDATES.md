# Candidates: LibKa0s v1.135.0 -> v1.137.0

Non-interactive run (`PL-RV-TradeCraft`, Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/`). The run's
manifest (`plan-data/items.tsv`: `PL-R-TradeCraft`, `PL-TC-146`) and `01_AUDIT.md` section 5 pre-decide adoption;
nothing here is put to an interview. Sources: the tag's `CHANGELOG.md` v1.136.0 and v1.137.0 blocks and the
`docs/api/` documents they link.

## A. Delivered on the copy (no host change)

- ForeverDB 8 `vendorInfo` limit from `vlim` (LibKa0s#146): `unlimitedVendor` (`modules/Classify.lua:80`) reads the
  corrected `limited` at once; stacked vendors without a `vlim` row now count as unlimited.
- ForeverDB 7.1 / 8 review fixes (Full never in the base's frame; stepped builds hold no step of their own).
- Skin 20: a skin change paints shown frames only; hidden ones on show.
- FeedPreview 4, VerdictScore 3 / VerdictGear 4: not consumed by this addon; nothing moves.
- DebugLogDiagnostics 18: the ForeverDB diagnostics line gains `LoadLine()` once a host asked the scheduler.
- OptionsSkinPicker 15 / Queue 4: the picker's first open lists rows on the list's first open, faces warmed in steps.
- OptionsScroll 14 / OptionsMedia 6: the font preload is stepped from a show.
- Options 42: `RefreshAllPanels` on a hidden page is documented as deferred (no code change).

## B. Host change (candidates)

| Candidate | Evidence | Touches | Recommendation | Blast |
|---|---|---|---|---|
| ForeverDB scheduler: `ScheduleLoad` at `OnEnable` (idle), `RequestLoad` for hover/window asks, drop the host's own combat deferral, `LoadLine()` in diagnostics | CHANGELOG v1.137.0 line 42; `docs/api/ForeverDB/version-8.2.1-docs.md:225` | `modules/Classify.lua` (`LoadSources`), `core/ForeverDBSetup.lua`, diagnostics | adopt: PL-R-TradeCraft | replaces host load path |
| `unlimitedVendor` on the corrected `vendorInfo`, with tests | CHANGELOG v1.137.0 line 10 | `modules/Classify.lua` | adopt: PL-TC-146 (after PL-R-TradeCraft) | replaces |
| `W.SearchBox` clear mark + debounce for the recipe list's search box (the owner's ruling: the box's "x" replaces own clear controls) | CHANGELOG v1.137.0 lines 21-26, 68-76 | `modules/RecipeList.lua` | adopt: PL-R-TradeCraft | replaces |
| `Stepper` for work past 5 ms a frame; `Stepper.WhenIdle` for login/PEW work | CHANGELOG v1.137.0 line 34; `docs/api/Stepper/` | per `01_AUDIT.md` section 5 | adopt: PL-R-TradeCraft | additive / replaces |
| `W.LoadingState` for a pane that waits | CHANGELOG v1.137.0 line 31 | Recipe tree detail | adopt: PL-R-TradeCraft (where the audit lists it) | additive |
| `D:OpenTimer` brackets, `D:WatchLongFrames(true)`, `{ "timing", D.TimingSection }` | CHANGELOG v1.137.0 line 34 | window opens, diagnostics | adopt: PL-R-TradeCraft | additive |
| `perf_budget.lua` window scenarios in `tests/perf.lua` | CHANGELOG v1.137.0 line 46 | `tests/perf.lua` | adopt: PL-R-TradeCraft | additive |
| `W.VirtualList` for a list that builds a frame per row | CHANGELOG v1.137.0 line 110 | lists the audit names | adopt: PL-R-TradeCraft (where the audit lists it) | replaces |
| `fontPreload = "idle"`, `skinPickerWarm = "idle"` in the Options descriptor | CHANGELOG v1.137.0 lines 119, 127 | `settings/OptionsSetup.lua` | adopt: PL-R-TradeCraft | additive |
| `stepReports = true` + `D:CancelReport()` in standDown | CHANGELOG v1.137.0 line 134 | `core/DebugLogSetup.lua` | adopt: PL-R-TradeCraft (if a report runs past 100 lines) | additive |
| Kept tabs (`keep = true`, `O.ViewSwitch`, `O.ForgetTabs`) | CHANGELOG v1.137.0 line 92 | tabbed settings pages | adopt: PL-R-TradeCraft (where the audit lists it) | additive |

## C. Whole-module adoption

- `LibKa0s-Verdict-1.0`, `-Feed-1.0`, `-IconBrowser-1.0`, `-Callout-1.0`, `-Charts-1.0`, `-Export-1.0`, `-Glow-1.0`,
  `-Item-1.0`, `-Role-1.0`, `-Sim-1.0`: unconsumed before this range and unchanged in scope by it; deferred, out of
  scope for this run.
- ForeverDB 7.1 creature lookups (`DropsOf`, `SearchNPCs`, ...): deferred, out of scope for this run.
