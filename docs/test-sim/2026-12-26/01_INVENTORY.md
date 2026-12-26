# Test and sim mode re-look, 2026-12-26: inventory

Run by `/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.37.0, Phase 1), read-only on addon code, ahead of a
release of every roster addon. The owner's request (2026-12-26): "regenerate test/sim mode data for all addons in the
roster". Branch `feat/2026-12-26-release`.

**Focus.** The last deep re-look is `docs/test-sim/2026-12-16/` (frozen; TS-1 to TS-7 landed, its `04_PLAN.md`
ledger; TS-8 and TS-9 deferred). The last release answer is `docs/automated-tests/20261217-222606/ANALYSIS.md`
(*Refreshed*, citing it). This file cites that bundle for what it covered and records what moved since the tag
`2.1.0-release` (`b727844`, 2026-12-17):

| Commit(s) | Change | Surface |
|---|---|---|
| `d5a33af` TA-1, `8e408f6` TA-2 | Shift-click puts an item in the open auction house's search box (tracker mat rows, shopping list rows), else links it to chat | the tracker, the shopping window, the Recipe tree |
| `1ab87f9` TA-3 | The *Ready to craft* toast is a card: icon in a quality edge, eyebrow, the made item's name in its quality color ×N, a detail line (profession and skill, the difficulty word in its band color, the skill-up chance), a click hint; a click opens the recipe | the toast; test mode's preview card |
| `f9347b2` MA-01 … `4b4d278` MA-06, `5e353f6` | The account-wide mats bar: holdings read per location, a ranked model, the account total and the away look on each slot, the *Locations* drag list (`bar.where.<key>`, `bar.whereOrder`) on the Items tab; **test mode's sample shows account totals and away mats** (MA-06) | the mats bar, its flyout, its settings |
| `8f34217` ML-01 … `cc37f0e` ML-05 | Counter font and position settings, the total in the count's color, shared slot border and background, the flyout's own backdrop and border, a slot background insets the icon | the mats bar, its flyout |
| `5200c8b` MS-01, `65dced5`, `c500336` | Stacked counters (the count over `/total`), the away `0` gray only under `bar.awayGray` (off by default) | the mats bar |
| `07bfbb2` #141 | Waypoints on the library's shared provider list (Automatic the default), saved picks migrated | the waypoint arrow, its sample |
| `4a0e330` #142 | The item tooltip block written by the library's line roles | the item tooltip, its sample |
| `337e7c9` #161 | The Mats bar Order tab on the pooled ReorderPool list | settings panel only |
| `62aa9a5` #158, `8a9caa0`, `e6de4cd`, `97685a5` #155 | The recipe index warmed stepped in the idle slot; ForeverDB through the library's load scheduler; the stand-down withdraws a pending load | none drawn |
| `82b3a1c` | Load-time indexing announced in chat | a chat line at load |
| `7f7977c` PL-TC-146 | `unlimitedVendor` reads ForeverDB minor 8's corrected `vendorInfo` | classification data |
| `9235c31` | Icon art cropped 0.08 through the library | every icon |
| `97a2acd` | The tracker repaints in place and builds once per state | the tracker |
| re-vendors | LibKa0s v1.137.0 … v1.141.0 (CLAUDE.md names v1.142.0) | no preview surface adopted |

`git diff --stat 2.1.0-release HEAD -- modules/TestMode.lua modules/ProfessionChooser.lua`: `TestMode.lua` +53/-14
(MA-06's account sample), `ProfessionChooser.lua` 2 lines (icon crop).

The standards check and the inventory still cover the whole addon.

- **Standard:** v2.142.0 (2026-12-26), read from the sibling `WowAddonStandards` checkout, clean and at
  `git ls-remote origin master` (`10ff37b`), every section the command lists by the index's Sections list.
  `standards/preview-mode.md` last changed in `b72fee3` (a rename mention): no preview-mode rule moved since the
  2026-12-16 bundle's v2.134.0.
- **Sim major:** not consumed (no `LibKa0s-Sim-1.0` reference outside `libs/`; `docs/scope.md`: no simulator).
  preview-mode, *The in-game simulator*, is a MAY.
- **Provenance:** `CLAUDE.md:51` names LibKa0s v1.142.0; every binding tag preview-mode names is at or below it.
- **Clients:** `forever` (`roster_clients.py TradeCraft`). One client column.
- **Deviations read:** `docs/ARCHITECTURE.md` → `## Documented deviations`; none covers the test-mode samples, the
  toast or the mats bar's account mode.

