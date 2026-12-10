# Analysis — 20261210-122656

- **Addon:** TradeCraft 0.2.0 (record schema 2, client interface 16001 — WoW Forever)
- **Record validated:** dump `addon` = `TradeCraft`, the repository this bundle sits in; dump
  `version` = `0.2.0`, matching `TradeCraft.toc:7` (`## Version: 0.2.0`); dump `schema` = 2, matching
  the vendored `libs/LibKa0s/Perf.lua:54` (`lib.SCHEMA = 2`); dump `interface` 16001 matches the TOC's
  `## Interface: 16001` (`TradeCraft.toc:1`). Both arms have frames (8270 and 8032), so the delta was
  computed rather than zeroed. Every rounded figure in [`report.md`](report.md) reconciles with the
  four-decimal figure in [`dump.json`](dump.json): the arms (42.1 s / 196.3 fps / 5.09 ms against
  42.1300 / 196.2972 / 5.0943; 40.3 s / 199.3 fps / 5.02 ms against 40.2910 / 199.3497 / 5.0163), the
  delta (+0.08 against 0.0780; the rounded arms subtract to 0.07, the unrounded ones to 0.078), and all
  four bucket rows (for example `bags` 5.90 / 0.140 / 2.014 against 5.8962 ms, 5.8962 / 42.13 =
  0.1400 ms/s, 2.0143 ms). Nothing failed.
- **Captured:** 2026-12-10 12:26 local (the record's `timestamp`, 1796885816, which is when the run
  finished; the stamp 20261210-122656 is rendered from it), label `2026-12-10 12:25`
- **Who / where:** Traxex (realm blank in the record), level 48 Hunter (the record's `spec` is
  `Hunter`) · Desolace (no subzone) · solo
- **Delta:** +0.08 ms/frame — **unresolved, below the floor**
- **Previous capture:** none — this is the first

## Headline

The store's first capture. Over a 42.1 s combat arm on WoW Forever, TradeCraft's bracketed code cost
**between 0.145 and 0.284 ms per second of combat** (the spread comes from two buckets seen both
nested and at top level; the likelier figure is near the low end), which is 0.0007 to 0.0014 ms of a
5.09 ms frame. All of it is the bag path: three debounced bag bumps (`bags`), each rebuilding the mats
bar (`bar`) at about 1.5 to 2 ms a time. The frame-time delta (+0.08 ms/frame) is far below the
0.5 ms/frame line and is unresolved. Six of the ten declared buckets never fired, because the run had
no Professions window, no Recipe tree and no tracked recipes. The bar rebuild is the one figure worth
watching: 1.95 ms to repaint a three-button bar is the largest bar call here.

## The arms

Both figures come from [`dump.json`](dump.json)'s `fps` block; the rounded forms are in
[`report.md`](report.md).

| Arm | Seconds | Frames | Avg fps | ms/frame |
|---|---|---|---|---|
| active (addon running) | 42.1300 | 8270 | 196.2972 | 5.0943 |
| suspended (addon inert) | 40.2910 | 8032 | 199.3497 | 5.0163 |
| **delta** (active − suspended) | +1.839 | +238 | −3.0525 | **+0.0780** |

The delta is unresolved. It is well under the ~0.5 ms/frame line below which `performance-§8` says
the instrument cannot see an addon, and that line is itself generous here: the ±0.3 ms/frame
run-to-run spread behind it was calibrated on 60–80 s arms, and these are 42.1 s and 40.3 s, so the
floor on this pair is wider by an amount no capture has measured. The sign is the expected one (the
active arm is slower), but a delta this far inside the floor carries no information in its sign. For
scale, the buckets account for 0.0007 to 0.0014 ms per frame; the +0.078 is 54 to 106 times that,
which is noise rather than the addon. The arms differ by 1.839 s (B 4.4% shorter); combat gating
equalizes when the arms start and stop, never what happens in them. About 196–199 fps on both arms is
clear of a round cap, so the client was not pinned.

## The buckets — what the addon actually cost

