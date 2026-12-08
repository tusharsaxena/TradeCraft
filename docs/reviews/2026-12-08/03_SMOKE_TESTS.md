# Smoke tests: principal review, 2026-12-08

These are the in-client checks for the changes in `02_PROPOSED_CHANGES.md`. The headless suites ran in `01_FINDINGS.md`'s measurement block. Re-run them once after the changes land:
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0).

## Pre-flight

- Client: WoW Forever, TOC `## Interface: 16001`. TradeCraft is Forever-only.
- Addons: TradeCraft, ForeverDB (C-1, C-2) and Ka0s Loot History or Syndicator (C-3, C-4). Auctionator is optional (C-1's auction line).
- Character: one with a crafting profession (Blacksmithing or Engineering) and at least one learned recipe with a crafted sub-reagent that is itself crafted, three levels deep (C-2). Some gold. A bank holding one listed reagent (C-4).
- `/console scriptErrors 1` and `/reload` before starting. Keep `/tc debug on` open for the [List], [Shop] and [Diag] lines.

## C-1: the row profit is memoized

- **Setup:** ForeverDB installed. Professions window open on a profession with 20 or more recipe rows on screen. Select any recipe once, which loads ForeverDB.
- **Steps:**
  1. Run `/tc perf` and follow its two-arm capture protocol (clean arm first, suspend second arm, no `/reload` between arms). During each arm, scroll the recipe list top to bottom three times and move a stack of a reagent between bags twice.
  2. Record the capture with `/dev-copilot:wow-perf-analysis`, which makes a frozen `docs/perf-analysis/<YYYYMMDD-HHMMSS>/` bundle.
  3. Compare the `rows` bucket figures with the last capture before the change, if one exists for a comparable session.
- **Expected:** the `rows` bucket's per-call time drops after the change. Read the bucket figures, not the frame-time delta. The rows still show the same profit numbers as before.
- **Pass / Fail:** pass if the profit column is unchanged, row by row, against a screenshot taken before the change, and the `rows` bucket per call is lower within the capture's spread. Fail on any changed number or a Lua error.

## C-2: the shopping list ignores Sub-recipe depth

- **Setup:** a merchant that sells the deepest reagent's vendor mat, and a learned three-level recipe chain. Settings → Recipe tree → *Sub-recipe depth* = 1.
- **Steps:**
  1. Open the recipe in the Recipe tree and click `+ Shopping list`.
  2. Read the chat line and the shopping window's rows.
  3. Set *Sub-recipe depth* to 4, then `/tc shop` → Clear, and add the same recipe again.
- **Expected:** both adds list the same vendor mats with the same counts. The depth-1 add no longer prints "Nothing to buy from a vendor for …" when deeper vendor mats exist.
- **Pass / Fail:** pass if the rows are identical at depth 1 and depth 4.

## C-3: diagnostics change nothing

- **Setup:** one shopping entry listed. Then buy or withdraw enough that the bags cover it, but do not wait for or trigger a bag update (run the next step at once after the item lands).
- **Steps:**
  1. With the shopping window open, type `/tc diagnostics`.
  2. Read the shopping window, then type `/tc shop`.
- **Expected:** the report's `shopping items=` line counts the stored entries. The window's rows do not change because of the report. They change only on the next bag update, together with the window's refresh.
- **Pass / Fail:** pass if the report adds no `[Shop]` or `[Holdings]` timer or registration line in the debug console and the window is consistent.

## C-4: − hides rather than deletes when the bank covers the rest

- **Setup:** Loot History or Syndicator active, *Count the bank and alts* on. One listed reagent, need 6, with 2 in the bags and 3 in the bank (so 1 left to buy).
- **Steps:**
  1. In the shopping window, click − once on that row (need 5: bags 2 + bank 3 cover it).
  2. Settings → Shopping and tracker → turn *Count the bank and alts* off.
  3. `/tc shop`.
- **Expected:** after step 1 the row disappears from the window. After steps 2 and 3 it shows again with 3 to buy (need 5 less the 2 in the bags).
- **Pass / Fail:** pass if the row comes back in step 3. Fail if it is gone for good.

## C-5: dragging the card list scroll bar

- **Setup:** Recipe tree open on an item with more Sources rows than fit (a common herb). The card pane is shown.
- **Steps:** press and hold on the scroll bar thumb for 5 seconds without moving the mouse, then drag it top to bottom and release.
- **Expected:** the list follows the pointer, there is no Lua error, and it stops following on release. Holding still causes no visible stutter.
- **Pass / Fail:** pass if scrolling works and releasing the button stops it, including a release outside the bar.

## C-6: row hooks with a second hooker

- **Setup:** only if a second addon that hooks Professions recipe rows is available. Otherwise mark this row *not run*.
- **Steps:** scroll the recipe list up and down ten times, then hover one row.
- **Expected:** one TradeCraft tooltip, laid out once. `/tc probe` shows a small, bounded rehook count.
- **Pass / Fail:** pass if the rehook count stays under the cap and the tooltip opens once.

## C-7: perf brackets

- **Setup:** none beyond pre-flight.
- **Steps:** with capture off, open the Professions window, scroll the list, select three recipes and open the Recipe tree.
- **Expected:** no Lua error. The `rows`, `badges` and `tree` buckets still appear in the next `/tc perf` capture report.
- **Pass / Fail:** pass if all three buckets report.

## Cross-addon (in-client half)

- Load several roster addons together (at least TradeCraft, Loot History and one Retail+Forever addon such as AbsorbTracker). Type each addon's root slash command (`/tc`, `/tradecraft`, then each sibling's) and confirm it reaches its own addon. Open Settings → AddOns and confirm each addon appears exactly once, and each multi-page addon's pages appear once each.

## Regression suite

- `/reload` cleanly, with no Lua error.
- Login → first-time defaults populate on a fresh character (`/tc list` prints the schema).
- ADDON_LOADED → PLAYER_LOGIN → PLAYER_ENTERING_WORLD with no errors in the debug console's [Init] summary.
- Combat enter and leave with the mats bar, the tracker and the Recipe tree all visible. Test mode ends on combat.
- `/tc disable` then `/tc enable`: everything comes down and back. `/tc config` still opens while disabled.
- Profile switch (Settings → Profiles): the bar, the tree and the tracker re-read the new profile.
- Settings panel: open each page and toggle every option at least once.

## Performance spot-check

- C-1's capture above is the performance evidence. Record it as a frozen `docs/perf-analysis/` bundle and cite its `rows` bucket figures in `05_FINAL_SUMMARY.md`.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-1 | | | |
| C-2 | | | |
| C-3 | | | |
| C-4 | | | |
| C-5 | | | |
| C-6 | | | |
| C-7 | | | |
| Cross-addon | | | |
| Regression | | | |
