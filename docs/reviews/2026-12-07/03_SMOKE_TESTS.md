# In-client smoke tests: 2026-12-07 review

**Before you start:** confirm `KA0S_KIT_CLIENT=forever lua tests/run.lua` reports 0 failed and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` reports 0/0. Everything headless already ran in 01's measurement block. This file covers only what needs the client.

## Setup

- Client: WoW Forever (`## Interface: 16001`).
- Character: one with a profession that has vendor reagents, such as Blacksmithing with Coal or Flux.
- Installed: Ka0s Loot History.
- A second run: Syndicator **instead of** Loot History, for C-4.
- Before testing: `/console scriptErrors 1`, then `/reload`.
- After each section: `/tc` and confirm no Lua error.

## C-1: Only the bags take a shopping entry off

1. **Setup:** *Count the bank and alts* is on. Put 3 Coal in the bank and keep 2 in the bags. Pick a recipe needing 6 Coal at qty 1 and press **+ Shopping list**.
2. **Expected after the add:** the shopping window lists Coal with Need **1**.
3. **Steps:** open the bank and withdraw all 3 Coal (the bags now hold 5).
4. **Expected after the withdraw:** wait 1 s. Coal is **still listed with Need 1**.
5. **Steps:** turn *Count the bank and alts* off, then on again (Recipe list page).
6. **Expected after the toggle:** with the setting on, Coal still shows Need 1. Nothing is ever removed by the toggle.
7. **Steps:** buy 1 Coal.
8. **Expected after the buy:** Coal leaves the list.
9. **Pass:** every expected line holds. **Fail:** Coal disappears at step 3 or step 5.

## C-2: The gate is green

There is nothing in-client to check. It is covered by the headless check above.

## C-3: Holdings stands down

1. **Setup:** Loot History installed. Run `/tc disable`.
2. **Steps:** loot an item, and move a stack between bags.
3. **Steps:** run `/etrace` filtered on `Ka0s_TradeCraft_HoldingsChanged`, or `/tc debug` with the console open.
4. **Expected:** no `HoldingsChanged` message and no TradeCraft debug line while disabled.
5. **Steps:** run `/tc enable`, then move a stack again.
6. **Expected:** the recipe-list hint updates within about 0.5 s.
7. **Pass/Fail:** pass only if nothing fires while disabled and the hint follows the bags after enable.

## C-4: A data addon that becomes ready late is hooked

1. **Setup:** Syndicator installed, Loot History **disabled**. Log in.
2. **Steps:** open a profession, open the bank, and deposit a listed reagent.
3. **Steps:** close the bank. Then log an alt and come back, so Syndicator updates its caches.
4. **Expected:** the recipe-list hint `<icons>×N` and the tree chip follow every change within about 0.5 s, with no `/reload` needed.
5. **Pass/Fail:** fail if any count stays stale until the next bag change.

## C-5 and C-8: Tooltip and chip look unchanged

1. **Steps:** hover a recipe row with a pip.
2. **Expected:** the same title, reagent lines, skill bar, profit lines and `With …` line as before. The width is the same, with no clipped text.
3. **Steps:** open the Recipe tree on a recipe short in the bags with some in the bank.
4. **Expected:** the chip `<bank icon> N` is in the `tc.elsewhere` color, and the same color as the tooltip's reagent prefix.
5. **Pass/Fail:** pass if the look matches the 5d sign-off screenshots.

## C-6: No timer from opening professions while disabled

1. **Setup:** run `/tc disable`.
2. **Steps:** open and close the Professions window three times.
3. **Expected:** no side button, no tree and no Lua error.
4. **Steps:** run `/tc enable`, then open professions.
5. **Expected:** the side button appears in its slot.
6. **Pass/Fail:** pass if every expected line holds.

## C-9: The separator reads the same

1. **Steps:** hover a row whose reagent sits in both the bank and an alt.
2. **Expected:** the prefix reads `<bank> 6 · <alts> 10 · ` followed by held/needed, the same as before.
3. **Pass/Fail:** pass if the text is identical.

## C-10: The setting names its source

1. **Steps:** hover *Count the bank and alts* with Loot History installed, then with only Syndicator, then with neither.
2. **Expected:** the tooltip names Loot History, then Syndicator, then recommends Loot History (with the row grayed).
3. **Pass/Fail:** pass if all three lines read correctly.

## C-11: Offline perf scenario

There is nothing in-client to check. If an in-client number is wanted, run `/tc perf` using the standard's two-arm protocol. Scroll a 200-recipe profession list with Loot History installed, read the `rows` bucket, and record the bundle under `docs/perf-analysis/` via `/dev-copilot:wow-perf-analysis`.

## C-12: Doc only

There is nothing in-client to check.

## Cross-addon

1. **Steps:** with several roster addons loaded, type `/tc` and `/tradecraft`.
2. **Expected:** both reach TradeCraft.
3. **Steps:** open Settings, then AddOns.
4. **Expected:** Ka0s TradeCraft and each of its pages appear exactly once.

## Regression

- `/reload` is clean, and login runs with no error.
- The first-run skin picker shows on a fresh profile.
- Open a profession: the docked tree appears. Close it, then reopen professions: it stays closed (5d). Press the side button: the tree opens.
- Start and end combat with the tree, the bar and the tracker visible. Test mode ends on combat.
- Switch profile to one with the addon disabled: everything goes down. Switch back: everything comes back.
- Toggle every Recipe list and Shopping page option once.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-1 | | | |
| C-2 | | | |
| C-3 | | | |
| C-4 | | | |
| C-5 | | | |
| C-6 | | | |
| C-8 | | | |
| C-9 | | | |
| C-10 | | | |
| C-11 | | | |
| C-12 | | | |
| Cross-addon | | | |
| Regression | | | |