Every figure from [`dump.json`](dump.json)'s `buckets`; `ms/s` is `totalMs` over the **active** arm's
42.1300 s, as [`report.md`](report.md) computes it. Buckets nest — **do not sum the column**. No bucket
in `core/PerfSetup.lua:65-74` declares a `within`; every nesting below is **observed** at the call site
by `NS.PerfBracket`, which notes the bracket it found open (`core/PerfSetup.lua:24-33`).

| Bucket | Calls | Total ms | ms/s | Max ms | Parent |
|---|---|---|---|---|---|
| `bar` | 4 | 6.0201 | 0.1429 | 1.9536 | none declared (`core/PerfSetup.lua:66`); **observedMixed**: seen inside `bags` and at top level |
| `bags` | 3 | 5.8962 | 0.1400 | 2.0143 | none declared (`core/PerfSetup.lua:67`); `observedWithin: false`, i.e. **observed at top level** every time — a root |
| `tooltip` | 11 | 0.0336 | 0.0008 | 0.0071 | none declared (`core/PerfSetup.lua:72`); no `observedWithin` field, so its placement was **not observed** either way |
| `shop` | 6 | 0.0287 | 0.0007 | 0.0066 | none declared (`core/PerfSetup.lua:74`); **observedMixed**: seen inside `bags` and at top level |
| `tree` | — | — | — | — | declared at `core/PerfSetup.lua:65`, **absent: never fired** |
| `known` | — | — | — | — | declared at `core/PerfSetup.lua:68`, **absent: never fired** |
| `rows` | — | — | — | — | declared at `core/PerfSetup.lua:69`, **absent: never fired** |
| `filter` | — | — | — | — | declared at `core/PerfSetup.lua:70`, **absent: never fired** |
| `badges` | — | — | — | — | declared at `core/PerfSetup.lua:71`, **absent: never fired** |
| `tracker` | — | — | — | — | declared at `core/PerfSetup.lua:73`, **absent: never fired** |

The report footer says `bags` was "observed at top level"; the dump encodes that as the boolean
`"observedWithin":false`, not as a parent name. That is the library's encoding for "noted with no open
parent", and it is what makes `bags` a measured root rather than an assumed one.

**Total accounted cost: 0.1445 to 0.2843 ms per second of combat.** `bar` and `shop` are
`observedMixed`: part of each total is already inside `bags` and part is not, and the record does not
split them. The bounds:

- **Upper bound, 11.9786 ms (0.2843 ms/s, 0.0014 ms/frame):** every candidate root summed whole —
  `bags` + `bar` + `shop` + `tooltip`. This double-counts whatever share of `bar` and `shop` ran inside
  `bags`.
- **Lower bound, 6.0891 ms (0.1445 ms/s, 0.0007 ms/frame):** `bags` + `tooltip` + the part of `bar`
  that *must* have run at top level. `MB.Refresh` subscribes to `BAGS_CHANGED` once
  (`modules/MatsBar.lua:640`), and `Counts` sends that message once per bump
  (`modules/Counts.lua:42-46`), so at most 3 of the 4 `bar` calls ran inside `bags`. Three calls at no
  more than the 1.9536 ms max is 5.8608 ms, so at least 6.0201 − 5.8608 = 0.1593 ms of `bar` ran at top
  level. `shop`'s top-level share is left at zero (its whole total is 0.0287 ms). `tooltip` is counted
  as a root; it carries no observed parent, and at 0.0336 ms it moves neither bound.

The likelier reading is close to the lower bound. `bags` averaged 1.9654 ms per bump, and the bump
itself is a counter increment, a cache reset and one `SendMessage` (`modules/Counts.lua:42-46`); with
every window shut, the only subscribers doing real work are the bar and the shopping reconcile. So
nearly all of `bags` is plausibly the three nested bar rebuilds, and the fourth, top-level bar call
(a combat edge or an item-data repaint, `modules/MatsBar.lua:617-635`) reused the memoized model and
was cheap. That is an inference from the code, not a measurement: the record cannot split a mixed
bucket's calls.

