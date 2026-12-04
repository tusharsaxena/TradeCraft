# Review findings: Ka0s TradeCraft, 2026-12-04

**Verdict: minor issues.** One High functional bug (the tracker's "ready" toast and the tree footer's
sub-craft count). Five Medium/Low items. Nothing blocks the M9 handoff; F-001 should be fixed before
v0.1.0 ships.

**Resolved scope:** the whole addon at `feat/2026-12-04-v0.1.0` @ `0aca65a` (Forever only), with the
focus on what M2-M8 added (`git diff master..HEAD`: 98 files, +15605/-533). `libs/` and `tests/_kit/`
are vendored and were not reviewed as this addon's code. The vendored LibKa0s is the pre-release
`46b24638` by design until M10, so it is not a finding. Profile check: `dev-copilot-profile` printed
`profile=wow kind=addon reason=toc:## Interface`.

## Measurement run

All runs from the repo root through `~/.claude/dev-copilot/bin/ka0s-bounded`, output in the session
scratchpad, nothing written into the repo.

| Suite | Result | Command |
|---|---|---|
| luacheck | **pass**: 0 warnings / 0 errors in 90 files | `ka0s-bounded luacheck .` |
| Headless suite | **pass**: 434 passed, 0 failed, 1 skipped, 435 total. The skip is the kit's diagnostics-contract opt-out case, which does not apply here | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` |
| Fresh `--list` inventory | **pass**: identical to the committed `docs/test-cases.md` after CR-normalization (empty `diff`) | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --list` |
| Gate lizard | **pass**: no warnings | `ka0s-bounded lizard -C 15 -w core modules settings defaults locales` |
| Sighted complexity | **pass**: 0 warnings, 1925 functions, 13701 NLOC, avg CCN 2.4, **max CCN 15** (at the threshold, not over). Kit revision 70, so the run is sighted; the console reported no blind or crashed files | `KA0S_KIT_CLIENT=forever ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` |
| Offline perf | **ran** (exit 0, zero-overhead pin held: `bracketOff` 0.0 B/call vs `bracketAbsent` 0.0). Off/On bytes agree within a few bytes per scenario. `recipeIndexBuild` 5.4 ms and 1.77 MB per build, `barRefresh200` 0.81 ms and 91 KB, `bagStorm` 0.40 ms and 36.6 KB | `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/perf.lua` |
| `make test` | not applicable (no root Makefile) | — |
| Vendor sync | **clean** against the LibKa0s worktree `#Worktrees/LibKa0s-tradecraft` @ `46b24638`: `diff -rq libs/LibKa0s <wt>/LibKa0s` reports only `media/sounds` absent here. That is correct: no `LibKa0s sounds:` line means none (`tests/_kit/vendor_sync.lua:78-89`). The pruned icons were filtered out. `tests/_kit` against `<wt>/testkit`: no difference | `diff -rq` |
| Cross-addon 1: slash tokens | **clean**: 40 roots across 21 roster addons, no duplicates. TradeCraft registers `tc` and `tradecraft`. No raw `SLASH_*` in any loaded source | the two loops in the overlay, roster from the standards worktree's `ADDONS.md` (21 rows) |
| Cross-addon 2: vendored minors | **split, expected**: 19 addons share one minor set at v1.124.1, LootHistory is at v1.126.0 (Feed 5, WidgetsHeader 4), and TradeCraft is at the pre-release (ForeverDB 5, Recipes 1, DebugLogDiagnostics 16, Feed 4, WidgetsHeader 3). No major or per-file minor is shared at one number with different bytes, so the hazard is not live. See the M10 note below | the class-2 loop |
| Cross-addon 3: payload bytes | covered by the class-2 split: the differing files all carry differing minors (`DebugLogDiagnostics.lua` DIAG_MINOR 15 vs 16, `ForeverDB.lua` 4 vs 5, and `Feed.lua` / `WidgetsHeader.lua` vs LootHistory). The reference addon is AbsorbTracker | `diff -rq AbsorbTracker/libs/LibKa0s TradeCraft/libs/LibKa0s` |
| Cross-addon 4: `## Interface:` | **clean**: one Retail value (120105), one Forever value (16001). TradeCraft's single `16001` fits its `Forever` row | the class-4 loop |

**Committed artifacts that disagree with today's run:**

- `docs/automated-tests/RESULTS.md`: its newest bundle `20261204-043257` measured `3095787` (the M1 scaffold, 161 cases, 655 functions, max CCN 14). The runner itself says it is 46 commits behind HEAD. That is expected: M9 step 2 (`/dev-copilot:wow-automated-tests`) has not run yet. The figures are stale, not wrong.
- `docs/test-cases.md` and the README badge (`Tests-434/434_passing`) agree with today's run.

**M10 note (measured, not a finding):** LibKa0s `master` is already at `v1.126.0`, and
`git merge-base --is-ancestor v1.126.0 HEAD` in the LibKa0s worktree says the TradeCraft branch does
**not** contain it. M10 step 1 says "rebasing first if master moved": master has moved. The rebase
must carry the branch's DIAG_MINOR 16 above whatever master holds, or class 2 turns live.

