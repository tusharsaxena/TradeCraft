# Rich toast + AH Shift-click Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Shift-click sends an item to the open AH's search box; the Ready-to-craft toast shows variant A and opens the recipe on click.

**Architecture:** Compat gains the AH reads/writes; `NS.TreeNav.LinkItem` routes AH-first; the toast leaves `modules/Tracker.lua` for `modules/TrackerToast.lua` (`NS.TrackerToast`), which builds the card and wires click/hover.

**Tech Stack:** Lua 5.1 (WoW Forever), LibKa0s-Toast-1.0, the vendored headless kit.

**Spec:** `docs/superpowers/specs/2026-12-18-toast-ah-search-design.md`

## Global Constraints

- Green gate per commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), the same with `--jobs auto`, `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `python3 tools/seeds/test_matcats.py`.
- Never edit `libs/` or `tests/_kit/`. New user-facing strings go through `locales/enUS.lua`.
- Commit subjects start with the task id (`TA-1: ...`).

## Review Focus

- AH open with Auctionator's tab on top (no Blizzard search box visible): must not print "Open the chat box"; falls to InsertLink.
- Item not cached at Shift-click: the "still loading" line, no search with a nil name.
- Toast click in combat: the existing "Show in Professions waits until combat ends." line, toast stays.
- Toast click on a recipe not known (`NS.Known:IsKnown` false): one line saying so, toast closes.
- Test-mode preview: click never calls OpenRecipe.

---

### Task TA-1: AH search through LinkItem

**Files:** Modify `core/Compat.lua` (after `Compat.InsertLink`), `modules/TreeNav.lua:79-91`, `locales/enUS.lua`. Test: `tests/test_ah_search.lua` (new; add to the runner's list if the runner lists suites).

**Produces:** `Compat.AuctionHouseOpen() -> boolean`; `Compat.AuctionSearch(name) -> boolean` (modern SearchBar first, then legacy BrowseName; true when text was set).

- [ ] Tests: with a mocked shown `AuctionHouseFrame.SearchBar.SearchBox` (+ `StartSearch` spy), `TN.LinkItem(itemID)` sets the box's text to the item name, calls StartSearch, returns true, does not call InsertLink. Legacy: shown `BrowseName` + `AuctionFrameBrowse_Search` spy. AH open, no visible box: InsertLink called; no chat-box print. AH closed: InsertLink as today. Uncached item with AH open: loading line, no SetText.
- [ ] Implement; run gate; commit `TA-1: Shift-click puts the item in the open auction house's search box`.

### Task TA-2: Shift-click on tracker mat rows and shopping rows

**Files:** `modules/TrackerRows.lua` (NewLeaf: EnableMouse, OnMouseUp with a click callback), `modules/Tracker.lua` (newLeaf passes a callback reading `lineInfo[row].itemID`), `modules/ShoppingWindow.lua:270` (row OnMouseUp, Shift + LeftButton → `NS.TreeNav.LinkItem(itemID)`). Test: `tests/test_tracker.lua`, `tests/test_shopping*.lua`.

- [ ] Tests: a Shift left-up on a tracker leaf row calls `NS.TreeNav.LinkItem` with that row's itemID; a plain click does nothing. Same for a shopping row.
- [ ] Implement; gate; commit `TA-2: Shift-click on the tracker's and shopping list's rows`.

### Task TA-3: The rich toast (variant A) and its click

**Files:** Create `modules/TrackerToast.lua` (TOC after `modules\Tracker.lua`? no: before it, Tracker uses it); move `TR.ToastText`, `buildToast`, the toast instance out of `modules/Tracker.lua`, keep `TR:ToastObject()` and `TR.ToastText` as thin forwards. `locales/enUS.lua`, `core/Constants.lua` (C.TRACKER.TOAST_W = 360, TOAST_ICON = 40).

**Produces:** `NS.TrackerToast.Model(payload) -> { icon, name, quality r,g,b, qty, profession, skill, diffToken, diffWord, chanceText, hint }`; `NS.TrackerToast.Click(payload)`.

- [ ] Tests (`tests/test_tracker_toast.lua`): Model for an orange recipe at chance 1 → "100% skill-up"; gray → "no skill-up"; no skill read → diff fields nil; profession name from GetProfessionInfoByRecipeID; hint in combat. Click → ShowInProfessions(recipeID) then Remove(recipeID); click on test payload → no OpenRecipe; unknown recipe → line, closes. Existing test-mode preview test still passes (its marker now leads the eyebrow line).
- [ ] Implement; gate; commit `TA-3: a richer Ready to craft toast that opens the recipe`.

### Task TA-4: Docs and smoke rows

**Files:** `docs/smoke-tests.md` (## Tracker, ## Shopping list rows: SM-TA-1..n, blank Results), `docs/ARCHITECTURE.md` module map (TrackerToast), `README.md` usage line if it names the toast or Shift-click, `CHANGELOG.md` Unreleased.

- [ ] Write; gate; commit `TA-4: docs and smoke rows for the toast and AH Shift-click`.