The ratios that survive a change of combat duration:

- **0.071 bag bumps per second** (3 in 42.13 s). `Counts` debounces `BAG_UPDATE_DELAYED` into one bump
  per 0.2 s window (`modules/Counts.lua:4-8`, `:57-60`), so three bumps means at least three separate
  bag changes in the arm. The capture does not say what they were.
- **1.97 ms per bag bump; 1.51 ms per bar rebuild** (6.0201 / 4); worst single call 2.0143 ms
  (`bags`), 40% of one 5.09 ms frame. The rebuild is costly because a bump starts a new bag generation,
  so `MB.Model` rescans (`modules/MatsBar.lua:186-191`): `Compat.BagItems` walks every slot of every
  bag through `C_Container.GetContainerItemInfo` (`core/Compat.lua:570-579`), the scan buckets and
  sorts the items by category (`modules/MatsBar.lua:146-179`), and `paint` releases every pool and lays
  the bar out again (`modules/MatsBar.lua:496-526`). The bracket wraps all of it, the C calls included.
  The post-run diagnostics (debug was turned on after the run, so this is the bar at 12:26:57, not
  during the arm) show it shown in the `bar` layout with 3 categories and 3 buttons, so each bump is a
  full bag rescan to repaint three icons.
- **`shop`: 6 calls, 0.0048 ms each.** The shopping list reconciles on both `BAGS_CHANGED` and
  `HOLDINGS_CHANGED` (`modules/Shopping.lua:327-328`). Holdings arms its own debounced bump on every
  `BAGS_CHANGED` (`modules/Holdings.lua:238`, `:196-199`), and that bump sends `HOLDINGS_CHANGED` from a
  timer, outside `bags` (`modules/Holdings.lua:188-193`). Six calls is consistent with three inside
  `bags` and three at top level, one pair per bag bump, which also accounts for `observedMixed`; the
  record does not confirm the 3/3 split. The post-run diagnostics say the shopping list stored 0
  entries, which is why each reconcile is near-free.
- **`tooltip`: 11 fills, 0.0031 ms each.** The `tooltip` bucket is the LibKa0s-TooltipBlock Guard's own
  bracket (`modules/Tooltip.lua:56-57`, `:372`), which notes no parent, hence no `observedWithin`.
  Eleven item tooltips were filled during the arm. The capture cannot say whether the player hovered
  items or the mats bar refilled a hovered slot's tooltip after a repaint
  (`modules/MatsBarSlot.lua:255-262`, called at the end of `paint`).

### What the run did not exercise

Six declared buckets never fired. Each absence matches state the post-run diagnostics report (taken
after the run, so they describe the addon just after it, not during it):

- **`rows`, `filter`, `badges`**: the Professions window was not open. `RL:Repaint` brackets `rows`
  only while the list is shown (`modules/RecipeList.lua:979-984`); the Have-mats `filter` slices run
  only while `passWanted` holds, which needs the list shown and the filter on
  (`modules/RecipeList.lua:849-852`, `:897-905`); `RB:Refresh` returns before its `badges` bracket
  without an attached schematic form (`modules/ReagentBadges.lua:352-358`).
- **`tree`**: the Recipe tree was not shown (diagnostics: `tree shown=false`). `refreshOpen` refreshes
  only open views (`modules/TreeView.lua:821-825`), so the bag and holdings messages it receives
  (`modules/TreeView.lua:896-899`) did nothing.
- **`tracker`**: nothing was tracked (diagnostics: `tracker recipes=0`). `recheck` returns before its
  bracket when the store is empty and the tracker hidden (`modules/Tracker.lua:443-446`).
- **`known`**: no `TRADE_SKILL_LIST_UPDATE` or `TRADE_SKILL_DATA_SOURCE_CHANGED` arrived in the arm
  (`modules/Known.lua:118-125`), as expected with no profession window open in combat.

