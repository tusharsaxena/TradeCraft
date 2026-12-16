# Candidates: LibKa0s v1.134.0 -> v1.135.0

Sources: `01_DELTA.md`'s range, the `## v1.135.0` block of the tag's `CHANGELOG.md`, LibKa0s `docs/releasing.md`
step 8's v1.135.0 paragraph, and the run's grip brief (Ka0sAddonsCommonTasks
`docs/2026-12-15-OWNER_FEEDBACK_ROUND8/plan-data/grip-brief.md`).

## A. Delivered on the copy (no host change)

- The library's own resizable windows (debug console, copy window, perf panel, sim panel) carry Core 22's grip; none
  of them is passed a lock by this addon, so they behave as before.
- OptionsComposeMaster 4's plain *Lock frame* tooltip sentence: this addon composes no plain *Lock frame* row.

## B. Host change required

- **B1 Locked grip (Core 22 `opts.isLocked`, `grip:Sync()`, `SyncResizeGrips`; WidgetsHeader 7; Widgets 33).** Applies
  to a host window that is both resizable and lockable. TradeCraft has none: no `MakeResizable`, no `opts.resize`, no
  `gripShown` (`grep -rnE "MakeResizable|resizeGrip|StartSizing|opts\.resize|SetResizable|gripShown|SetGrip"` over
  `core modules settings` prints nothing; the tracker's and the Recipe tree's folds pass `resize = false`). Not
  applicable.

## C. Whole-module adoption

Unchanged: no unconsumed major moved; earlier declines stand.
