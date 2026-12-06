# TradeCraft Recipe Tree round 5 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix the owner's round 4 in-game findings: a host-matched side button, a working recipe row tooltip, a movable shopping list that its button opens, a tracker mark, quantity controls in both lists, and a tracker close that survives a reload.

**Architecture:** Each finding lands in the module that already owns it (TreeReopen, RecipeList, ShoppingWindow / Shopping, Tracker / TrackerRows, RecipeTree's title marks). No new module. Two new pieces of stored state (`char.trackerOpen` row, raw `char.shopPoint`) and one accepted deviation (the side button's host art).

**Tech Stack:** Lua 5.1 WoW addon on Ace3 + LibKa0s v1.127.0; headless harness `tests/run.lua` (Forever kit profile); luacheck.

**Spec:** `docs/superpowers/specs/2026-12-06-tradecraft-recipe-tree-round5-design.md`

## Global Constraints

- Gate before every commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0).
- Files are CRLF (`.gitattributes`); the eol test fails on LF or `\r\r\n`.
- Never edit `libs/` code or `tests/_kit/`; the only `libs/` change is copying the three icon files the declaration adds, byte-identical from the LibKa0s v1.127.0 tag.
- No field written to ProfessionsFrame, a Blizzard row or another addon's tab.
- Every new display string goes through `locales/enUS.lua` and uses only glyph-safe characters (the glyphs test).
- Side button icon: `Interface\Icons\Ability_Repair`. Side button template: `LargeSideTabButtonTemplate`.
- Never bump the version; no commit/merge/push without the owner's word (the owner already asked for commit + merge + finalize at the end of each round).
- After each task: `docs/test-cases.md` regenerated (`KA0S_KIT_CLIENT=forever lua tests/run.lua --list > docs/test-cases.md`) and the README Tests badge equal to its Total.

## Review Focus

