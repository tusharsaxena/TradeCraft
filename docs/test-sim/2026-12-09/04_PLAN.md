# Test and sim mode re-look, 2026-12-09: Phase 2b plan

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`, executing [03_FIX_LIST.md](03_FIX_LIST.md). Files 01 to 03
are frozen from this approval on; only the ledger below moves.

## Approval

**Decision: approved, with the fix list's recommendations.** The run lead made this call on the owner's
behalf, under the owner's ruling for the 2026-12-09 addon-polish run (Ka0sAddonsCommonTasks
`docs/2026-12-09-ADDON_POLISH/`) that each addon's test-and-sim fix list is executed with the run lead
approving. Recorded 2026-12-09, before any addon code changed. The owner reviews this bundle and the
smoke rows before merge, and can reverse any call below.

The fix list asks one open question, TS-14 (the recipe card's invented thresholds). **Answer: not
taken, as recommended.** The values say they are invented, and a player sees Bronze Tube's real
thresholds only on a character with Engineering.

## Approved rows

TS-1, TS-2 (P1); TS-3, TS-4, TS-5, TS-6, TS-7 (P2); TS-8, TS-9, TS-10, TS-11, TS-12, TS-13 (P3).

## Claude's calls

- **The baseline was red before any fix, and is fixed first.** `test_prose` failed on two lines of
  this bundle's own frozen files (`01_INVENTORY.md:223`, `03_FIX_LIST.md:222`, a British spelling). The
  kit's named exclusions (`tests/_kit/prose_lists.lua`, `SKIPPED_DIRS`) list the other frozen dated
  stores but not `docs/test-sim/`. The frozen files are not edited. Instead, `tests/prose_waivers.lua`
  names `docs/test-sim/` in `skipDirs`, the channel the kit gives a frozen store it cannot name itself;
  `.pkgmeta` ignores `docs` and no TOC loads it. The kit gap is recorded in the run's gaps file.
- **TS-1: an unknown reagent gets empty lists.** `TMODE.ReagentLists(itemID)` answers the six sample
  reagents' own lists. Any other id gets empty bands and no Used in rows. The tree sample holds only
  those six, so the empty case is a guard, not something test mode draws.
- **TS-5: the window is shown, not docked.** Test mode opens the shopping window at the player's
  `char.shopPoint`, or at its default place, never beside a merchant. Its strip carries the window's
  test text. Buy and Later are inert under test mode, and the list is never read from or written to
  `char.shopping`.
- **TS-6: the arrow is built only when `waypoint.arrow` is on.** With the arrow off, test mode does not
  build one, because the player has said they do not want it.
- **TS-7: the toast previews once per test-mode start.** The library's `Toast:Preview` draws the toast
  with the sample recipe. The marker form is the line prefix the tooltip uses, *Test mode: sample data*,
  read through the locale table.
- **TS-13: Elwynn Forest is uiMapID 1429 and Dun Morogh 1426,** the classic-era map ids. They cannot be
  checked offline, so LOC-1 reads them in game, with the English names as the fallback.
- **Commits.** This plan and the prose waiver first, then the fixes in this order: TS-1 with TS-13 (the
  same lists), TS-2, TS-3 with TS-4, TS-9 and TS-10 (the bar's data), TS-5, TS-6, TS-7, TS-8, TS-11,
  then TS-12 (docs). Every commit updates this ledger.

## Rows left for later

| ID | Why |
|---|---|
| TS-14 | Not taken, as recommended: the thresholds are labeled invented, and a player meets the real ones only with the profession. |

## Ledger

| ID | Fix | Status | Commit |
|---|---|---|---|
| — | Baseline: `docs/test-sim/` in the prose gate's `skipDirs` | done: the gate is green again | 6054db3 |
| TS-1 | Each reagent row's card lists that reagent's own sample lists | done: both new cases and the reworked reagent-card case were red with the fix reverted (Tin Bar's card listed Copper Veins; 3923 under 2770); the Used in case reads `RecipesForever.lua` itself; TEST-1 rewritten | 11fb29c |
| TS-13 | The reagent sample's zones through `Compat.MapName` | done: the case stubs `Compat.MapName` (red under the English literals, which never asked it); LOC-1 reads the three map ids in game | 11fb29c |
| TS-2 | Smoke LOC-1 rewritten to the tooltip sample's lines | done: LOC-1 checks the block's three lines; Results blank | 11fb29c |
| TS-3 | The bar sample follows `bar.order` | done: the order case was red under the fixed default order; the default-order case keeps its assertion under a new title | 5e6a171 |
| TS-4 | Herb overflows its flyout; a grayed Always show mat at 0 | done: the flyout case was red (four Herbs at most, none at 0); Herb 34 to 45 in the totals case and TEST-1 | 5e6a171 |
| TS-9 | A four-digit Cloth total | done: the count case was red (largest total 40); Cloth 40 to 1216 | 5e6a171 |
| TS-10 | An uncommon Enchant mat | done: folded into TS-4's case, as planned; the quality edge is read in game (TEST-1) | 5e6a171 |
| TS-5 | The shopping window in test mode | done: the case was red (the window never opened); TEST-2 added | 2a60c2b |
| TS-6 | The waypoint arrow's sample under a strip | done: the case was red (`SampleShown()` false); the strip is the host's on `arrow:Frame()`, the library gap already in the run's gaps file; TEST-3 added | 8c8b6ac |
| TS-7 | The *Ready to craft* toast's preview | done: the case was red (`toast:Current()` nil); the preview rides the tracker's `TEST_MODE_CHANGED` subscriber rather than core/TradeCraft.lua, beside the tracker's own sample; TEST-1 updated | 4e87f15 |
| TS-8 | Gathered and crafted tooltip samples | done: the case was red (no sample block for 2770); the fix list's "hovering the bar's Ore and Bar slots" does not hold (the slots carry no block, by design), so TEST-1 reads the blocks on a bag item or a link | 0d9fa29 |
| TS-11 | A case for *Reset all settings* ending test mode | done, and more than planned: the case was expected to pass on first run but was **red**: the composed *Test mode* row carries no `default`, which LibKa0s-Schema-1.0 reads as no restore, so the reset never reached it. 02_COVERAGE.md's "Compliant in code" was wrong. Fixed in `settings/General.lua` with `default = false` (options-ui-§15); the composer gap is in the run's gaps file; TEST-4 added | b170fab |
| TS-12 | Docs | done: README's test mode paragraph (the tooltip's marker is a line, the new surfaces), `docs/testing.md`'s rows, `docs/data-flow.md`'s test mode paragraph, `docs/test-sim/` registered in `docs/ARCHITECTURE.md`'s frozen-store list; `docs/test-cases.md` and the badge regenerated at every commit | this commit |
| G-11 | Gap triage follow-on to TS-11: drop the local `row.default = false` patch | done at the LibKa0s v1.130.0 re-vendor: OptionsComposeMaster 2 declares the default on the composed *Test mode* row, so `settings/General.lua` no longer patches it; TS-11's case (*Reset all settings ends it*) stays and stays green | cf60e27 |
| G-20 | Gap triage follow-on to TS-6: the arrow's sample marks itself | done at the LibKa0s v1.130.0 re-vendor: WaypointArrow 4's `sampleStrip` docks the strip while `ShowSample` is up and hides it on HideSample, Suspend and a real target; the host strip in `core/WaypointSetup.lua` and its STAND_DOWN hide are gone; TEST-3 owes its in-game read | 904cd13 |
| G-23 | Gap triage follow-on to the baseline row: the `docs/test-sim/` waiver | done at the LibKa0s v1.130.0 re-vendor: kit 73's `SKIPPED_DIRS` names `docs/test-sim/`, `docs/settings-rework/` and `docs/seed-research/` (documentation-§3 names the stores since v2.129.0), so `tests/prose_waivers.lua` lost its waiver and `docs/ARCHITECTURE.md` cites documentation-§3's own list; standards re-vendor to v2.129.0 confirmed the wording | da54d6e |
