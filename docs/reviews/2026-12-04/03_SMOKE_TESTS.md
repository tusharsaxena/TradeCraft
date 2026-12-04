# In-client smoke checks: Ka0s TradeCraft review, 2026-12-04

Run these in WoW Forever after the changes in `02_PROPOSED_CHANGES.md` land. The headless battery
already ran in the review's measurement step. After the changes, re-run it once as pre-flight:
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `ka0s-bounded luacheck .` (0/0).

## Pre-flight

- Client: WoW Forever, `## Interface: 16001`. Install TradeCraft alone first, then with ForeverDB
  (+ ForeverDB_Full), Auctionator and SkillUpForever for the coexistence rows.
- `/console scriptErrors 1`. Open the debug console with `/tc debug on`.
- Character: Mining and Blacksmithing, with Smelt Copper and Rough Copper Dagger-class recipes
  learned, a few Copper Bars and some Copper Ore in the bags, and one recipe whose crafted reagent's
  maker is **not** learned (e.g. an Engineering part bought from the AH as the only way to obtain it).

## C-1: tracker toast and footer with partial direct crafts (F-001)

- **Setup:** 2 Copper Bars, 6 Copper Ore, enough of the other reagent for 3 crafts of a recipe needing
  2 bars each. Smelt Copper is known. `tracker.toast` is on.
- **Steps:** 1. Open Blacksmithing and select the recipe. 2. In the docked tree, set the stepper to 3
  and click "Track ×3". 3. Read the tree footer. 4. Watch the screen.
- **Expected:** the footer reads "Craft now: 1 · after sub-crafts: +2". Within about 0.2 s of tracking,
  a "Ready to craft: <recipe> ×3" toast shows and the tracker header reads "· ready".
- **Pass/Fail:** pass if both the footer gain and the toast appear. Fail if the footer reads "+0" or
  no toast shows.

## C-2: footer agrees with the shopping list for an unlearned maker (F-002)

- **Setup:** ForeverDB loaded (open any tree once). Pick a recipe whose crafted reagent's maker you
  have not learned and whose maker uses a vendor mat.
- **Steps:** 1. Open its Mats tree and read the footer's "To buy". 2. Click "+ Shopping list".
- **Expected:** the footer's "To buy" leaves out the unlearned maker's vendor mats, and the click's
  chat line agrees with it (both nothing, or the same count).
- **Pass/Fail:** pass if the two agree.

## C-3: shopping add in combat (F-003)

- **Steps:** 1. Attack a training dummy. 2. While in combat, click "+ Shopping list" on a recipe with
  a vendor mat. 3. Leave combat. 4. Type `/tc shop`.
- **Expected:** during combat, one chat line "Adding to the shopping list waits until combat ends."
  After combat, the item is on the list.
- **Pass/Fail:** pass if the item is listed after combat with no second click.

## C-4: flyout layering and outside-click dismissal (F-004)

- **Setup:** `/tc set bar.flyout click`, mats bar on, bar layout.
- **Steps:** 1. Click a category: the flyout opens. 2. Click on the empty world (or on another
  window). 3. Reopen it and click one of its own slots with Alt held. 4. Open a MEDIUM-strata window
  of another addon over the bar's area, then open the flyout.
- **Expected:** step 2 closes the flyout. Step 3 hides that mat and the flyout stays open (an inside
  press). In step 4 the flyout draws over the other addon's window.
- **Pass/Fail:** pass if all three hold. Then `/tc disable`: `/etrace` shows no `GLOBAL_MOUSE_DOWN`
  delivered to TradeCraft.

## C-5: tooltip settings wording (F-005)

- **Steps:** open Settings → AddOns → Ka0s TradeCraft → Tooltips and hover both rows. Then hover a
  mat holding Shift.
- **Expected:** the row text describes the block (source, used-in, held) and Shift's list of sources,
  which is what the tooltip shows.

## C-6: tracker lock mark after a profile switch (F-006)

- **Setup:** something tracked. Profile A has the tracker locked, profile B unlocked.
- **Steps:** switch A → B in Settings → Profiles.
- **Expected:** the tracker header's mark flips to the unlock icon at once, and the header drags.

## Regression suite

- `/reload` cleanly. Log in fresh with no SavedVariables: defaults populate and the first-run skin
  picker shows once.
- `ADDON_LOADED` → `PLAYER_LOGIN` → `PLAYER_ENTERING_WORLD` with no Lua error.
- Open Professions: pips, chip, badges, docked tree and buttons all draw. Run a bag-update storm in
  combat (loot several mobs): no error, and the bar and pips update after.
- `/tc disable` then `/tc enable`: every surface goes down and comes back (test_disabled's in-client
  half).
- Toggle test mode (`/tc test`), then enter combat: test mode ends, and the tree window it opened
  closes.
- **Cross-addon (in-client half of the clean source census):** with several roster addons loaded,
  type `/tc` and `/tradecraft` and confirm each reaches TradeCraft. Open Settings → AddOns and
  confirm Ka0s TradeCraft appears once and each of its pages (General, the five feature pages, Profiles) once.

## Performance spot-check (C-1, C-4 only)

C-1 adds a simulation for tracked recipes and the tree root only. Run `/tc perf` with the two-arm
protocol (clean arm, then the suspend arm, no `/reload` between), with two recipes tracked and the
Professions window open. Read the `tracker` and `tree` bucket figures, not the frame-time delta.
Record the capture with `/dev-copilot:wow-perf-analysis` into `docs/perf-analysis/<stamp>/`.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-1 | | | |
| C-2 | | | |
| C-3 | | | |
| C-4 | | | |
| C-5 | | | |
| C-6 | | | |
| Regression | | | |