**Standards cross-check:** the standard was read from the local worktree
`#Worktrees/WowAddonStandards-tradecraft` @ `81bb9b3` (v2.126.0, clean tree). The task named that
source because GitHub `main` is one version behind. See `02_PROPOSED_CHANGES.md`.

## High

### F-001 `[correctness]` The tracker's "ready" toast and the tree's "after sub-crafts" ignore sub-crafts once one craft is possible

- **Where:** `modules/Craftability.lua:177`, `if now >= 1 then return e end`, which returns before
  `:178` `e.extra = Craft:Simulate(recipeID, {}, 0, { [recipeID] = true })`. The values are read by
  `modules/Tracker.lua:108`, `return type(e) == "table" and ((e.now or 0) + (e.extra or 0)) >= entry.qty`,
  and by `modules/TreeModel.lua:347` (`crafts()`), which feeds `modules/TreeView.lua:433`
  `L["Craft now: %d · after sub-crafts: +%d"]`.
- **Problem:** `extra` is only computed when `now == 0`. The tracker treats `now + extra` as "crafts
  possible", so a tracked ×N recipe whose bags make between 1 and N-1 crafts directly never counts the
  crafts its known sub-recipes would add.
- **Impact:** the "Ready to craft" toast never fires for that recipe, and the header never reads
  "ready", even when every craft is makeable. The docked tree's footer reads "after sub-crafts: +0" in
  the same state. The pip is correct ("×now"); only the tracker and the footer are wrong.
- **Reachability:** any player who tracks a recipe ×2 or more (the footer's "Track ×N" at the default
  `tracker.toast` on), holds mats for at least one direct craft, and knows a sub-recipe for the rest:
  the ordinary "smelt the rest of the bars" case.
- **Evidence (throwaway test in a scratch copy, not committed):** fixture dagger (bar ×2 + herb ×1),
  bags 2 bars, 3 herbs, 4 ore, smelt (ore→bar) known. `NS.Craft:Simulate` answers **3**, but after
  `NS.Tracker:Add(dagger, 3)` the entry's `done` stays nil. The case
  `REVIEW F1: now>=1 hides the sub-craft extra` **FAILED** with "tracked x3 should be ready".