So this capture measured TradeCraft's ambient cost while fighting — the mats bar and the background
reconciles reacting to bag changes — and none of its main surfaces (the recipe list, its filter, the
reagent badges, the Recipe tree, the tracker). TradeCraft's heavy paths run at a profession window or
a vendor, not in combat, so this figure is most of what it costs in a fight; the rest of the addon has
no in-game figure.

## What the capture did not hold constant

From the context block and run log in [`report.md`](report.md):

- **Arm length.** A ran 42.130 s, B ran 40.291 s, 4.4% shorter. Both are a little over half the
  60–80 s the floor was calibrated on; ~30–40 s arms are what Forever allows, so the floor here is
  wider by an unmeasured amount.
- **The pulls.** Nothing ties the two arms to the same mob. A 10 s gap separates them (`Experiment A
  ENDED` 12:25:52, `Experiment B RECORDING` 12:26:02), with the suspend at 12:26:01.
- **No `/reload` and no zone change.** One `run started` banner and no world transition in the log.
  The `where:` line is taken once, at 12:25:03, so arm B's zone is inferred from the absence of a
  transition.
- **Solo, open world, both arms.** Desolace, which is what `performance-§7` asks for.
- **The suspend is clean in the log.** `addon SUSPENDED — inert` before arm B armed, and `addon
  RESUMED — events and frames restored` before the save. `dump.json` carries one aggregate `buckets`
  object for the run; the brackets record only while an experiment window is open
  (`libs/LibKa0s/PerfSampler.lua:228`, `:238`), and in arm B the addon is stood down, so the bucket
  totals are arm A's work. The arm-B half of that is the library's design, not something the record
  shows.
- **Bag activity is not controlled.** The three bag bumps came from whatever changed the bags during
  arm A. Arm B may have had more, fewer or none, and it would not show, because the addon was inert.
- **Debug logging was off during the run.** Every run line is `[Perf]`; the diagnostics the lead
  summarized were taken after debug was turned on at 12:26:57, after the report.

## What moved

First capture — nothing to diff against; every figure above is a baseline reading. There is no earlier
bundle in this store on either client.

## Actions

1. **Make the mats bar's rebuild cheaper, or confirm the cost is acceptable.** Each `BAGS_CHANGED`
   costs a full bag walk, a re-bucket and a full relayout (`modules/MatsBar.lua:186-191`, `:496-526`,
   `core/Compat.lua:570-579`): 1.51 ms per `bar` call on average and 1.95 ms at worst, for three
   buttons. At 0.071 bumps/s that is about 0.14 ms/s, which is small, but the cost scales with bag
   churn rather than with the bar's size. Candidates: skip the relayout when the rescanned model is
   unchanged, or update only the counts. Measure first: a capture with heavier bag churn would show
   whether it matters. **New here.**
2. **Exercise the surfaces this run never reached.** A capture with the Professions window open and
   the Have-mats filter on, the Recipe tree open, and a recipe tracked would make `rows`, `filter`,
   `badges`, `tree` and `tracker` fire (`known` follows the window opening). These are the addon's
   heavy paths and the store has no in-game figure for any of them. A perf arm needs combat to open,
   so this means fighting with the windows up, or accepting that these buckets are read from the
   offline scenarios. **New here.**
3. **Give `tooltip` an observed placement.** The TooltipBlock Guard notes without a parent key, so
   `tooltip` is the only bucket here with neither nesting nor top level observed. If the mats bar's
   `Refill` fills tooltips inside `bar`, the accounting double-counts them. At 0.0336 ms it does not
   matter now; the gap is in the vendored library's Guard, not in this addon, so it belongs in a
   LibKa0s issue if pursued. **New here.**
4. **Note the bag churn during the next capture.** Three bumps is a small sample for a per-bump cost;
   a note of what was looted or consumed during arm A would make the `bags` count interpretable.
   **New here.**

**Baseline for Forever (bag path only, no windows open):** 0.1445–0.2843 ms/s accounted cost,
0.071 bag bumps/s, 1.97 ms per bump, 1.51 ms per bar rebuild, 0.0048 ms per shop reconcile,
0.0031 ms per tooltip fill, 2.0143 ms worst call.