## 1.1 What the addon draws (the focus rows)

The full row list is the 2026-12-09, 2026-12-14 and 2026-12-16 bundles' matrices, re-read against today's code and
unchanged in meaning. The rows below are what changed since `2.1.0-release`.

| Row | Feature or state | Source |
|---|---|---|
| R1 | Account total on each slot, stacked under the bags count as `/N` (default) | `modules/MatsBarSlot.lua`, `modules/MatsBar.lua:300-320` |
| R2 | The away look: a mat held only elsewhere, its icon darkened, its `0` white (default) | `modules/MatsBarSlot.lua:576-595` |
| R2b | The away `0` gray under `bar.awayGray` | same |
| R3 | *Count the whole account* off: the bags-only bar | `modules/MatsBar.lua:150-160` |
| R4 | *Locations* ticks (`bar.where.<key>`): an unticked location drops out of every total, a mat held only there leaves the bar | `modules/MatsBar.lua:240-280` (`weigh`, `bucketizeAccount`) |
| R5 | *Locations* order (`bar.whereOrder`): away mats rank by the first ticked location holding them | same (`rank`), `byRankCount` |
| R6 | Counter font and position (count, total, their X/Y, the total's point) | `modules/MatsBarSlot.lua:220-240` |
| R7 | The total drawn in the count's color | same |
| R8 | Slot border and background (shared), the background insetting the icon | `modules/MatsBarSlot.lua` |
| R9 | The flyout's own backdrop and border | `modules/MatsBarGrid.lua`, `modules/MatsBar.lua` |
| R10 | The Order tab's pooled list | `settings/PageMatsBar.lua` |
| R11 | *Ready to craft* card: eyebrow with the test marker, icon in a quality edge, name in quality color ×N, the hint | `modules/TrackerToast.lua:70-110` |
| R12 | The card's detail line: profession and skill, the difficulty word in its band color, the skill-up chance | `modules/TrackerToast.lua:58-68`, `:88-100` |
| R13 | The card's click opens the recipe; test mode's preview does nothing on a left click | `modules/TrackerToast.lua:175-200` |
| R14 | Shift-click: an item into the AH search box, else its link into chat | `modules/TreeNav.lua:91-110` |
| R15 | The item tooltip block on library line roles | `modules/Tooltip.lua` |
| R16 | *Show waypoints with* (Automatic, TomTom, TradeCraft's arrow, Chat only); the sample arrow only while the arrow resolves | `core/WaypointSetup.lua:69-72`, `:211-214` |
| R17 | The recipe index warmed in the idle slot | `modules/Tooltip.lua` |
| R18 | ForeverDB through the load scheduler; the stand-down withdraws a pending load | `core/ForeverDBSetup.lua` |
| R19 | The load-time indexing chat line | `core/AnnounceSetup.lua` |
| R20 | Icon crop 0.08 | library |
| R21 | The tracker repainting in place | `modules/Tracker.lua` |
| R22 | `unlimitedVendor` on corrected vendor data | `modules/Classify.lua:165` |

**Event-driven features new since `2.1.0-release`:** the richer *Ready to craft* card (a tracked recipe becoming
craftable on `BAGS_CHANGED`), the account totals moving on a bag, bank, mail or auction change. There is no simulator,
so each is either a test-mode state or a smoke row.

## 1.2 Inventory of test and sim data (groups A to H)

Unchanged since `docs/test-sim/2026-12-16/01_INVENTORY.md` except:

- **A. Test mode.** The switch and handler unchanged (`/tc test`, the Master-controls row, the launcher entry, the
  skin picker's eye). Data sets in `modules/TestMode.lua`, all static constants (deterministic), session-only:
  - `BAR` and `TMODE.BarModel()` (`:45-122`): MA-06 added `total` on six items (Linen Cloth 1208 over `/1350`),
    two away mats in Herb with a **fixed** `rank` (Wild Steelbloom 3355 `rank = 2`, the bank in the default order;
    Kingsblood 3356 `rank = 5`, alts' bags), and the bags-only shape when `bar.account` is off (`accountItem`,
    `:78-90`). `BarModel` reads `bar.account` and `NS.MatsBar.Order()`; it never reads `MB.Locations()`, so neither
    the ticks nor the order reach the sample: every item's total is its constant, and the two away mats keep their
    constant ranks.
  - `TRACKER` and `TMODE.Tracked()` (`:296-309`): Bronze Tube (recipe 3938) ×3. The toast's preview is built from
    its first entry (`modules/Tracker.lua:576-581`): `{ recipeID, qty, name, test = true }`, with no skill. The card's
    model reads `Compat.ProfessionSkill(3938)` live (`modules/TrackerToast.lua:60`, `:91`), which answers nil on a
    character without Engineering (`core/Compat.lua:953-963`: a skill of 0 is nil), so the band word and the chance
    drop out (`difficulty` returns nil) and the detail line is the profession's name at most.
  - `SHOP`, `TOOLTIP`, `BADGE_PRICE`, the tree and card samples: unchanged; the tooltip sample's rows already carry
    #142's roles (`role = "note"` on the marker line, `:384`).
- **B. Unlock preview.** None (test mode is explicit).
- **C. Simulator.** None.
- **D. One-shot previews.** The chooser's card previews (with their amber PREVIEW strip since 2026-12-16 TS-1); the
  toast's preview card (R11); the waypoint arrow's sample (`W:ShowSample`, only while the provider resolves to the
  arrow).
- **E. Sample people.** None: every sample is game content (items, recipes, a vendor NPC), preview-mode *Sample
  characters* binds no person here.
- **F. Suites.** `tests/test_test_mode.lua` (MA-06's cases: the account sample, the bags-only sample under
  `bar.account` off), `tests/test_tracker_toast.lua` (the card from a fixture with a skill; `:139` the preview's
  click does nothing; no case builds the preview card in test mode and reads its detail line), `tests/test_waypoint.lua`,
  `tests/test_matsbar*.lua`, `tests/test_fade.lua`. No case sets `bar.where.<key>` or `bar.whereOrder` with test mode
  on.
- **G. Smoke rows.** TEST-9 (the account mats bar in test mode, signed off 2026-12-24); TRACK-11 (the card; its test
  clause checks only the eyebrow); TEST-3 (the waypoint sample per provider).
- **H. Docs.** README test mode paragraph; `docs/data-flow.md` `## Test mode`; `docs/module-map.md` (`TestMode.lua`).

## 1.4 The client split

Forever only. Every id the samples name was checked by the earlier bundles; MA-06's two new ids are Forever trade
goods named in `defaults/MatCategories_Forever.lua` (Wild Steelbloom 3355, Kingsblood 3356) and read in game by
TEST-9 (signed off 2026-12-24). `## Interface: 16001` unchanged.

## 1.5 Secret values and combat

Forever has no secret values. Test mode's combat end and refusal are unchanged; the card's hint reads
"Opens when combat ends" in combat (`tests/test_tracker_toast.lua:78`).

## 1.7 The baseline

At `HEAD` (`7e04807`), through `~/.claude/dev-copilot/bin/ka0s-bounded`, output in the session scratchpad:

- `KA0S_KIT_CLIENT=forever lua tests/run.lua`: **1017 passed, 0 failed, 1 skipped** (1018).
- `luacheck .`: **0 warnings / 0 errors** in 140 files.

Green.