- A Blizzard row reused after the client re-set its OnEnter: the tooltip still shows, and once only (not stacked hooks) — Task 1.
- ForeverCore registering a profession tab after our button: neither overlaps (our button is the window's child, so ForeverCore stacks under it; our slot recheck runs after a show) — Task 2.
- The shopping list's `−` taking an item's need to what the bags hold or lower: the row leaves the list rather than showing 0 — Task 5.
- A tracker band's `−` at 1 craft: stays at 1 (only `×` removes) — Task 5.
- A saved `char.shopPoint` off screen after a resolution change: the window is clamped to the screen — Task 4.

---

### Task 1: Recipe row tooltip survives the client re-setting OnEnter

**Files:**
- Modify: `modules/RecipeList.lua` (decorate / paintRow hook logic, header comment)
- Modify: `modules/Probe.lua` or wherever `/tc probe` notes live (one note when a re-hook happened)
- Test: `tests/test_recipe_list.lua`

**Interfaces:**
- Produces: `RL.Rehooks()` → integer, how many re-hooks this session (read by the probe and the test).

- [ ] **Step 1: Write the failing test** `recipe list: the row tooltip survives the client re-setting the row's OnEnter, hooked once per script`: make a row, init it (decorate hooks), then `row:SetScript("OnEnter", function() end)` (the client's re-init), init the row again, fire OnEnter → `Tip.ShowLines` called exactly once; init a third time without a SetScript and fire OnEnter → called exactly once more (no stacked hook); `RL.Rehooks() == 1`.
- [ ] **Step 2: Run it, expect FAIL** (no tooltip after the SetScript).
- [ ] **Step 3: Implement.** In paintRow (every init), compare `row:GetScript("OnEnter")` with `d.hooked` (the value read right after our last HookScript); when it differs, HookScript OnEnter and OnLeave again, store the new `GetScript` value in `d.hooked`, and count a re-hook. Writes nothing to the row (state stays in `deco`). Add one `/tc probe` line: `Recipe row tooltip re-hooks: %d`.
- [ ] **Step 4: Run the suite, expect PASS** (the existing "no field written to row" test still passes).
- [ ] **Step 5: Commit** `fix(list): re-hook the recipe row tooltip when the client re-sets OnEnter`.

### Task 2: The side button joins the side-tab column in the host's own art

**Files:**
- Modify: `modules/TreeReopen.lua` (build, place, Update, paint; header)
- Modify: `core/Constants.lua` (`C.RECIPE_TREE`: drop `SIDE_ICONS`, add `SIDE_ICON = "Interface\\Icons\\Ability_Repair"`, `SIDE_TEMPLATE = "LargeSideTabButtonTemplate"`)
- Modify: `modules/RecipeTree.lua` (TreeReopen.Update also on the tree's show/hide so the checked state follows — it already calls Update there; check the click path)
- Modify: `tests/tree_env.lua` (a fake `LargeSideTabButtonTemplate`: `Icon` texture, `SetFillToInterior`, `SetChecked`/`GetChecked`; a switch to build without it)
- Modify: `docs/ARCHITECTURE.md` (Documented deviations row, from the spec's *Accepted deviation*), `docs/taint.md`
- Test: `tests/test_tree_reopen.lua`

**Interfaces:**
- Consumes: `Compat.EdgeColumn(pf, skip, maxSize)`, `TR.Slot(pf)` (round 4).
- Produces: `TR.Look()` → `"sidetab"` | `"ka0s"` (which look was built); `TR.Wanted()` now true while the addon stands up and the Professions window is on screen, whatever the tree's state.

- [ ] **Step 1: Write the failing tests**:
  - `tree reopen: built from LargeSideTabButtonTemplate as the Professions window's child, Ability_Repair filling it` — `tab:GetParent() == P.pf`, `TR.Look() == "sidetab"`, `tab.Icon.__texture == C.RECIPE_TREE.SIDE_ICON`, `SetFillToInterior(true)` called.
  - `tree reopen: stays while the tree is open, checked; a click toggles the tree` — open host: shown and checked; click → tree hides, still shown, unchecked; click → tree shows, checked.
  - `tree reopen: without the template it falls back to the Ka0s look` — template switch off: `TR.Look() == "ka0s"`, icon border painted, `Ability_Repair` on `art`.
  - `tree reopen: a tab another addon adds under ours after the show moves ours on the recheck, never under it` — after the show, add `P.tab(40, <our y>)` as a pf child, fire the recheck timer → our button's slot is the next free gap; a tab in the column that is our own is skipped (`Compat.EdgeColumn` skip).
  - Rewrite the round 4 tests that assumed "hidden while the tree shows" and the UIParent parent.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.** `CreateFrame("CheckButton", nil, pf, SIDE_TEMPLATE)` inside `pcall`; on failure build the round 4 Ka0s button (now also a child of pf). Set the icon through `tab.Icon` + `SetFillToInterior(true)` (fallback `SetSize` 32). The side-tab look takes no `NS.Skin` call and no SkinPaint (the deviation). Checked = `NS.RecipeTree.IsShown()`; the click: tree shown → `RT.Hide()` (writes `tree.open = false` as the close mark does), else the round 4 open path. Parented to pf, the strata/level follow the window, so drop the explicit `SetFrameStrata` for the side-tab look. Keep the round 4 slot logic and the one recheck timer; `RT.DockX()` must not count our own button as a side tab when the docked tree is placed — pass it in the skip set.
- [ ] **Step 4: Run the suite, expect PASS.**
- [ ] **Step 5: Add the deviation row** to `## Documented deviations` (Rule `skinning-§1` / `skinning-§9`), and the taint note (a child of ProfessionsFrame, no field written, no hook).
- [ ] **Step 6: Commit** `feat(tree): side button in the host's side-tab art, kept while the tree is open`.

### Task 3: The tracker's close survives a reload

**Files:**
- Modify: `defaults/Profile.lua` (`char.trackerOpen = true`)
- Modify: `settings/Pages.lua` (`M.bool("char.trackerOpen", ..., { page = "shop", group = L["Tracker"], skipRender = true, onChange = trackerChanged })`)
- Modify: `modules/Tracker.lua` (replace `hiddenByPlayer` with the row: `wanted()` reads it; `Toggle(on)` writes it through `NS.SetByPath`; `Add` writes true)
- Modify: `locales/enUS.lua`
- Test: `tests/test_tracker.lua`

**Interfaces:**
- Produces: `NS.GetSetting("char.trackerOpen")` boolean; `TR.Toggle(on)` unchanged signature.

- [ ] **Step 1: Write the failing tests**: `tracker: its close mark is remembered across a reload` (track a recipe, fire the close mark → `char.trackerOpen == false`; a fresh `setup()` with that store and a tracked recipe → `TR.IsShown() == false`); `tracker: a new Track or /tc track opens it again and remembers that` (→ true, shown). Test mode still shows the sample whatever the row says.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement** as listed; a per-character row, so a profile switch does not reach it (as `char.treeFolded`).
- [ ] **Step 4: Run the suite, expect PASS.**
- [ ] **Step 5: Commit** `fix(tracker): remember a closed tracker across reloads`.

### Task 4: The shopping list drags, remembers where, and its buttons open it

**Files:**
- Modify: `modules/ShoppingWindow.lua` (title-bar drag, `savePoint`/`applyPoint` mirroring Tracker's, `place()`, clamped to screen)
- Modify: `modules/ReagentBadges.lua:300` and `modules/TreeView.lua` (the `+ Shopping list` button) and `modules/TreeNav.lua:170` (the row menu's add): after `SHOP_ADD`, `NS.Shopping.Verb()`
- Test: `tests/test_shopping.lua`

**Interfaces:**
- Produces: `char.shopPoint` = `{ point, relativePoint, x, y }` against UIParent (raw char field, no row).

- [ ] **Step 1: Write the failing tests**:
  - `shopping window: its title bar drags it, never locked, and the drop is remembered per character` — fire drag start/stop on the title → `StartMoving` called, `char.shopPoint` written; no `shop.locked`/`tree.locked` read.
  - `shopping window: away from a vendor it opens at the remembered point; at a vendor beside the merchant` — with `char.shopPoint` set and no merchant: anchored to UIParent at that point; with the merchant open: `TOPLEFT` on MerchantFrame's `TOPRIGHT`.
  - `shopping window: a remembered point is clamped on screen` — `SetClampedToScreen(true)` on build.
  - `reagent badges: + Shopping list adds the recipe and opens the list`; the same for the Recipe tree's `+ Shopping list` (TreeView action) and the row menu's add.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.** Drag on `chrome.top` (or the chrome's title band, as Tracker wires it), `SetMovable(true)`, `SetClampedToScreen(true)`; `place()` → merchant open: beside it; else `applyPoint()` (center when none).
- [ ] **Step 4: Run the suite, expect PASS.**
- [ ] **Step 5: Commit** `feat(shop): a movable shopping list that its buttons open`.

### Task 5: Quantity controls on shopping rows and tracker bands, and the tracker mark

**Files:**
- Modify: `CLAUDE.md` (the `LibKa0s icons:` line gains `add, dash, task`, in sorted order)
- Add: `libs/LibKa0s/media/icons/add.tga`, `dash.tga`, `task.tga` (copied byte-identical from the v1.127.0 tag)
- Modify: `modules/Shopping.lua` (`SH:SetNeed(itemID, need)`)
- Modify: `modules/ShoppingWindow.lua` (row controls)
- Modify: `modules/TrackerRows.lua` / `modules/Tracker.lua` (band controls)
- Modify: `modules/RecipeTree.lua` (`extras()`: a `track` mark after `shop`, `art("task")`, glyph `L["T"]`, tip `L["Show or hide the tracker"]`, click `NS.Tracker.Toggle()`)
- Modify: `locales/enUS.lua`, `README.md` (icon credits unchanged: open-iconic already credited)
- Test: `tests/test_shopping.lua`, `tests/test_tracker.lua`, `tests/test_tree_chrome.lua`, `tests/test_vendor_sync.lua` passes unchanged

**Interfaces:**
- Produces: `SH:SetNeed(itemID: number, need: integer) -> boolean` (need ≤ 0 removes the entry; fires SHOP_CHANGED). Controls on each row/band: `row.minus`, `row.plus`, `row.remove` (and `band.minus`, `band.plus`, `band.remove`), shown only while the pointer is on the row/band.

- [ ] **Step 1: Write the failing tests**:
  - `shopping window: each row's − + × under the pointer change the need and remove` — bags hold 0, need 3: `+` → need 4 (`SH:List()` n 4); `−` → 3; `×` → gone. Controls hidden at rest, shown on the row's OnEnter, hidden on OnLeave. Bags hold 2, need 3: `−` → need 2 → the row leaves the list (Review Focus).
  - `tracker: each band's − + × change the crafts and remove` — `+` → qty 2; `−` → 1; `−` at 1 → stays 1; `×` → `TR:List()` empty. A click on a control does not fold the band.
  - `recipe tree: the track mark toggles the tracker` — present after `shop`, art `task`, tip text; click opens the tracker (and writes `char.trackerOpen = true`), click again closes it.
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement.** The three icons through `NS.Icon` with text fallbacks `L["-"]`, `L["+"]`, `L["x"]` when the art is missing; controls are small buttons right-aligned in the row/band, left of the need / count, each with a Ka0s tooltip (`Need one more`, `Need one fewer`, `Remove`, and the tracker's `One more craft`, `One craft fewer`, `Stop tracking`). Copy the icon files, update the declaration line (directly under the provenance line; nothing between them).
- [ ] **Step 4: Run the suite, expect PASS** (vendor sync green with the new declaration).
- [ ] **Step 5: Commit** `feat(lists): quantity controls on the shopping list and the tracker, and a tracker mark`.

### Task 7: The Recipe tree opens with every Professions window

**Files:**
- Modify: `modules/RecipeTree.lua` (the close mark, Escape, `/tc hide`, the button and the hide path stop writing `tree.open`; the host's show docks the tree while `tree.open` is on; header THE REMEMBERED OPEN STATE rewritten)
- Modify: `settings/Pages.lua` (`tree.open` drawn: drop `skipRender`; label `Open the Recipe tree with the Professions window`, tooltip says a close hides it until the window opens again)
- Modify: `modules/TreeReopen.lua` (its click no longer writes `tree.open`)
- Modify: `locales/enUS.lua`
- Test: `tests/test_recipe_tree.lua`, `tests/test_tree_reopen.lua`, `tests/test_settings*.lua` as they pin the old writes

**Interfaces:**
- Produces: `tree.open` is a preference only the settings page (and `/tc set`) writes.

- [ ] **Step 1: Write the failing tests**: `recipe tree: a closed tree comes back the next time the Professions window opens` (open host, close mark → hidden, `tree.open` still true; hide and show the host → shown); the same for Escape and `/tc hide`; `recipe tree: with Open with the Professions window off, the host's show leaves it closed and the button still opens it`; the row is drawn on the Recipe tree page. Rewrite the tests that pinned a close writing false (and the GetTime close tests whose subject goes away).
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement**: `setOpen` loses its callers outside the settings row; the docked host-show path reads `openWanted()` alone. Drop what only served the remembered close (`closedAt`, the host-hide time match) when nothing else reads it.
- [ ] **Step 4: Run the suite, expect PASS.**
- [ ] **Step 5: Commit** `feat(tree): open the Recipe tree with every Professions window`.

### Task 8: The pip's number in the recipe's difficulty color

**Files:**
- Modify: `modules/RecipeList.lua` (`showPip`: text token from the band, the state's fg when there is no band)
- Test: `tests/test_recipe_list.lua`

**Interfaces:**
- Consumes: `NS.RecipeCard.BandOf(skill, th) -> "orange"|"yellow"|"green"|"gray"`, `NS.RecipeCard.BAND_TOKEN`, `Compat.ProfessionSkill(recipeID)`, `Compat.RecipeSkillThresholds(recipeID)` (read at paint time; RecipeCard loads after RecipeList, so call through `NS.RecipeCard` at call time).
- Produces: `RL.PipToken(recipeID, e) -> string` (the text token the pip uses).

- [ ] **Step 1: Write the failing test** `recipe list: the pip's number takes the recipe's difficulty color, the state's color without one`: with thresholds `{ orange = 1, yellow = 210, green = 240, gray = 270 }` and skill 233 → `RL.PipToken(id, e) == "tc.diffYellow"` and the pip text painted in that token's color; skill 280 → `tc.diffGray`; thresholds nil → `tc.pipFull` for a full pip. A skin switch repaints it (the existing repaint path).
- [ ] **Step 2: Run, expect FAIL.**
- [ ] **Step 3: Implement** `RL.PipToken` and use it in `showPip`.
- [ ] **Step 4: Run the suite, expect PASS.**
- [ ] **Step 5: Commit** `feat(list): the mats pip in the recipe's difficulty color`.

### Task 6: Docs, smoke rows and the round's record

**Files:**
- Modify: `docs/ARCHITECTURE.md` (round 5 spec link; Documentation map unchanged unless a doc is added), `docs/data-flow.md`, `docs/module-map.md`, `docs/schema.md` (`char.trackerOpen` row; `char.shopPoint` raw field), `docs/smoke-tests.md` (TREE-26 rewritten for the host tab; ROWS-7 note; SHOP and TRACK rows for drag, open-on-add, controls, the mark and the remembered close; the owed-verification row), `docs/testing.md`, `docs/test-cases.md` (regenerated), `README.md` (usage + badge)
- Modify: this plan's checkboxes

- [ ] **Step 1:** Update each doc to what Tasks 1–5 built.
- [ ] **Step 2:** Regenerate `docs/test-cases.md`; set the README badge to its Total.
- [ ] **Step 3:** Run the gate, expect 0 failed and 0/0.
- [ ] **Step 4: Commit** `docs: round 5`.