- **Coverage gap:** every toast case in `tests/test_tracker.lua` (`:117` "tracker progress and toast
  once", `:137` "tracker: craftable through known sub-recipes counts", `:146`) tracks ×1, where
  `now ≥ 1` already means ready. Nothing pins 1 ≤ now < qty.

## Medium

### F-002 `[ux]` The tree footer's "To buy" counts mats under an unlearned sub-recipe; "+ Shopping list" then adds nothing

- **Where:** `modules/TreeModel.lua:332`, `if #(node.children or {}) > 0 then` (the roll-up walks into
  any expanded crafted node, learned or not), and `:376` (`leafWalk`, the tracker's leaves, the same).
  Compare `modules/Shopping.lua:90`,
  `if node.kind == "crafted" and (node.satisfied or node.known == false) then return end`.
- **Problem:** `TreeModel:Expand` expands an unlearned maker for display (correct, by design). The
  roll-up and the tracker's leaves then count its reagents as to-buy and to-gather, while the shopping
  list deliberately skips them.
- **Impact:** one footer reads "To buy: 2 (1s 20c)" and its own "+ Shopping list" button prints "Nothing
  to buy from a vendor for …". The tracker likewise shows progress bars for mats of a sub-recipe the
  player cannot craft.
- **Reachability:** any player who opens the Mats tree on a recipe with a crafted reagent whose maker
  they have not learned, with ForeverDB loaded so that a leaf reads as vendor.
- **Evidence (throwaway test):** the fixture shell (casing ×1, casing from ore ×2 via an unlearned
  recipe), `preset = "present"`. The roll-up's buy total is **2** and `Shopping:Add(SHELL, 1)` answers
  **0**: `REVIEW F2` FAILED (expected 0, got 2). The shopping side is pinned on purpose by
  "shopping: an unlearned sub-recipe's vendor mats are not listed". The roll-up side has no case.

### F-003 `[ux]` A shopping-list add refused in combat says it "waits until combat ends", then is dropped

- **Where:** `modules/Shopping.lua:105`,
  `NS.Print(L["Adding to the shopping list waits until combat ends."])`, reached from `:133`
  `if not NS.Classify:LoadSources() then return refused() end`. Nothing queues the add.
- **Problem:** the line promises a deferral (as the badges' and the tree's ForeverDB loads really do
  defer to `PLAYER_REGEN_ENABLED`), but the add is discarded.
- **Impact:** a player who clicks "+ Shopping list" in combat reads that it will happen, and later finds
  the list empty at the vendor. This holds even when ForeverDB is already loaded, because
  `LoadSources` refuses in combat first.
- **Reachability:** any player clicking "+ Shopping list" (badges or tree footer) while in combat. Both
  buttons stay clickable in combat.
- **Evidence (throwaway test):** add in combat, then `PLAYER_REGEN_ENABLED` and the timers fired: the
  list has **0** entries. `REVIEW F5` FAILED (expected 1, got 0).

## Low

### F-004 `[layering]` The mats-bar flyout is a HUD popup drawn at the HUD's own strata, and in "click" mode nothing dismisses it from outside

- **Where:** `modules/MatsBarBar.lua:66`, `f:SetFrameStrata(LAYERS.STRATA.HUD)`. `core/Constants.lua:42`
  `STRATA = { HUD = "MEDIUM", WINDOW = "MEDIUM" }` has no `HUD_POPUP` key. `modules/MatsBarBar.lua:180`
  `BL.Toggle` and the bar body's `OnMouseDown` (`modules/MatsBar.lua:412-414`) are the only closers
  in click mode. The census
  `git ls-files '*.lua' | grep -vE '^(libs/|tests/)' | xargs grep -n GLOBAL_MOUSE_DOWN` (authored,
  loaded source) prints nothing.
- **Problem:** frame-layering-§1 places a transient surface opened from a HUD element at T3, "one
  strata above the HUD root" (§4: "set once at construction"). §4 also asks a transient popup to close
  on an outside press. With `bar.flyout = "click"` the flyout stays up until the player clicks its own
  category or the bar's body again.
- **Impact:** draws correctly today. It can be covered by another addon's `MEDIUM` frame, and in click
  mode it lingers over the screen after the player clicks elsewhere.
- **Reachability:** any player with the bar layout. The lingering half needs the non-default
  `bar.flyout = "click"`.

### F-005 `[ux]` The tooltip settings rows describe a different block than the one drawn

- **Where:** `settings/Pages.lua:186`, `L["Add the recipes an item is used in to its tooltip."]`, and
  `:188`, `L["Hold Shift over an item to list every recipe it is used in."]`. What Shift actually
  does is `modules/Tooltip.lua:143`, `everySource(rows, src, ranked)`: every **source**, vendors
  first. The used-in line stays "the first two by name and +K" either way (`usedInRows`).
- **Problem:** the row's text says Shift lists every recipe. The code lists every source, and the
  short block also carries the source badge, the best source and the held count.
- **Impact:** a player looking for the full used-in list turns Shift detail on and gets a source list.
- **Reachability:** any player reading the Tooltips settings page. No runtime effect.

### F-006 `[ux]` A profile switch leaves the tracker's lock mark showing the old profile's state

- **Where:** `core/TradeCraft.lua:168` `reloadProfile()` re-applies the tree window, the panel, the
  bar, the recipe list and the waypoint, but not the tracker. `modules/Tracker.lua:159`
  (`paintLock`) runs only from `TR.Refresh` (`:320`), `TR.SetLocked` and `build`. `tracker.locked` is
  a profile row (`defaults/Profile.lua`, `settings/Pages.lua:202`).
- **Problem:** after a profile switch, copy or reset, the mark keeps the previous profile's lock or
  unlock icon until the next bag change or track change repaints the list. The drag itself reads
  `locked()` live, so the behavior is right and only the mark is wrong.
- **Reachability:** a player with something tracked who switches to a profile with the other
  `tracker.locked` value. Verified by reading; no throwaway test was run for this one.

## Checked and not raised

- **Taint rules (Global Constraints):** no `ShowUIPanel`, `CraftRecipe`, `OpenRecipe` call (Probe only
  reads the path's type), `CraftingPage:Init` hook or field written to a Blizzard frame anywhere in
  authored source (census over `git ls-files '*.lua' | grep -vE '^(libs/|tests/)'`). Every Blizzard
  hook is `hooksecurefunc`/`HookScript`/a CallbackRegistry callback, each body is pcall-guarded, and
  none calls a Blizzard handler (events-frames-taint-§10).
- **A hover never loads ForeverDB:** the tooltip path reads `NS.Classify:Sources`/`Primary`, which
  return nil/fall back unless `IsLoaded()` is true. The diagnostics report reads `Status`/`IsLoaded`
  only. `Available()` (the loading call) is reached only from `Classify:LoadSources`, whose callers
  are the badges' first selection, the tree's first open and the shopping add.
- **Disabled stand-down:** every module appends a stand-down step. Events, timers, the bus and the
  EventRegistry callback are taken down. The two unremovable hooks (tooltip processor, Alt+click) are
  latched. test_disabled steps 1-11 cover it.
- **Cycle and bound safety (Review Focus 1):** the depth cap, the `seen`/`making` guards and the
  5000-step budget are all present. The bisection assumes monotone feasibility, which holds for the
  pool simulation.
- **Documented limitations not re-raised:** the dropped-profession cache, the "Hide" filter mode
  dimming, the pip over `SkillUps`, the bundle-buy quantity semantics and the `~` rate mark are in
  `docs/ARCHITECTURE.md` → *Known Limitations* or `docs/forever-quirks.md`.

No `[upstream]` or `[cross-addon]` findings.
