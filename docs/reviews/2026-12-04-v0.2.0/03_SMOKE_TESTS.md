# In-client smoke tests: v0.2.0 review fixes, 2026-12-04

This checklist covers what only the WoW Forever client can show. The headless suites ran in
`01_FINDINGS.md`'s measurement block. After the changes land, re-run them once:
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and
`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0).

This list is **in addition to** the whole v0.2.0 block of `docs/smoke-tests.md` (TREE, MATS, NAV, CARD,
BAR, SHOP, TEST). That block's sign-off row (`docs/smoke-tests.md:624`) says no client run has been
recorded yet.

## Pre-flight

- WoW Forever, Interface 16001, with the addon at the branch tip plus the changes below.
- Enable script errors: `/console scriptErrors 1`.
- Use one character with a profession. Have Auctionator and ForeverDB installed for CARD-6.
- For C-1's first-run case, start from a fresh profile: in Settings, AddOns, Ka0s TradeCraft, Profiles,
  create a new profile so `skin.pickerSeen` is unset.

## Per-change tests

### C-1: Test mode's sample window does not change whether the tree opens with Professions

- **Setup:** `tree.dock` is on. The Recipe tree is closed and the Professions window is closed.
- **Steps:**
  1. Type `/tc test`. The sample Recipe tree floats under its amber strip.
  2. Press **Escape**.
  3. Type `/tc test` again to turn test mode off.
  4. Open a profession.
  5. Close the profession. Type `/tc test`, click the sample tree's **close mark (X)**, then type
     `/tc test` again. Open the profession.
  6. Fresh profile: on the first-run skin picker, click the sample tree's close mark, then Apply in the
     picker. Open a profession.
  7. Fresh profile again: with the picker up, press **Escape** once. Open a profession.
- **Expected:**
  - Steps 4, 5 and 6: the Recipe tree comes up docked beside the Professions window.
  - Step 7: the same. Note in the sign-off whether the picker and the tree both closed on the one
    Escape.
  - No Lua error.
- **Pass/Fail:** pass if the tree docks after every step above. Fail if any step leaves it closed.

### C-3: The disabled addon's tooltip hook stays quiet

- **Setup:** an enabled addon, the mats bar visible, items in your bags.
- **Steps:**
  1. Hover a mats-bar slot. You see the item tooltip with the shopping need and click hints at the end.
  2. Type `/tc disable`.
  3. Hover five bag items, then a chat item link.
  4. Type `/tc enable` and hover a mats-bar slot again.
- **Expected:**
  - Step 3: the tooltips show no TradeCraft lines and no stray click hints.
  - Step 4: the slot tooltip comes back with its extras.
  - No errors.
- **Pass/Fail:** pass if steps 3 and 4 both hold.

### C-6: The slot count still draws over the icon edge

- **Setup:** the mats bar with counts on.
- **Steps:** switch the skin between Ka0s Default and one other (`/tc skin`). Look at a slot's count and
  label.
- **Expected:** the count's outline is never cut by the black icon edge, in either skin.
- **Pass/Fail:** pass if it is never cut.

### C-7: Renames are behavior-free

- **Steps:**
  1. Open a profession. The tree docks.
  2. `/reload`.
  3. Open the profession again.
  4. Type `/tc probe`.
- **Expected:**
  - After the reload, the tree docks again.
  - The probe output in the debug console reads `tree attached=true`.
- **Pass/Fail:** pass if the tree docks after the reload and the probe reads `tree attached=true`.

### C-8: A locked floating tree stays put

- **Steps:**
  1. Float the Recipe tree and drag it somewhere distinctive.
  2. Click the lock mark.
  3. Try to drag the title bar.
  4. `/reload`.
  5. Type `/tc show`.
- **Expected:** the window does not move in step 3, and after step 5 it opens where step 1 left it.
- **Pass/Fail:** pass if both hold.

### C-2 and C-4: none in client

C-2 is a release-record run and C-4 adds offline scenarios. Both are checked headless.

### Upstream (F-009, F-010), after their re-vendor

- **Steps:** hover the dock mark docked, floating with Professions open, and floating with Professions
  closed. Hover a tree row, a mats-bar slot and a reagent badge.
- **Expected:**
  - The dock mark reads "Undock", then "Dock beside the Professions window", then "Docks beside the
    Professions window when it opens".
  - The tooltips are placed exactly as before the re-vendor.
- **Pass/Fail:** pass if all three dock-mark texts are right and the tooltips are placed as before.

## Regression suite

- `/reload` cleanly. Log out and in: no errors through ADDON_LOADED, PLAYER_LOGIN and
  PLAYER_ENTERING_WORLD.
- Docked tree:
  - Close Professions and reopen it (TREE-13).
  - Press Escape with both windows open (TREE-21). The tree comes back next time.
- Recipe card: drag to float, dock with the mark, and swap to the Mats tree and back (NAV-1..5).
  Right-click a row, then use Show in Professions on a known recipe and craft it (NAV-6). Watch for
  "Interface action failed because of an AddOn".
- Combat: enter combat with both trees and the mats bar up. Hover slots and rows (item tooltips
  allowed). Test mode ends (COMBAT-1). No red taint text.
- Profile switch: switch profiles and back. The lock and the docked state follow the profile.
- Settings: open the Recipe tree page and toggle every row once. `tree.open` has no control on the page.

## Performance spot-checks

These apply only once C-3 and C-4 land.
- **Offline (headless, already in C-4):** compare `matsTreeBuild` and `treeBuild4Auction` with their Off
  arms within one run.
- **In client:** `/tc perf`, using the standard's two-arm protocol (clean arm first, suspend as the
  second arm, no `/reload` between arms). Hold the Mats tree open on a common mat and loot a few items.
  Read the `tree` and `tooltip` **bucket figures**, not the frame-time delta. Record the capture as a
  frozen `docs/perf-analysis/<YYYYMMDD-HHMMSS>/` bundle through `/dev-copilot:wow-perf-analysis`.

## Cross-addon (in-client half)

The source-level cross-addon pass was skipped in this review because no siblings were on disk. In a
session with several roster addons loaded:
- Type each roster addon's root (`/tc` and `/tradecraft` here). Confirm each reaches its own addon.
- In Settings, AddOns, confirm each addon appears exactly once, and each multi-page addon's pages appear
  once each.

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| C-1 | | | |
| C-2 | n/a (headless) | | release record at the tip, vendor sync not skipped |
| C-3 | | | |
| C-4 | n/a (headless) | | |
| C-5 | n/a (comment) | | |
| C-6 | | | |
| C-7 | | | |
| C-8 | | | |
| F-009 / F-010 (after re-vendor) | | | |
| v0.2.0 smoke block (`docs/smoke-tests.md`) | | | owner's pre-merge run |
