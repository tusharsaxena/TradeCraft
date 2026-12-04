# Ka0s TradeCraft v0.2.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan milestone by milestone. Steps use checkbox (`- [ ]`) syntax for tracking. Each milestone is one reviewable unit: implement, review, fix, then the ledger row.

**Goal:** Ship Ka0s TradeCraft v0.2.0, which makes every TradeCraft surface read as a Ka0s window and adds the missing recipe facts and the link between the two trees, as the owner asked after the first in-game look.

**Architecture:** The docked panel and the standalone window become one window, the **Recipe Tree** (`modules/RecipeTree.lua`). It is always parented to UIParent and has two placements: docked beside ProfessionsFrame, anchored to its edge and following its visibility through a follower frame of our own, or floating. A second window, the **Mats Tree** (`modules/MatsTree.lua`), holds the "used in" roots. Both trees and the shopping list share one chrome builder (`modules/TreeChrome.lua`), which uses the LibKa0s skin title bar, `HeaderButtons`, the list header band, `ListRow` washes and `Footer`. A pure card model (`modules/RecipeCard.lua` with `modules/Prices.lua`) feeds the Recipe Tree's right pane.

**Tech Stack:** Lua 5.1 (WoW Forever, Interface 16001), Ace3, LibKa0s v1.127.0 (vendored, never edited), the headless kit (`tests/_kit/`), luacheck, lizard.

**Spec:** `docs/superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md` (amends `docs/superpowers/specs/2026-12-04-tradecraft-design.md`; anything it does not change still applies). Mockup board: https://claude.ai/artifact/J6zKhUZJ5oRub51Fd8PFXH. The v0.1.0 plan `docs/superpowers/plans/2026-12-04-tradecraft.md` holds the house decisions this plan builds on.

**Owner answers relayed with this run (2026-12-04):** the classification fix ships in v0.2.0, not as v0.1.1. Unlimited vendors stay above drops. The UX board picks are 1A, with the recommendations for the rest. Auctionator pricing is approved. The owner's answer "0.2.0" is the explicit instruction to release v0.2.0 (CLAUDE.md's "explicit instruction" to bump), so M8 runs the bump and the release record with no hold point. It still does not merge or tag.

**Owner rulings (2026-12-04, after the plan review), applied throughout this plan and the spec:**
1. **Branding:** titles are `TradeCraft - <Window Name>` with no "Ka0s", one title in both placements (no narrow or docked variant); the mats bar's drag strip reads `TradeCraft - Mats bar` and the slot tooltip's last line `TradeCraft`. "Ka0s TradeCraft" stays only in the TOC Title and on the top-level settings page.
2. **Skill thresholds:** client recipe info first (`C.SKILL_THRESHOLD_FIELDS`, probed), else LibKa0s-Recipes-1.0's `min`/`yellow`/`gray` (our own MIT DB2-derived data), green `floor((yellow + gray) / 2)` unless the library carries it; the answer carries `source = "client" | "recipes"`.
3. **Lock mark:** the floating Recipe Tree and the Mats Tree carry the standard Ka0s lock mark (`HeaderButtons` lock, as on ItemSearch's window); TC-06 is retired (its register row goes in M2's docs step).
4. **Branch:** renamed to `feat/2026-12-04-v0.2.0-feedback` (standard form); D1 resolved.
5. **Version bump:** "0.2.0" is the instruction to release v0.2.0; M8's hold point is removed. M8 bumps, records, commits `Release v0.2.0` and pushes the branch; no merge, no tag (tagging happens at merge time, after the owner's merge go-ahead).
6. **Leftover brand uses (relayed with M1, 2026-12-04):** the item-tooltip block's first line (`modules/Tooltip.lua`) reads `TradeCraft` (`C.BRAND_SHORT`), because it is in-game HUD text, not settings. The key-binding category `BINDING_HEADER_TRADECRAFT` keeps `Ka0s TradeCraft` (`C.BRAND`), because it sits in the game's settings, like the addon list. Test mode's samples follow the windows: the sample tooltip block reads `TradeCraft`. Applied in M1.
7. **Leftover brand surfaces (relayed with M6, 2026-12-04; resolves *Open questions and risks*, "Leftover brand surfaces"):** TradeCraft's own in-game windows read `TradeCraft - <Window>`. The debug console's title becomes `TradeCraft - Debug` and the perf window's `TradeCraft - Perf`: both are drawn by a LibKa0s window that takes a title string and appends its own suffix (`" — Debug"`, `" — Perf Run"`), so the descriptor passes `L["%s - %s"]:format(C.BRAND_SHORT, L["Debug"])` (and `L["Perf"]`) with the suffix set empty through the library's documented string override (`L.TITLE_SUFFIX`, `L.PANEL_TITLE_SUFFIX`); `NS.TreeChrome.Title` loads after `core/`, so the same key is read directly. The LDB launcher label and the skin picker's owner label keep `Ka0s TradeCraft`, because they list the addon among others, like the addon selector and the settings. Chat output prefixes, the diagnostics markers (`brandName`), the Schema and settings strings and the LibKa0s-missing message keep `C.BRAND` (settings and system text). Applied with M6.

8. **Slot and item-row tooltips are the real item tooltip (owner request with M7, 2026-12-04; amends ruling 1's "slot tooltip's last line `TradeCraft`" and spec 8's slot tooltip list).** Hovering an item slot of the mats bar (flyout and grid) shows the game's own item tooltip: `GameTooltip`, owned and placed through LibKa0s-Tooltip-1.0 (`Tip.Own(GameTooltip, slot, ...)`, then `GameTooltip:SetItemByID(itemID)`, then `Tip.PlaceBeside(GameTooltip, slot, group)`, with the same right-else-left placement and group as today), and `GameTooltip:Hide()` on leave. The item tooltip already carries TradeCraft's own block (`modules/Tooltip.lua`: the `TradeCraft` header, source badge and best source, used in N recipes with the first names, held and category) and anything other addons add (Auctionator's price), so the slot adds only what the block lacks, as `AddLine`s after `SetItemByID` and before the final `Show`: a `Shopping list: need N more` line when the mat is on the shopping list with an unmet need, and the click hints in the hint token last (`Click: Mats tree` / `Shift-click: link` / `Alt-click: hide`). When the block is off (`tooltip.enabled` false, or stood down), the slot still adds `Used in N recipes (K known)` and `Held: N`, so the slot never loses the facts the v0.1 tooltip had. Nothing is written twice: the slot's extra lines are keyed on the block's mark (`block:Marked(GameTooltip, itemID)`, exposed as `NS.Tooltip.WroteBlock(tip, itemID)`). An uncached item shows `Loading item N` until `GET_ITEM_INFO_RECEIVED`, then refills if the slot is still hovered. In combat the item tooltip is still allowed (GameTooltip is not protected); the block keeps its own combat rule. The same item tooltip is used for the reagent and mat rows of the Recipe Tree and the Mats Tree (`TR.Tooltip` for an item node); their extras are `Need N · Have N` and the row's click hints. Recipe rows and the mats bar's category buttons keep the Ka0s `ShowLines` tooltip. `NS.MatsBarSlot.TooltipLines` becomes `NS.MatsBarSlot.TooltipExtras(info, blockWrote) -> lines` (the extra lines only).

9. **D6 icon restore (owner approval, 2026-12-04, after M8):** `external-link`, `transfer` and `chevron-left` are restored byte for byte from the LibKa0s v1.127.0 tag into `libs/LibKa0s/media/icons/` and declared on CLAUDE.md's `LibKa0s icons:` line; `C.ICONS_PENDING` is empty, so the dock, swap and back marks draw their icons. The README's "Known gap" line and the matching Known Limitation and smoke wording are gone.

**Plan review (2026-12-04, against ab1a7c0):** every major and every minor is addressed in the milestones below. The two items the review left to the owner are listed under *Plan review dispositions*: `tree.open` becomes a schema row, and the bump runs in M8 on the owner's "0.2.0" instruction.

## Run ledger (resume from here)

Worktree `#Worktrees/tradecraft-v020`, branch `feat/2026-12-04-v0.2.0-feedback` (already checked out; never switch, merge or tag; the one push is M8's, of this branch). Mark a row when its milestone's last commit lands: in the next milestone's first commit, or in a separate `docs(plan)` ledger commit or the milestone's `fix(review)` commit right after it. A commit cannot record its own hash, so a row marked by a commit of its own milestone names that commit by subject, and the next milestone's first commit fills in its hash. The M8 rows are always marked in a separate `docs(plan)` ledger commit right after the commit they record. **The bump runs in M8 on the owner's "0.2.0" instruction (ruling 5); nothing is merged or tagged without the owner's merge go-ahead.**

| Milestone | Status | Commits |
|---|---|---|
| M0 Classification fix (spec decision 1) | [x] done before this plan | aa633ce, merged 772de85 |
| M1 Rename: Recipe Tree / Mats Tree | [x] done (unpushed) | 58cc033, b0d40d6 (ledger), fcdf5e9 (review test), aa63d1b (review fix) |
| M2 One Recipe Tree window: two placements and its ingress | [x] done (unpushed); art restored with D6 | 67c2c17, 81a7071 (ledger), 9bce316 (review fix) |
| M3 Ka0s window chrome on the tree view (TC-07 retired) | [x] done (unpushed); art restored with D6 | 364c1d6, db5dc6d (ledger), 1f4d5b4 (review fix) |
| M4 Mats Tree window and cross-tree navigation | [x] done (unpushed); art restored with D6 | 9f38ef4, 5306cd2 (ledger), bacc96c (review fix) |
| M5 Recipe card and reagent card (prices, skill, Use text) | [x] done (unpushed) | 42b0086, e41ff15 (ledger), 0626a51 (review fix) |
| M6 Shopping list on the chrome | [x] done (unpushed) | 1747f1d, 08513f4 (owner ruling 7: the debug and perf titles), 5d2564a (ledger), 321b066 (review fixes) |
| M7 Mats bar in ConsumableMaster's look | [x] done (unpushed) | cdd3ca8, f25b21b (ledger), b06aaae (review fixes) |
| M8 Release prep for 0.2.0 (docs sync, audit, review) | [x] done: docs sync (917979c); audit `docs/audits/2026-12-04-v0.2.0/` and review `docs/reviews/2026-12-04-v0.2.0/` (3def647) with their fixes; release record re-run at the final HEAD (`docs/automated-tests/20261204-212117/`, green) | 917979c (docs sync), 0792145 (M8 review fixes), 3def647 (bundles), e3159df, 2d03368, d65c8f1, b83d711, a544a51, bab3ff4, 9699916 (fixes), b85f5d7 (plan), `docs(release)` re-run record commit |
| M8 Bump, release record and push (owner's "0.2.0"; no merge, no tag) | [x] done; the branch was pushed at 2254d11 (this row's ledger commit), never merged or tagged | 9181b09 (version test), 688364b (Release v0.2.0) |
| M8 Cleanup (after the owner's merge go-ahead only) | [x] done | merged 488d1a1 (--no-ff), tag v0.2.0; worktree removed and pruned; both run branches deleted locally and on origin; no stashes |

Resume rule: read this ledger, the *Owner rulings* above and `git log feat/2026-12-04-v0.2.0-feedback`, then restart at the first unchecked row's first unchecked step.

## Global Constraints

- **Client:** Forever only (`## Interface: 16001`, `camelot` only). Gate on every commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `~/.claude/dev-copilot/bin/ka0s-bounded lizard -C 15 -w core modules settings defaults locales` (no warnings).
- **Repo hygiene:** never edit `libs/` or `tests/_kit/`. Never switch branches, merge, tag or run a bare `git stash`, and never push except M8's push of this branch. Files are CRLF on disk and stay CRLF. Every commit that adds or renames a test regenerates `docs/test-cases.md` (`KA0S_KIT_CLIENT=forever lua tests/run.lua --list`) and the README tests badge.
- **Standard:** the Ka0s WoW Addon Standard v2.126.0 (`WowAddonStandards` `origin/master`). A change that would deviate stops and is flagged (CLAUDE.md). The deviations this plan already sees are listed under *Deviations flagged* below.
- **Taint (carried from v0.1.0):** no field is ever written onto a Blizzard frame. No `CraftRecipe`, no `CraftingPage:Init`, no `ShowUIPanel`. Numeric reads go through `NS.Compat` with the secret guard. "Show in Professions" uses only taint-safe, documented selection calls, and is dropped if none exists (spec 7).
- **Data:** skill thresholds come first from the client's recipe info, if WoW Forever exposes them, else from LibKa0s-Recipes-1.0's `min`/`yellow`/`gray` (our own MIT DB2-derived data; owner ruling 2). Only with neither are the bar and the chance hidden. "Never copy ItemTree or SkillUpForever data." Auction prices come only from `Auctionator.API.v1` when it is loaded, otherwise "no auction data". Prices are read only, and nothing is stored. Vendor buy prices come from ForeverDB, and sell prices from item info.
- **Skill-up chance:** "(grey − skill) / (grey − yellow) between yellow and grey".
- **Classification order (shipped, aa633ce):** crafted, then gathered by a profession (herb or mining node, skinning, or a Herb/Ore/Stone/Leather/Fish category), then unlimited vendor, then mob drop or container, then limited vendor when it is the only source. A limited-stock vendor never makes a mat a vendor mat.
- **Names:**
  - window and HUD titles, exactly: `TradeCraft - Recipe Tree`, `TradeCraft - Mats Tree`, `TradeCraft - Shopping List`, the mats bar's drag strip `TradeCraft - Mats bar`, and the slot tooltip's last line `TradeCraft`; one title in both placements (no narrow or docked variant). "Ka0s TradeCraft" appears only in the TOC Title and on the top-level settings page (owner ruling 1);
  - the button under the reagents reads `Recipe tree ›`, and other UI text says "Recipe tree" and "Mats tree" in sentence case, as v0.1.0 did;
  - permanent, never renamed: the binding button `TradeCraftToggleTree`, the binding header `BINDING_HEADER_TRADECRAFT`, every schema path (`tree.*` stays `tree.*`) and the SavedVariables.
- **Glyphs:** every displayed string passes the kit's glyph guard (`T.assertDisplayGlyphs`). `›` and `‹` (U+203A, U+2039) are safe. The spec's `↗` (U+2197) and `⇄` (U+21C4) are not, so they are drawn as catalog icons (`external-link`, `transfer`), never as text.
- **Mats bar:** the look comes from skin tokens (`icon.*`, `hud.*`, `bar.bg`, `bar.border`). The flyout is not secure, uses nothing protected, and opens on hover out of combat only, as in v0.1.0.
- **Non-goals:** "Bank and alt counts (TradeCraft#1). Crafting queues. Price history or storing prices. Copying any other addon's data."
- **Sizes:** every Lua file stays under 1000 lines, and no function goes above CCN 15.

## Review Focus

These are the five inputs most likely to bite a player, each pinned by a test in its owning milestone:

1. **The Professions window closes while the Recipe Tree is docked, then opens again, or a `/reload` comes in between.** The docked window hides with it and comes back only if the player left it open, and a floating window is untouched. Test: `test_recipe_tree.lua` "recipe tree: docked hides with ProfessionsFrame and returns on its next show only when left open; floating stays" (M2).
2. **A cross-tree jump with no counterpart:** an enchant that makes no item, an item no recipe makes, and the back mark at the start of history. The mark and the menu row are disabled, and nothing errors. Test: `test_tree_nav.lua` "tree nav: no other-tree target for an enchant or an unmade item; swap and the menu row are disabled; back at the start is a no-op" (M4).
3. **Missing or degenerate skill data:** no thresholds (neither the client fields nor a LibKa0s-Recipes record, or a record with yellow or grey at 0), no skill read, grey equal to yellow, or skill above grey. Without thresholds or a skill the bar and the chance hide and profit per skill-up falls back to per craft; nothing divides by zero; at or above grey the bar shows, the chance reads 0% and the profit lines read per craft with "no skill-ups" (the M5 interface, resolved in the M5 review). Test: `test_recipe_card.lua` "recipe card: without thresholds or skill the bar and chance hide, grey == yellow never divides by zero" (M5).
4. **Auctionator absent, raising, or with no scan for an item, plus reagents with no price:** the card says "no auction data" and marks the total as partial, nothing errors, and nothing is written to SavedVariables. Test: `test_prices.lua` "prices: Auctionator absent, raising or unscanned reads nil; the card says no auction data and stores nothing" (M5).
5. **A category of 6, 7 or 30 mats, or a bar near the screen top.** Six mats stay one column, and seven become rows of four. The biggest stack sits next to the bar, and the flyout stays on screen. Test: `test_matsbar.lua` "mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar" (M7).

## Builder decisions (spec *Left to the builder*, recorded here)

- **One frame, two placements (spec 6).** `TradeCraftRecipeTree` is always a child of UIParent.
  - **Docked:** anchored TOPLEFT/BOTTOMLEFT to ProfessionsFrame's TOPRIGHT/BOTTOMRIGHT, past the side tabs (`Compat.RightEdgeTabs`, unchanged), `C.RECIPE_TREE.DOCK_W` wide. It takes ProfessionsFrame's strata (read through `Compat.FrameStrata(pf)`, falling back to `"MEDIUM"`), as v0.1.0's child panel did, so it does not cover panels pushed beside ProfessionsFrame or other addons' MEDIUM windows on that edge.
  - **Floating:** at `tree.point`, `FLOAT_W` × `FLOAT_H`, HIGH (`LAYERS.STRATA.WINDOW`).
  - **Following the Professions window:** a 1×1 follower frame of ours, parented to ProfessionsFrame (as v0.1.0's panel was), drives the docked window through its own OnShow/OnHide. Nothing is hooked on ProfessionsFrame and nothing is written to it.
  - **Why this shape:** the Footer's pixel watch (`__WatchPixels`, hooksecurefunc on `SetScale` of every ancestor) walks only our window → UIParent, so it never reaches ProfessionsFrame. That is what lets TC-07 retire (M3).
  - **The placement rule:** `Placement()` is `"docked"` exactly when `tree.dock` is true and `follower:IsVisible()` (the follower's own shown flag never changes; only `IsVisible` tracks ProfessionsFrame). Otherwise it is `"floating"`.
  - **The host opens while the tree floats with `tree.dock` true** (the binding or `/tc tree` opened it with Professions closed): the follower's OnShow re-places it docked, because `tree.dock` says docked. Closing Professions then hides it (the quiet hide), as for any docked tree.
  - **Docking while ProfessionsFrame is closed** (the dock mark on a floating tree): `tree.dock` becomes true, the window stays where it floats, and it docks on the host's next show. The mark's tooltip says so (`L["Docks beside the Professions window when it opens"]`).
- **Remembered open state: a schema row.** A button, the close mark, Escape and `/tc hide` set it, so under architecture-§5 it is a preference and gets a row. `tree.open` is a `bool` row, default `true` in `defaults/Profile.lua`, declared in `settings/Pages.lua` with `skipRender = true` (no panel control, the way `bar.order` and `bar.hidden` already skip the flow engine). Every write goes through `NS.SetByPath`. Its one writer is `modules/RecipeTree.lua`.
  - A show through the button, `TREE_TOGGLE` or `ShowRecipe` writes `true`.
  - Any hide the host did not cause (the close mark, Escape, `/tc hide`, the button) writes `false`.
  - The follower's OnHide and the stand-down hide it quietly and write nothing.
  - A profile reset puts it back to `true` (the tree opens with Professions, the v0.1.0 behavior). No migration is needed: the key is new and AceDB fills the default (savedvariables-§1).
  - If the flow engine or the Slash parser does not honor `skipRender` on a `bool` row (a stray control on the Recipe tree page, or a `/tc set` verb the owner does not want), stop and flag it. Do not work around it.
- **Lock mark (owner ruling 3; TC-06 retired).** Both tree windows carry the standard Ka0s lock mark, ItemSearch's pattern (`modules/ItemSearchWindow.lua`): a `HeaderButtons` extra `{ key = "lock", icon = "lock", onClick = toggleLock, tip = L["Lock or unlock the window"] }` whose face flips with `btn:SetArt(locked and "lock" or "unlock")`. Its state is `tree.locked`, a drawn `bool` schema row on the Recipe tree page (default `false`, in `defaults/Profile.lua`), shared by the Recipe Tree and the Mats Tree, written only through `NS.SetByPath` (the mark and the panel row); it is not the mats bar's `locked` and adds no slash verb. While locked, each title bar's OnDragStart returns early and the frame is `SetMovable(false)`: a floating window does not move, and the docked Recipe Tree does not tear off to float. The docked placement never moves anyway, so the lock only affects the floating placement; the dock mark still docks and undocks. `lock` and `unlock` are already in the `LibKa0s icons:` line.
- **Drag to float, dock mark.** Dragging the docked title bar (unless `tree.locked`) calls `RT.Float()`: it writes `tree.dock = false` through `NS.SetByPath` (the row the Recipe tree page already has), re-anchors the window at its current screen position and starts moving. The dock mark is one `HeaderButtons` extra, `{ key = "dock", icon = "external-link", ... }`. HeaderButtons takes the owner's art **name** and resolves it through LibKa0s-Media, so a texture path from `NS.Icon` is wrong here. Its face flips with `btn:SetArt("external-link", { 1, 0, 1, 0 })` while floating (the doc's "detach mark turned 180 degrees into the attach mark").
  - The mark docks or undocks (spec 3): `onClick = function() if RT.Placement() == "docked" then RT.Float() else RT.Dock() end end`. Undocking by the mark floats the window at its current screen spot, the same re-anchor the drag uses.
  - Its tooltip follows the state: `L["Undock"]` while docked, `L["Dock beside the Professions window"]` while floating with Professions open, and the "docks when it opens" line while Professions is closed.
- **Icon arguments.** Every `HeaderButtons` extra and every `SetArt` call takes a catalog name (`"external-link"`, `"chevron-left"`, `"chevron-right"`, `"transfer"`). `NS.Icon(name)` stays for raw textures only (the row hover mark, Footer marks, slot art).
- **The tooltip handle.** There is no `NS.Tip`. Each module keeps the file-local `local Tip = LibStub("LibKa0s-Tooltip-1.0", true)` that MatsBar, ReagentBadges and RecipeList already use, with a nil-safe path. The suites spy on `LibStub("LibKa0s-Tooltip-1.0").ShowLines`.
- **Messages.** `TREE_OPEN` is renamed `TREE_TOGGLE` (`Ka0s_TradeCraft_TreeToggle`, payload `recipeID`), which keeps the catalog at ten, under message-bus.md's trigger.
- **Who opens what.**
  - The Recipe Tree is the launcher's *Show window*, `/tc show|hide|toggle`, the binding, `/tc tree <item>`, an item link's Alt+click and the `Recipe tree ›` button.
  - The Mats Tree is a mats-bar slot click and cross-tree navigation. No new slash verb is added.
- **Following the selection.** The Recipe Tree follows `RECIPE_SELECTED` in both placements while `IsFollowing()`. `ShowItem` and cross-tree navigation pin it, and `ShowRecipe` or the button un-pin it.
- **The button's toggle.** `RT.ToggleFromButton(recipeID)` hides the tree only when it is shown, following, and `Current() == recipeID`. Otherwise (hidden, pinned on an item, or showing another recipe after a jump) it calls `ShowRecipe(recipeID)`. The player clicked `Recipe tree ›` to see this recipe.
- **Escape while docked.** Escape closes both windows. `tree.open` stays true only if ProfessionsFrame hides first (the follower's quiet hide) and the tree's own plain hide then finds it already hidden. That order is Blizzard's `CloseWindows` and is unverified on Forever. The window's OnHide therefore also writes nothing when the host is going away in the same frame: while `Placement()` was `"docked"` and `Compat.Shown(pf)` is false, or the follower's OnHide runs within the same frame (a frame-stamp set by the follower). Smoke TREE-21 checks it in the client.
- **Skill thresholds (spec 5, owner ruling 2).** `Compat.RecipeSkillThresholds(recipeID)` first reads the `C_TradeSkillUI.GetRecipeInfo(recipeID)` fields named in `C.SKILL_THRESHOLD_FIELDS`, which ships **empty** until `/tc probe` reports the names (filling that table is the follow-up); the probe gains a row listing every field of the selected recipe's info. When the client fields are absent, it falls back to LibKa0s-Recipes-1.0 (`NS.Recipes.Get(recipeID)`, our own MIT data generated from the wago `wowf` DB2): the record's `min` (orange, learnable), `yellow` (`TrivialSkillLineRankLow`) and `gray` (`TrivialSkillLineRankHigh`), as documented in `libs/LibKa0s/RecipesForever.lua` lines 28-31 and `libs/LibKa0s/Recipes.lua` `lib.Get` (lines 124-125). The library carries no green field, so green is the standard midpoint `floor((yellow + gray) / 2)` (the same rule that header states); a `green` field is used if a later library version carries one. The answer is `{ orange, yellow, green, grey, source = "client" | "recipes" }`, or nil when neither source has them. Plain numbers only; a partial client answer counts as absent.
- **The player's skill is the recipe's profession's skill.** `Compat.ProfessionSkill(recipeID)` reads `C_TradeSkillUI.GetProfessionInfoByRecipeID(recipeID).skillLevel` where that API exists (a probe row records it). Without it, it answers the open profession's skill (`GetChildProfessionInfo().skillLevel`, else `GetBaseProfessionInfo().skillLevel`) **only** when the recipe belongs to the open profession (compared through `Compat.OpenProfessionParent`), and nil otherwise. So a floating tree opened by the binding, or a Mats Tree jump to an Alchemy recipe while Tailoring is open, hides the bar and the chance and prices profit per craft.
- **The skill bar.** The bar is a `W.Bar` styled `W.BarStyle("row", { showMarkers = true })` (the `row` preset ships `showMarkers = false`): value = the player's skill, max = grey, markers at yellow and green, and a fill colored by the band the skill sits in. Marker labels are never drawn (W doc), so under the bar one line gives the four thresholds, each in its band's owner token (`tc.diffOrange`, `tc.diffYellow`, `tc.diffGreen`, `tc.diffGrey`). The Bar's `segmented`/`segments` exist but shade one hue (`BAR.SHADE`), so they cannot carry four colors. The owner checks the look in smoke row CARD-2.
- **Auctionator.** `Compat.AuctionPrice(itemID)` mirrors Item Search's `core/CompatSearch.lua`. It reads `Auctionator.API.v1.GetAuctionPriceByItemID(C.PRICES.AUCTION_CALLER, itemID)` under pcall, with `AUCTION_CALLER = "TradeCraft"`, and accepts only a positive plain number. The TOC gains `Auctionator` in `## OptionalDeps`.
- **Prices.** `NS.Prices.Vendor(itemID)` reads the item's ForeverDB sources table (only while ForeverDB is loaded, never loading it), passes it to `NS.Classify:BestVendor(src)` (which takes a sources table, not an id) and answers that vendor's price. TreeModel's file-local `vendorPrice(itemID, src)` moves into `Prices.lua` as that function, and TreeModel calls `NS.Prices.Vendor` (resolved at call time, so the TOC order does not matter). There is one copy. `NS.Prices.Unit(itemID)` tries the vendor first, then the auction price.
- **Profit.** Profit per skill-up is `profit / chance` when the chance is above 0. With the chance hidden, the line reads per craft. At grey it reads "no skill-ups". When any reagent is unpriced (`unpriced > 0`), the total is marked partial, `profit` and `perSkillUp` are nil, and each profit line reads `L["Profit: %d reagents have no price"]` instead of a figure that would overstate the profit.
- **Late item and spell data.** `ItemSellPrice` is nil while the item is uncached, and `GetSpellDescription` can be empty until the spell loads. The card registers the items it is waiting on through TreeView's existing `ITEM_DATA_LOAD_RESULT` path (`OnTreeItemData`), which repaints the pane once on arrival. The Use text waits through `Compat.OnSpellLoad(spellID, fn)`, which uses `Spell:CreateFromSpellID(id):ContinueOnSpellLoad` where present and is a no-op otherwise. A repaint only happens while the same node is still selected.
- **The Mats Tree's action bar (spec 3: "an action bar holding Track and + Shopping list" on each tree).** The Mats Tree gets the same action bar. It acts on the selected recipe row, and Track and + Shopping list are disabled for the item root, an unlearned recipe or no selection.
- **Perf brackets.** The existing `tree` bracket in `core/PerfSetup.lua` covers both tree windows' `Refresh`, including the card paint inside the Recipe Tree's refresh. No new key is added, and `docs/performance.md` says so.
- **"Show in Professions" (spec 7).** It goes through `Compat.OpenRecipe(recipeID)` → `C_TradeSkillUI.OpenRecipe` only, a documented C call whose response Blizzard's own event handler acts on. The menu offers it only for a known recipe, when the API exists and out of combat. `C.NAV.SHOW_IN_PROFESSIONS = true` is a one-line kill switch if smoke row NAV-6 sees taint. This replaces v0.1.0's conservative "Open recipe hidden", because spec 7 asks for the row.
- **Degraded load (no LibKa0s).** The fallback `NS.Widgets` table in `core/WidgetsSetup.lua` gains every member this plan reaches: `ContextMenu = function() return nil end` (M4), and `Bar = function() return nil end` with `BarStyle = function() return nil end` (M5). The W doc warns that "a host with a degradation stub of this major gains ContextMenu, which may answer nil", so every caller checks the answer. A right-click then does nothing, and TreeCard skips the bar. `tests/test_surface_parity.lua`'s `reached` list grows with each member, and its degraded-load case opens `NS2.RecipeTree` and `NS2.MatsTree`, right-clicks a row and selects a recipe row.
- **Columns.**
  - Recipe Tree: Reagent (flex) / Source (`C.TREE.COL_SOURCE` = 72) / Have (`COL_HAVE` = 56).
  - Mats Tree: Used in (flex) / Uses (44) / Status (80) / Can (44). The Mats Tree has no right pane; its row tooltips carry the detail, and its action bar acts on the selected recipe row.
- **Footer text.**
  - Recipe Tree: the left line is "To gather: N · To buy: N (cost)". The craft counts move to the recipe card's header, because the Footer is one line.
  - Mats Tree: "Used in N recipes · K known".
  - Shopping list: the total.
  - Each footer's right line is `v<NS.Version()>`.
- **History (spec 7, ‹ ›).** The Mats Tree keeps one history of the roots it opened, capped at `C.NAV.HISTORY_MAX = 20`; a new open drops the forward entries. Back and forward are disabled at the ends (`SetEnabled(false)` + `SetTint("icon.dim")`).
- **New icons.** `chevron-left`, `external-link` and `transfer` join the `LibKa0s icons:` line in CLAUDE.md. Their files are restored byte for byte from the v1.127.0 tag into `libs/LibKa0s/media/icons/`, and `tests/test_vendor_sync.lua` holds the result (see deviation D6).
- **M1 decisions (2026-12-04).**
  - `C.BRAND_SHORT = "TradeCraft"` lands in M1, not M2, because ruling 6 needs it for the tooltip block and test mode's sample; M2's Constants step finds it there and only adds `C.RECIPE_TREE`. The window titles still read `L["Recipe tree"]` until M3's `NS.TreeChrome.Title`.
  - The button under the reagents is the text `L["Recipe tree ›"]` alone; v0.1.0's `chevron-right` texture after the label goes (`chevron-right` stays in the icon line for the tree rows and the panel tab).
  - The mats bar's click hint becomes `Click: Mats tree · Shift-click: link · Alt-click: hide` (the click opens the item in "used in" mode, the Mats tree's direction, though still in the one window until M4). The README's mats-bar paragraph, `docs/ARCHITECTURE.md`'s slot-click line and smoke BAR-8 also say "Mats tree"; every other surface says "Recipe tree".
  - Strings that said only "the tree" and name the recipe-down tree also say "Recipe tree" (`Alt+click opens the Recipe tree`, `When the Recipe tree first opens`, the depth, Full-load and test-mode lines). Code comments and test names follow (no behavior moves), except the mockup board's own name ("Docked mats tree").
  - The 0.1.0 row of the README Version History keeps "The Mats tree": it records what shipped. Every other `C.BRAND` surface outside rulings 1 and 6 keeps "Ka0s TradeCraft" for now, unchanged, and waits on the owner (*Open questions and risks*, "Leftover brand surfaces"); no code changes until that ruling comes.
  - Until M4 the mats bar's "Click: Mats tree" opens the one tree window in "used in" mode, and that window still titles itself "Recipe tree" (the Mats Tree window and its title land in M3/M4). Smoke BAR-8 says so, so a smoke run between M1 and M4 does not record a false failure.
  - M1 review (2026-12-04, two reviews of 58cc033/b0d40d6, no blockers or majors): the missed renames in `DEPENDENCIES.md`, `.luacheckrc` and `tests/test_test_mode.lua` follow the rename; the button is named by its exact label "Recipe tree ›" in `docs/ARCHITECTURE.md`'s TREE_OPEN row and `RB.Buttons`' comment; the reagent-badges button case pins the face (`Recipe tree ›`, no `|T` escape); `NS.COMMANDS` is re-aligned and the data-flow tooltip bullet re-wrapped; the ledger rule now allows the per-milestone ledger commit M1 made (the history is left alone). Skipped: setting the window title from the mode before M4 (the review offered it as an alternative to the BAR-8 note; M3/M4 bring the real titles, so a temporary used-in title key would only be removed again).
  - `docs/data-flow.md` gains the shipped classification order under *Classification*, beside the README fix.
  - Test-first beyond the three named tests: the tooltip (`TradeCraft` first line), test-mode (sample brand), keybinds (`BINDING_HEADER_TRADECRAFT` still `Ka0s TradeCraft`) and mats-bar (hint) expectations moved first, and Step 2 ran 11 red.
- **M2 decisions (2026-12-04).**
  - **Every show the player asks for writes `tree.open = true`**, not only the button, `TREE_TOGGLE` and `ShowRecipe`: `/tc show`, `/tc toggle`, the launcher, the binding and `ShowItem` too, so a tree the player opened anywhere comes back with the Professions window. `RT.Show(opts)` and `RT.Hide(opts)` take `{ quiet = true }`, which test mode's own open and close use, so test mode never moves `tree.open`.
  - **`tree.open` only acts on the docked placement.** The follower's OnShow brings the tree back only while `tree.dock` is on; a floating window is never reopened at login or by the host.
  - **The Escape rule** compares `Compat.FrameTime()` (new, `GetTime()` under pcall; `GetTime` joins `.luacheckrc`'s read globals). The tree's own docked hide writes `false` and stamps the frame; the follower's OnHide in the same frame writes `true` back. So the reversed order costs one extra write rather than a deferred timer.
  - **`tree.dock` off from the Recipe tree page while docked floats the window** at `tree.point` (it no longer hides, as v0.1.0's panel did); on, with the host open and `tree.open` true, it docks and shows.
  - **`skipRender` is honored on a `bool` row**: the flow engine draws no control (pinned by the `tree.open` page case), and `/tc set tree.open` and the resets reach it exactly as they reach the `skin.*` skipRender rows. No new verb, so nothing is flagged.
  - **The dock mark's tooltip** follows the state by setting the mark's `__tip`, the field WidgetsHeader reads on each hover; the crop is read back in the suite from the mark's recorded `__crop`.
  - **`C.RECIPE_TREE.TITLE_H`** (30) carries the old `C.TREE_WINDOW.TITLE_H` until M3 removes it (D7).
  - **`RT.Float()`** anchors `TOPLEFT` to UIParent's `BOTTOMLEFT` at the window's `GetLeft()` / `GetTop()` (both read as numbers, else the stored point is kept).
  - **Diagnostics** reads one Recipe tree: `tree shown= placement= item= recipe= following=` and `tree attached= offset= open= locked= loadPending=`.
  - **Tests:** the suites share `tests/tree_env.lua` (the fake Professions window moved out of `test_tree_view.lua`, plus the suite's own frame fidelity: Show/Hide fire OnShow/OnHide down the tree, IsVisible walks the parents, anchors and the movable flag are recorded; `tests/_kit/` is untouched). The v0.1.0 collapse-tab and `TREE_OPEN` cases are retired with the tab; the other "tree panel:" cases moved to `test_recipe_tree.lua`. Step 2 ran all 28 new cases red against the pre-M2 tree.
  - **M2 review (2026-12-04, two reviews of 67c2c17/81a7071, both gates green; one major, shared, and eleven minors).**
    - The major (the dock mark names `external-link`, whose file is not shipped, so in game it would draw a blank square): the restore under `libs/` stays the owner's (this run may not write there). Until it lands, `C.ICONS_PENDING` lists the name and the mark asks for no art, so it draws its `D` glyph (`L["D"]`); the restore commit takes the name out of that table when it declares it. The reviews asked for a scan that is red today; it is green instead, with the pending table as the explicit hold, because every commit must pass the gate: `icons: every art name the code asks for is declared and shipped, or pending its restore (D6)` fails on any art literal that is neither, and on a pending name that has been declared. The ledger row says the art is blocked.
    - Fixed: the dock tooltip repaints on both host edges; clamping is per placement (off docked, on floating); an ancestor's hide (Alt+Z) writes no `tree.open`; `ApplySettings` hides a docked tree whose profile says `tree.open` false (test mode's own show aside); `Compat.FrameTime` answers nil when unreadable and the Escape rule compares only read times; `ShowItem` and `ShowRecipe` refuse before moving the root or the pin; the drag stop calls `SetUserPlaced(false)`; the glyphs go through locales; `docs/ARCHITECTURE.md` gains register rows for D7, D10 and the `__tip` write, and its surface paragraph no longer calls the Recipe tree a companion; `docs/schema.md` names `tree.open`'s and `tree.locked`'s writers and their no-step arrival.
    - Skipped: reading the crop through texture coordinates instead of `__crop` (the kit's CreateTexture answers the frame itself and records no SetTexCoord, and `tests/_kit/` is not ours to edit; `__crop` stays a suite read, and the `__tip` write is the register row). Asking LibKa0s for a public tip setter is left for the re-vendor trigger the row names; no issue was filed from this run.
  - **BLOCKED, for the owner: the `external-link` icon file.** Restoring `libs/LibKa0s/media/icons/external-link.tga` from the v1.127.0 tag (D6) was refused by this run's permission policy (it writes under `libs/`). The dock mark already names the catalog art `external-link`, which LibKa0s-Media resolves by name, so the gate is green, but in game the mark draws no art until the owner runs `git -C ../../LibKa0s show v1.127.0:LibKa0s/media/icons/external-link.tga > libs/LibKa0s/media/icons/external-link.tga` and adds `external-link` to CLAUDE.md's `LibKa0s icons:` line in the same commit (`test_vendor_sync` holds the two together). M3's `transfer` and M4's `chevron-left` meet the same step.
- **M3 decisions (2026-12-04).**
  - **`transfer` waits on D6, as `external-link` does.** Restoring `libs/LibKa0s/media/icons/transfer.tga` is a write under `libs/`, which this run may not make. `transfer` joins `C.ICONS_PENDING`, the swap mark asks for no art (`NS.TreeChrome.Art`, the M2 `art` helper moved into the chrome so M4 and M6 share it) and draws `L["‹›"]` (U+2039 U+203A, glyph-safe); CLAUDE.md's icon line is unchanged, so the icon-declaration scan stays green. The owner's restore commit adds `transfer` to the line and takes it out of the table, with `external-link`.
  - **The craft counts lead the source pane until M5's card.** The Footer is one line, so the roll-up's second line (`Craft now: N · after sub-crafts: +N`) moves to the first line of the right pane while the recipe root is the node shown (no selection, or the root selected); a selected reagent lists only its own sources. M5's card header takes the counts and drops this line. Pinned by `tree view: a recipe root's craft counts lead its source pane, not the one-line status`.
  - **The column labels follow the tree pane.** The header band spans the body; its labels sit in a region `TREE.PAD` in from the left whose width is the tree pane's (`chrome:SetColumnsWidth`, told by the view through a new `opts.onLayout(width)`), the fixed columns right to left from its edge, as the row cells are, so labels and cells line up in both placements. The right pane's part of the band carries no label.
  - **`NS.TreeView:Create` options beyond the interface:** `onLayout` (above) and `tipGroup` (what a row's tooltip opens beside: the window frame). `View:Footer()` is replaced by `View:Actions()` (the stepper, Track, + Shopping list, built only into `opts.actionBar`) and `View:Status()` (the roll-up text the host's status line shows). `opts.detail` is honored (the source list without it), ready for M5.
  - **`chrome:SetActionsShown(on)`** re-anchors the body (`FOOTER.HEIGHT` + `GAP`, plus `ACTION_H` while the bar shows); the Recipe tree keeps its action bar shown (its buttons disable themselves with nothing to act on).
  - **Titles go through locales:** `NS.TreeChrome.Title(name)` is `L["%s - %s"]:format(C.BRAND_SHORT, name)`, the window name `L["Recipe Tree"]`; `L["Recipe tree"]` stays for the settings page.
  - **The title bar's height** is `S.TitleBar`'s `place` (title.height; `C.RECIPE_TREE.TITLE_H` deleted, D7 now covers the shopping window alone). With no library (a bar of height 0 after the inert stub) the bar takes the header marks' own metrics, `HEADER.SIZE + 2 * HEADER.PAD`, rather than a copy of the token.
  - **Washes:** `S.ListRow(row.frame, { stripe, hover, selected })`, a table re-sent on every paint, enter and leave; the stripe follows the list position (`offset + i`), so it does not jump when the list scrolls by one. The toggle's hover washes the row too, but only the select button opens the tooltip.
  - **The row tooltip** (`NS.TreeRows.Tooltip`): the node's name, then its note, `Source` (the kind word in its badge token), `Have` (the count) and the click hint (`Click: show its sources`, plus the arrow's fold on a node with children). The Source cell reads `Crafted` / `Gathered` / `Vendor` / `Unknown` (`L["Gathered"]` is new); the recipe root and a used-in row read `Crafted` until M4 gives the Mats Tree its own columns.
  - **The skin-switch declaration** keeps its two Recipe tree surfaces (the window, and the window in test mode with the sample rows, header and Footer); the chrome adds no surface of its own, so `tests/run.lua` gains only the suite. `core/PerfSetup.lua` and `docs/performance.md` are unchanged: the chrome adds no refresh path outside the view's `tree` bracket.
  - **Test note:** the kit answers a frame's height only where a case arms it (`__setGeom`), so the strip case arms the strip before test mode; without it the library tells an offset of 0.
  - **M3 review (2026-12-04, two reviews of 364c1d6/db5dc6d, no blockers; two majors, nine minors, all fixed).** Every `Tip.ShowLines` passes the skin owner NAME (`skin = addonName`; NS.Skin, a facade table, resolved no color), in TreeRows and the same pre-existing mistake in MatsBar, ReagentBadges and RecipeList; the tooltip case pins the Gathered badge color on the Source line. A row's name is bounded (`NS.TreeRows.FitName`: one line, cut before the cells, the pane width kept by `View:Layout` as `view.treeWidth`; the note takes what is left or hides). A repaint under a still pointer re-shows the row's tooltip (`row.tipOn`; `NS.TreeRows.Hide` closes it when its row leaves the list). Docked, the row tooltip's group is `{ main = frame, panels = { pf } }` (a function, nothing written onto pf). Test mode's Footer shows `NS.TestMode.TreeStatus()` (`View:ShowNode(node, status)`). RecipeTree reads `NS.TreeChrome.Art` at call time, so the TOC's "read at call time" stays true. The Reagent label sits over the depth-0 names. The swap mark's tooltip reads `L["Open in the other tree (coming with the Mats Tree)"]` until M4, which restores `L["Open in the other tree"]` (the old key is removed meanwhile: the locale suite rejects an unread key). The comments and Taint Notes now name the library's secure post-hook on UIParent (`SetScale`, `OnSizeChanged`), and TC-07's case pins it. `core/WidgetsSetup.lua`'s comment drops the never-implemented "Test mode in its title" claim rather than building it. The parity case pins `Footer` and `FOOTER`; the degraded case shows a recipe, test mode's rows and a row hover. No finding conflicted.
- **M4 decisions (2026-12-04).**
  - **`chevron-left` waits on D6, as `external-link` and `transfer` do.** Its restore is a write under `libs/`, which this run may not make, so it joins `C.ICONS_PENDING`; the back mark asks for no art and draws `L["‹"]` (the forward mark keeps `chevron-right`, which ships, with `L["›"]` as its glyph). CLAUDE.md's icon line is unchanged and the icon-declaration scan stays green. The marks case reads each mark's `GetArt()` name, or its glyph while the name is pending. The owner's restore commit adds `chevron-left` to the line and takes it out of the table, with the other two.
  - **Surface beyond the interface:** `RT.PinRecipe(recipeID)` (a jump from the Mats tree shows a recipe pinned; `ShowRecipe` still un-pins); `MT.ShownItem()`; the history's `CanBack`, `CanForward` and `Size`; `TreeNav.OpenOther`, `LinkItem` (the mats bar's Shift-click moved here, one copy), `Link`, `CanShowInProfessions`, `ShowInProfessions`, `IsRecipeRow`, `Action` and `OpenMenu`; `NS.TreeChrome.SetMarkEnabled(btn, on)` (both windows' back, forward and swap marks); `Compat.CanOpenRecipe()`.
  - **`NS.TreeView:Create` options:** `nav` ("recipe" / "mats", read by the rows' moves), `noDetail` (the Mats tree's one pane: the rows take the width and there is no right pane), `actOn = "selected"` (the Mats tree's action bar: no stepper, one craft of the selected recipe row while it is learned, `TreeNav.Action`) and `onPaint(view)` (each window repaints its swap and history marks after every paint). `View:SelectedNode()` answers the selected node, else the root.
  - **The hover mark** is the text `Mats tree` / `Recipe tree` in the `link` role, a sibling button at the row's right just inside the fixed cells, above the select button (+ CHROME), shown on the hovered row only when the node has a target (`C.TREE.MARK_W` = 72). No `external-link` art on it until D6 lands (text alone, so nothing to restore twice). Pointer checks compare `IsMouseOver() == true`.
  - **The menu** has no title row; each row carries a `value` key (`other`, `professions`, `link`, `shop`, `track`). The other-tree row's label names the other tree and, disabled, its tooltip says there is nothing to open. Shopping and tracking are offered on a recipe row only (the Recipe tree's root, a Mats tree recipe row) and are disabled where that tree's action bar is (an unlearned Mats tree recipe; the Recipe tree's root always acts, as its action bar does). Show in Professions is offered on any node carrying a learned `recipeID`, a crafted reagent's maker included; the row is absent in combat when the menu opens, and a pick that lands in combat prints `L["Show in Professions waits until combat ends."]`.
  - **The Mats tree:** test mode does not open it; while it is up it shows `NS.TestMode.MatsRoot()` (Copper Bar and four real recipes using it, invented counts) and `MatsStatus()`. It has no remembered open state and its history is session-only (nothing stored but `tree.matsPoint`). Opening the root already current adds no history entry. The root row's Status cell reads `Held: N` and its Uses and Can cells are blank; its row tooltips carry Uses, Status and Can (no right pane). Columns are `C.MATS_COLS` (44 / 80 / 44).
  - **Wiring:** the Recipe tree page's `treeChanged`, the stand-down, the stand-up and a profile switch call `NS.MatsTree.ApplySettings` / `StandDown` beside the Recipe tree's (the shared lock follows at once); test mode's edges call `NS.MatsTree.Refresh`. Diagnostics gains `mats tree shown= item= back= forward=`.
  - **Docs beyond the plan's list:** `docs/compat-layer.md` also gains the M2 rows it lacked (`FrameTime`, `FrameStrata`), so the register's compat count reads 51; `docs/profiles.md`, `docs/performance.md` (the `tree` bracket covers both windows) and the README's mats-bar paragraph follow.
  - **Tests:** the used-in case moved from the Recipe tree to the Mats tree (`tree view: the Mats tree's used-in root ...`), the chrome footer case no longer opens a used-in Recipe tree, and the locale suite's "Mats tree" allow-list gained the three keys that name the Mats tree. Step 2 ran 26 red (the 16 new cases, the moved and updated ones, parity and the four Mats tree skin-switch surfaces).
  - **M4 review (2026-12-04, two reviews of 9f38ef4/5306cd2, no blockers; three majors, nine minors and nits).** Test mode (any static view) acts on nothing through the new moves: `NS.TreeNav.Live(view)` gates the menu, Ctrl-click and Shift-click, the hover mark and `Swap`, and both windows' swap marks are disabled in test mode. The hover mark is sized to its text (at most `MARK_W`), `FitName` reserves its width (`row.markW`) so the name is cut before it and the note hides while it shows; entering it keeps the row's wash and tooltip, a right-click or Shift-click on it is the row's (only a plain click opens the other tree), and `TR.Paint` re-runs it so it follows the row's new node after a scroll. The shared menu is closed through `NS.TreeNav.CloseMenu(view)` from each window's OnHide (Escape, `/tc hide`, the binding, the host's hide, the stand-down) and from `NS.StandDown`; it closes only a menu one of our rows opened. `ShowInProfessions` and `Link` refuse while stood down and the other-tree pick is gated the same way; the degraded `NS.Widgets` gains `CloseMenu` (parity `reached`). `MT.ShowItem`, `RT.ShowItem` and `RT.PinRecipe` take a positive whole id only. Show in Professions is absent while a linked or guild profession is open (`Compat.TradeSkillForeign`; forever-quirks and NAV-6 say so). A Recipe tree item root offers Track and + Shopping list on its maker, live only while it is learned, as its action bar does (one craft from the menu). Nits: the RecipeTree header comment and WidgetsSetup's header are re-wrapped; `MT.ApplySettings` paints the marks itself only while the window is closed. Conflict: both reviews flagged the mark's hover and clicks; the first review's fuller fix (text width, name reserve, routed clicks) was taken over the second's alternative of moving the note's anchor. **Skipped:** the Mats tree sample's rows reading `Compat.ItemName(itemID)`: a real used-in row is named by its recipe (`facts.name`), not its made item, so the item's name would show `Bronze Bar` where the row means `Smelt Bronze`; there is no recipe-name reader in Compat, and TestMode's header already says the English names stand in for the recipes.
- **M5 decisions (2026-12-04).**
  - **US spelling `gray`, not `grey`** (localization-§5; the kit's prose gate fails a British spelling on an authored line): the thresholds are `{ orange, yellow, green, gray, source }`, `C.SKILL_THRESHOLD_FIELDS` keys the same four bands, and the fourth band token is `tc.diffGray`. Every "grey" in this plan's M5 interface and test names reads as `gray` in the code and the suites; LibKa0s-Recipes-1.0's own field was already `gray`.
  - **The band tokens' `follow`:** `tc.diffOrange` → `sem.danger`, `tc.diffYellow` → `sem.statusWarn`, `tc.diffGreen` → `sem.good`, `tc.diffGray` → `sem.unknown` (the nearest library meanings; Ka0s Default draws the game's difficulty colors).
  - **`C.SKILL_THRESHOLD_FIELDS`** is a band → field-name map, shipped `{}`; all four must be named and read as plain numbers, else the library answers. **`Compat.ProfessionSkill`'s fallback** decides "the recipe belongs to the open profession" by the LibKa0s-Recipes-1.0 record's `skillLine` (or `skillLines`) equal to `Compat.OpenProfessionParent()`. **`Compat.ItemUseText`** answers the spell id second, so the card can wait on a description still loading.
  - **Which row draws which card:** only the recipe root (depth -1, a `recipeID`, not used-in) draws the recipe card; an item root (`/tc tree <item>`) and every other row draw the reagent card.
  - **The card header is two lines:** the recipe's name (the recipe's, not the made item's), then `Craft now: N · after sub-crafts: +N`. M3's craft-count line leaves TreeView's source list (and `view.roll` with it); the M3 case is renamed `tree view: a recipe root's craft counts lead its card, not the one-line status`.
  - **Painting:** the card's lines go through the view's pooled line list (`NS.TreeView.PaintLines`, the old `paintSources` body, which the default source list also uses), cached in the view's `srcCache`, so the pane scrolls as before and `View:SourceLines()` reads the card. New view surface: `View:LineButtons()` (the suites click a waypoint or the link) and `TV.WaitForItems(view, ids)` (a detail-only repaint, once, on the next frame, on one of those items' `ITEM_DATA_LOAD_RESULT`; an item also in the model's `pending` set takes the full rebuild instead). RecipeTree passes `detail = function(...) NS.TreeCard.Paint(...) end`, read at call time like its other cross-module calls.
  - **Late data:** a made item whose sell price is uncached is waited on and asked for once a session through a new `NS.TreeModel:Request(itemID)`, which shares the model's own requested set (so no item is asked for twice; the uncached-item case caught a double request). An uncached reagent's name stays the model's (its `pending` set rebuilds the tree). The Use spell waits through `Compat.OnSpellLoad`; its callback repaints only while the selected row's key is unchanged.
  - **Strings:** the reagent card's link reuses M4's `L["Open in the Mats tree"]` (the menu row's key) rather than a near-twin `Open in Mats tree`, and shows only while `NS.TreeNav.Live(view)`. A made item that sells for 0 (no vendor buys it) reads `L["No vendor sell price"]`. A loss reads `-14c` (`L["-%s"]`, money rounded to whole copper; `NS.Format.Money` takes no sign). The gathered line reads `<item>: <its best node, skin or drop by chance>`, else its subtype, and carries that row as its waypoint. `costs.auctionData` is true when the made item or any reagent was priced by Auctionator.
  - **The bar:** `NS.Widgets.BarStyle("row", { showMarkers = true, height = C.CARD.BAR_H })`, `W.Bar(pane, { owner = addonName, style })`, built on the first card that has a bar line and laid over that line (hidden when it is scrolled away); without the library either answers nil and there is no bar (`NS.TreeCard.Bar(view)` nil).
  - **Test mode:** `NS.TestMode.CardSample()` is Bronze Tube with invented thresholds (105 / 125 / 145 / 165), skill 130, two cost rows and invented sell and auction prices; a static reagent row's card reads the sample node alone (name, held and needed, its note), so nothing live is read.
  - **Probe:** the presence rows `C_TradeSkillUI.GetProfessionInfoByRecipeID`, `C_Item.GetItemSpell`, `C_Spell.GetSpellDescription`, `Spell.CreateFromSpellID`, `ContinueOnSpellLoad` (read at `SpellMixin.ContinueOnSpellLoad`: the method lives on the mixin, not on the `Spell` table) and `Auctionator.API.v1`; `PR.RecipeRows()` adds `Recipe info fields` (every `name=type` of `NS.RecipeTree.Current()`'s info) and `Profession skill` (`Compat.ProfessionSkill` for it). `GetChildProfessionInfo().skillLevel` is read through that skill row rather than a presence row (it is a field of an answer, not a global path).
  - **Known limitation added:** the pane's lines never wrap; the Use text is word-wrapped onto lines of `C.CARD.WRAP` (38) characters, and any other long line is cut at the pane's width (superseded the first "one line, cut" wording in the M5 review).
  - **Review fixes (M5 review):**
    - `Compat.OnSpellLoad` calls `Spell:CreateFromSpellID` as the colon method it is (`pcall(S.CreateFromSpellID, S, id)`; the suite's mock asserts its self). TreeCard waits on a Use spell **once a session** per spell, and the load callback queues the repaint for the next frame (`TV.QueueDetail`, TreeView's old `queueDetail`, now public) after its same-row check: the client runs the callback at once for a cached spell, and a repaint inside it rebuilt the card, which waited again, without end. `Compat.ItemUseText` answers nothing (no spell id) without `C_Spell.GetSpellDescription`.
    - The line buttons are `SetWordWrap(false)`, `SetMaxLines(1)`, and a line with an action takes the skin's `link` text role (else `body`). The pane is registered once with `NS.SkinPaint`, so a skin switch rebuilds the card's lines (the threshold escapes). The escapes stay built from `NS.SkinColor`: LibKa0s's `W.Escape` that one review named is IconBrowser's internal seam (`lib.__window`, "not a published member"), so it is not used.
    - `view.cardWaiting` is dropped by a Select of another row, a rebuild, a sample and a clear.
    - `Compat.ProfessionSkill` answers nil in a linked or guild view (both reads: whether `GetProfessionInfoByRecipeID` follows the viewed player is unverified, so the conservative answer hides the skill) and for a skill of 0. `recipesThresholds` treats yellow or gray at 0 or below as no record and clamps orange to yellow. The card hides the chance while the skill is below orange (the recipe cannot be learned yet); `SkillUpChance` itself is unchanged.
    - The auction line's value is the sale net of the house's cut (`C.PRICES.AUCTION_CUT = 0.05`; the deposit is not counted) and reads `L["Auction (after cut): %s · %s"]`. Singular keys `L["Profit: %d reagent has no price"]` and `L["Used in %d recipe, %d known"]`; the chance's percent is in its key, `L["Skill-up chance: %d%%"]`. Test mode's card header is `Compat.ItemName(4371)`, English until cached. `Compat.ItemSellPrice` reads under pcall.
    - Skipped: `Compat.AuctionatorLoaded` stays as the plan's interface lists it (tested in `test_prices`) with no card caller, because Review Focus 4 and the spec want the same "No auction data" with Auctionator absent or unscanned. The second `NS.Craft:Possible` per rebuild is not cached again: Craftability memoizes Evaluate and Possible per bag generation, so the card's call is a lookup.
  - **Tests:** Step 2 ran 27 red (the 16 recipe-card and five prices cases, the probe, test-mode, tree-model and renamed tree-view cases, and both parity cases). `.luacheckrc` gains `C_Spell`, `Spell` and `Auctionator` as read globals.
- **M6 decisions (2026-12-04).**
  - **Leading fixed columns in the chrome.** `Chrome:SetColumns` lays the fixed columns after the flex column right to left (unchanged for both trees), any fixed columns before it left to right from the region's left edge, and the flex label from its column's `inset` (default: a tree row's depth-0 name). The shopping list's columns are `{ check (20, no label), Item (flex, inset = box + gap + icon + gap), Need (44), Price (64) }`; the region's width is the rows' (`WIN.WIDTH - 2 - 2 * TREE.PAD`), and the row cells sit right to left as the labels do.
  - **The row:** the name is the item alone (v0.1.0's `<item> ×n` moves its count into the Need cell, a plain number); the Price cell is the row's total (price × n), empty on an unsold row; the note under the name keeps the recipes it is for (or "not sold here"). The box is painted through `NS.SkinPaint(r.check, NS.Skin.Checkbox)` and its hover is the row's (the row's wash and tooltip stay up while the pointer is on the box).
  - **The tooltip** is titled by the item's name and reads `Need`, `Each` (the price per item), `Price` (the row's total), or `not sold here` on an unsold row, then one `For <recipe>` line per recipe it is for (all of them; the note cuts at two). An unsold entry now carries its `for` list so its tooltip names its recipes too. A repaint under a still pointer refreshes the tooltip.
  - **Height:** the window's height is read from the chrome (`titleBar:GetHeight()`, the skin's `title.height`) plus `TREE.HEADER_H`, the rows, `TREE.ACTION_H` and the Footer. `C.SHOP_WINDOW` loses `TITLE_H` (D7: its register row is removed from `docs/ARCHITECTURE.md`) and the unused `INSET`, and gains `COL_CHECK`, `COL_NEED`, `COL_PRICE`. The window no longer calls `S.Panel`: the chrome paints the shell (`S.Shell`, `S.Header`).
  - **Surface:** `SW.Chrome()` (the interface) and `SW.Hint()` (the action bar's hint, read by the suite). The chrome builds its hidden test strip as for every window; the shopping list has no test-mode sample, so it never shows. No new skin-switch surface: the existing "the shopping window" entry covers the chrome. The degraded-load parity case opens the shopping list and reads its title.
  - **Test note:** the kit's frames record no anchors (only paint regions do), so the action-bar case checks the buttons' parent and the hint's anchor rather than the bar's y offset. Step 2 ran the four new cases red.
- **M7 decisions (2026-12-04).**
  - **One item tooltip, in `NS.Tooltip`.** Owner ruling 8's fill is shared by the slots and the tree rows: `NS.Tooltip.ShowItem(el, itemID, extras, group)` (Own, SetItemByID or `Loading item N` with the item asked for, `extras(wrote)`, Show, place), `NS.Tooltip.HideItem(el)` (HideFor) and `NS.Tooltip.WroteBlock(tip, itemID)` (the block's mark). It places through `Tip.PlaceOr(tip, el, "body", group)`, which is PlaceBeside with the library's never-unplaced fallback, else `Tip.PlaceBeside`.
  - **The click hints are three lines** (`Click: Mats tree`, `Shift-click: link`, `Alt-click: hide`) in `gtip.muted` (the hint token). The combined v0.1.0 key and the flyout's header keys go.
  - **The block-off lines** reuse M5's `Used in %d recipe, %d known` / `Used in %d recipes, %d known` rather than a near-twin parenthesized key, read `Used in no recipe` for none, and are skipped in combat until the recipe index is built (the tooltip block's rule). `Held: N` is the slot's own count (the sample's in test mode).
  - **The tree's item rows** (`NS.TreeRows.IsItemRow`): any node with an item except the Recipe tree's recipe root (depth -1, a recipe, not used-in) and a Mats tree recipe row. Their extras (`NS.TreeRows.ItemExtras`): `Need N · Have N` (`Need ? · Have N` for an unknown need; the Mats tree's mat root `Held: N`), then the note and the Source pair in its badge token only while the block is off, then the row's click hints in `gtip.muted`.
  - **The category buttons show no tooltip**, as in v0.1.0 (hovering one opens its flyout); ruling 8's "keep the Ka0s tooltip" is read as "not switched to the item tooltip".
  - **Out of combat only** gates the hover open; the click mode still toggles in combat (nothing protected), and a flyout already open stays.
  - **A vertical bar's flyout** turns `FlyoutLayout`'s shape sideways: the first column is the one next to the button, so a column of six becomes a row of six running away from it, and rows of four become columns of four. `FLY_PAD` is 4.
  - **Suite seams:** `NS.MatsBarBar.SlotOffset(slot)` (pixels from the button) and `NS.MatsBarSlot.Info(button)`, because the kit's frames record no anchors and the slot's side table is private.
  - **The look:** the count at `C.MATS_BAR.COUNT_SIZE` (12) and the label at `LABEL_SIZE` (10), through `S.HudFontSize(size, true)`, flags `FROM_SKIN`, the shadow from the skin, then `S.HudTextColor` / `S.HudLabelColor`, all under `NS.SkinPaint` (S.HudFont is not recorded); `S.IconBorder(icon, { hud = true })` once at build (the library records it). The backdrop is a WHITE8X8 fill with a 1 px edge in `bar.bg` / `bar.border` through `NS.Skin.Color`, under `NS.SkinPaint`, shared by the bar and the flyout (`NS.MatsBarSlot.Backdrop`); with neither token readable (the degraded facade) no backdrop is set. The grid's row names take the slot label's look (`NS.MatsBarSlot.LabelLook`).
  - **Refill:** `GET_ITEM_INFO_RECEIVED` refills the hovered slot (ruling 8), and the bar's repaint (its `ITEM_DATA_LOAD_RESULT` path among others) refills it too, so either arrival event fills a `Loading item N` tooltip.
  - **Review fixes (2026-12-04).** The extras of `NS.Tooltip.ShowItem` are kept per owning element (weak-keyed, dropped by `HideItem` and the stand-down) and appended again from the Item post call (or the `OnTooltipSetItem` fallback) on a refill the client runs on its own, so a `TOOLTIP_DATA_UPDATE` refresh no longer drops them; ShowItem's own fill still appends them itself after every post call, so on the first fill the click hints stay last even after another addon's post call (on a refresh they follow the block but precede a later-registered addon's lines). Without TooltipBlock, `WroteBlock` answers from the fallback's own record of its last write (dropped at the start of each fill). A single extra line wraps unless it sets `wrap = false` (the slot's three click hints do); the hints are literal `L[...]` lookups. An uncached item is asked for once a session through `NS.TreeModel:Request` (which also skips a failed load). The slot's count and label sit on an overlay frame two levels over the slot, above the icon edge's holder, as ConsumableMaster's MacroBarButton does. The backdrop's edge reads `S.BarBorder(nil, true, 1, true)`: a real style through LibSharedMedia at the skin's size, `Solid` flat at its size, and None (the degraded facade too) or an unknown name one flat pixel snapped through LibKa0s-Core's `PixelSize`. In combat, in hover mode, a hover on a category other than the open one does not call `Hover(self, true)`, so the open flyout closes after its grace as if the pointer had left (chosen over an immediate `Close`, which would snap it shut while the pointer crosses a neighbor). `SL.Refill` checks `IsVisible`. New seams `NS.MatsBarBar.SlotPlace(slot)` (corner, x, y) and `OpenKey()`. LibKa0s-Tooltip-1.0's `__ka0sTip` record on GameTooltip is a register row in `docs/ARCHITECTURE.md`. Process note for M8: owner-ruling plan and spec edits land as their own `docs(plan)` / `docs(spec)` commit before the feature commit (cdd3ca8 bundled ruling 8's; not rewritten).
  - **Tests:** the ruling 8 tree rows case lives in `test_tree_chrome.lua`, beside its fixture. Retired: "the flyout lists the category's items under its header and hint", "the flyout grows to fit its header and a wrapped hint" and "a slot's tooltip opens beside the whole bar ..." (its group checks moved into the ruling 8 slot case). The tree chrome's "every row has a tooltip" and "a repaint under a still pointer" cases follow ruling 8. The drag strip case reads the strip's own label, because the bar's frame is built at OnEnable, before a spy could go in. Step 2 ran 14 red, plus the locale allow-list case.
- **M8 decisions (2026-12-04).**
  - **The docs sync** found the docs in step with the code apart from five items, fixed in 917979c: ARCHITECTURE's Overview still opened "v0.1.0 holds every surface" and linked only the v0.1 spec and plan; its Known Limitations named only the dock mark's D6 fallback (the swap mark's `‹›` for `transfer` and the back mark's `‹` for `chevron-left` were missing, though `C.ICONS_PENDING` holds all three); `scope.md` had no Mats tree and said "All of it ships in v0.1.0"; the README's skill-bar FAQ said the skill is read from the open profession (it is read for the recipe's own profession where `GetProfessionInfoByRecipeID` exists); the README's test mode line left out the card and the Mats tree samples. No comment citation failed to resolve (the Blizzard paths in comments cite wow-ui-source; `settings/SchemaRows.lua` is Drop Watcher's, named as history). Reported, not changed: `Compat.PlainBool` has no caller outside `core/Compat.lua` and no `compat-layer.md` row (a dead-export candidate). The README de-AI pass covered the two changed sentences.
  - **`docs/test-cases.md` and the badge** were already current at 578 (M7 regenerated them); regenerating changed nothing.
  - **The standards audit and the principal review were not run by this run.** Both are subagent skills (`dev-copilot:wow-standards-audit`, `dev-copilot:review`) and the workflow's M8 worker has no subagent tool, and the skill forbids doing the audit in the main thread. They are owed before the owner's merge go-ahead; every milestone M1 to M7 had its own two reviews. No register row was added. The existing `docs/audits/2026-12-04/` and `docs/reviews/2026-12-04/` bundles are v0.1.0's (2a99773) and are frozen: a same-day v0.2.0 run needs a distinct directory (the owner's call; e.g. `2026-12-04-v0.2.0/`).
  - **M8 review fixes (2026-12-04).** Both M8 reviews found Step 5 ticked and the *Release prep* row marked done although neither the audit nor the review ran, so the resume rule would never return to it. Step 5 is unticked and marked owed, and the row reads `[~] partial`; nothing else in the release changes, since the release commit stands on the per-milestone reviews until the two passes run. The README Version History row now opens with the rename (the docked tree is now the Recipe tree; the 0.1.0 row stays as history), names the shopping list among the windows in the Ka0s look, states owner ruling 8 as every item row in both trees (reagents and mats) plus the bar's mats, and says the D6 marks show D, ‹› and ‹ in place of their icons (not "letters"); the test-mode sentence puts the card in the Recipe tree only. `docs/testing.md`'s `test_tree_chrome` row no longer says the swap mark is disabled while `transfer` is pending. The release record's ANALYSIS.md action 2 records that `test_vendor_sync` was run against the real LibKa0s checkout (a scratch suite outside `tests/` passing `sibling`; all three cases PASS), and a new action 4 reconciles the record's 580/3 with the badge's 579: 579 runnable cases plus the declared diagnostics skip, less two environment skips. RESULTS.md is not hand-edited (the runner regenerates it whole).
  - **Smoke:** every row Step 3 lists was present; the Index names each theme and TREE-5 is retired. The *Pending sign-off* table gains `Every v0.2.0 check`, and the line under the Index names when MATS, NAV and CARD arrived.
  - **A version-agreement test first (9181b09).** `test_loadorder.lua` gains "toc: one version everywhere: the TOC, NS.version, the suite's metadata and the README's newest Version History row", committed green at 0.1.0 before the gate so the release bundle carries it; the bump then went red on the README row alone (expected 0.1.0, got 0.2.0) and green once the TOC, `core/Namespace.lua` and `tests/wow_mock.lua` moved. Badge and `docs/test-cases.md` 579.
  - **One battery run, not two.** Step 7's gate (`run-automated-tests.sh --release 0.2.0`, Forever profile) is the release record, so Step 8 wrote its `ANALYSIS.md` and the watch-list disposition rather than running the battery again (a second run for one version forks the trend line). The manifest's `addonVersion` reads 0.1.0 because the gate runs before the bump; `release` reads 0.2.0. Two new skips: `test_vendor_sync`'s payload comparisons need `../LibKa0s`, which a worktree under `#Worktrees/` lacks; re-run it from the main checkout before the merge.
  - **The preview re-look was not asked.** The bump's Step 1b asks the owner; this run cannot ask, and ruling 5 removed the hold point, so the bundle records *Refreshed* as the run's own re-look (seven commits since `v0.1.0` touched `modules/TestMode.lua`; every v0.2.0 surface has a sample), marked not asked, for the owner to confirm.
  - **The Version History row** has five highlights plus a "Known gap" line for D6 (the dock, swap and back marks show `D`, `‹›` and `‹` until their icons are restored); owner ruling 8 is the highlight "its mats and the trees' reagent rows show the game's own item tooltip". The smoke row TREE-20's footer version reads `v0.2.0`.
  - **The commit is `Release v0.2.0`** although the WoW bump overlay never commits: the owner's "0.2.0" (ruling 5) and Step 9 ask for it. No tag.
- **File splits:**
  - rows leave `TreeView.lua` for `TreeRows.lua`;
  - slots leave `MatsBar.lua` for `MatsBarSlot.lua`;
  - `TreeWindow.lua` and `TreePanel.lua` merge into `RecipeTree.lua`, and `TreePanel.lua` is deleted;
  - `Compat.lua` stays one file (about 680 lines after M5).

## LibKa0s API used (verified at v1.127.0)

Read with `git -C /mnt/d/Profile/Users/Tushar/Documents/GIT/LibKa0s show v1.127.0:<path>`. W = `docs/api/Widgets/version-31.4.7.18.3.8.8.7.4.2.2-docs.md`, S = `docs/api/Skin/version-18.1.28.11.20.19.2.1.21.1.4.9-docs.md`, T = `docs/api/Tooltip/version-2-docs.md`.

| Call | Where documented |
|---|---|
| `W.HeaderButtons(bar, spec)`: `extras`, `companion`, `close`, `makeClose`, `settingsTip`; answer `hb.extras`, `hb.order`, `hb.right` | W, "`HeaderButtons(bar, spec)`, `HeaderButton(parent, spec)`, `HEADER`, `HEADER_STRINGS` (Since `WidgetsHeader` 1)" |
| `btn:SetArt(icon, texCoord)` | W, "The crop: an extra's `texCoord`, `btn:SetArt(icon, texCoord)`, `btn:GetArt()` (Since `WidgetsHeader` 3)" |
| `btn:SetShownState(on)`, `hb:Relayout()` | W, "The shown flag: … (Since `WidgetsHeader` 3)" |
| `btn:SetTint(token)` | W, "`btn:SetTint(token)`, `btn:GetTint()` (Since `WidgetsHeader` 4)" |
| `W.Footer(parent, opts)`, `foot:SetLeft`, `foot:SetRight`, `FOOTER.HEIGHT` (through `NS.MakeFooter`) | W, "`Footer(parent, opts)` and `lib.FOOTER` (Since 27)" |
| `W.TestStrip(parent, opts)` with `dock = "title"` | W, "The test-mode strip" and "The strip's docking: `opts.dock` and `DockTestStrip(strip, spec)` (Since 27)" |
| `W.ContextMenu(anchor, rows, opts)`, rows `title`, `divider`, `disabled`, `tooltip` | W, "What changed at version 21.5.12.6.6.4: the shared menu opens for a host" and the *Lib-level surface* table |
| `W.Bar(parent, opts)`, `W.BarStyle`, `bar:SetValues{ value, max, markers, color, text }` | W, "The data bar" → "`lib.Bar(parent, opts)` → `bar`" |
| `W.DragHandle(parent, spec)` `label` | W, "The unlocked drag handle" |
| `S.TitleBar(bar, { text, place })`, `S.SortHeaderBar(bar, { texts })`, `S.ListRow(row, state)`, `S.IconBorder(frame, { hud = true })`, `S.HudFont(fs, opts)`, `S.Panel`, `S.Shell`, `S.Header`, `S.Text` | S, "Primitive reference" |
| tokens `title.height`, `list.header.bg`/`.text`, `list.stripe`, `list.hover`, `list.sel`, `icon.tint`, `icon.dim`, `icon.border`, `hud.text`, `hud.label`, `bar.bg`, `bar.border` | S, "Token reference" → "Window", "Lists and cards", "HUD" |
| `Tip.ShowLines(el, title, lines, kind, opts)`, `Tip.HideFor` | T, "What changed at this version" and *Lib-level surface* |

---

## M1: Rename — Recipe Tree and Mats Tree (spec 2)

Strings, docs and the binding label change. No behavior, file name, module name or schema path moves; those move in M2.

**Files:**
- Modify: `locales/enUS.lua`. Every key that names the recipe-down tree says "Recipe tree". Keys about the mat-up direction (the bar's click hint, the used-in roll-up) say "Mats tree". "Sources: open the mats tree" becomes "Sources: open the Recipe tree".
- Modify: the call sites of those keys in `modules/TreeWindow.lua` (title, binding label `L["Toggle Recipe tree"]`, its tooltip), `modules/TreePanel.lua` (title), `modules/ReagentBadges.lua` (button `L["Recipe tree ›"]`), `modules/Tooltip.lua`, `modules/Tracker.lua`, `settings/Pages.lua` (page "Recipe tree", the `tree.*` row labels and descriptions), `settings/Slash.lua` (help), `settings/General.lua`, `core/SkinSetup.lua` (the skin row's description), `Bindings.xml` (comment).
- Modify (docs): `README.md`, `docs/ARCHITECTURE.md`, `docs/module-map.md`, `docs/settings-panel.md`, `docs/slash-dispatch.md`, `docs/data-flow.md`, `docs/scope.md`, `docs/common-tasks.md`, `docs/debug.md`, `docs/smoke-tests.md` (theme TREE becomes "Recipe tree"; row texts follow).
- Modify (docs, finishing M0's ripple): `README.md` Usage (the line "A reagent counts as Vendor when someone sells it without a limit, else Crafted …, else Gathered" becomes the shipped order: crafted, then gathered by a profession, then an unlimited vendor, then a drop or container, then a limited vendor only when it is the only source), and any `docs/data-flow.md` or `docs/scope.md` wording that still gives the vendor-first order. `docs/smoke-tests.md` gains **BADGES-6** (a herb reagent such as Peacebloom or Earthroot reads Gathered even where a vendor sells it in limited stock; an unlimited-vendor mat still reads Vendor).
- Test: `tests/test_locale.lua`, `tests/test_keybinds.lua`, and every suite asserting an old string.

**Interfaces:** none new. Consumers read the same keys under their new text.

- [x] Step 1: write the failing tests.
  - `test_locale.lua` "locale: \"Mats tree\" names only the used-in tree": walk the raw locale table; every key matching `[Mm]ats tree` is in the test's allow-list `{ "Click: Mats tree · Shift-click: link · Alt-click: hide", "Used in %d recipe · %d known", "Used in %d recipes · %d known" }` (adjust the list only to the used-in direction), and `L["Recipe tree ›"]` exists.
  - `test_keybinds.lua` "keybinds: the binding keeps TradeCraftToggleTree and reads Toggle Recipe tree": `_G["BINDING_NAME_CLICK TradeCraftToggleTree:LeftButton"] == NS.L["Toggle Recipe tree"]`.
  - `test_slash.lua` "slash: help names the Recipe tree": the help lines contain "Recipe tree" and no "Mats tree" for `show`/`hide`/`toggle`/`tree`.
- [x] Step 2: run the gate. Expect these three to FAIL.
- [x] Step 3: make the string and doc edits. In the docs, rename the theme and describe each surface by its new name. The roster row is left alone (D5). Fix the README classification line and add BADGES-6 (M0's ripple), then `grep -n "Vendor when" README.md docs/*.md` finds no vendor-first wording.
- [x] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean. Regenerate `docs/test-cases.md` and the badge.
- [x] Step 5: commit `refactor(rename): Recipe Tree and Mats Tree in every string, binding label and doc`.

## M2: One Recipe Tree window, two placements, and its ingress (spec 6)

**Files:**
- Create: `modules/RecipeTree.lua` (`git mv modules/TreeWindow.lua modules/RecipeTree.lua`, then fold in `modules/TreePanel.lua`'s selection callback and edge anchoring). Delete `modules/TreePanel.lua`. It keeps the binding button and `NS.BINDINGS` at file scope, so its TOC line stays in `# Modules`, before `# Settings`.
- Modify: `TradeCraft.toc` (drop TreePanel, rename TreeWindow).
- Modify: `core/Constants.lua`. `C.RECIPE_TREE = { NAME = "TradeCraftRecipeTree", DOCK_W = 520, FLOAT_W = 640, FLOAT_H = 480, GAP = 2 }` replaces `C.TREE_WINDOW` and `C.TREE_PANEL`, and `C.BRAND_SHORT = "TradeCraft"` is used (added in M1 for ruling 6; the brand in every window and HUD title, owner ruling 1; `C.BRAND` stays "Ka0s TradeCraft" for the settings page).
- Modify: `core/Compat.lua` (`Compat.FrameStrata(frame)`: `GetFrameStrata` under the guard, `"MEDIUM"` when it cannot be read), `locales/enUS.lua` (the dock mark's three tooltips, the lock mark's `L["Lock or unlock the window"]`, and the `tree.locked` row's label and description).
- Modify: `core/Bus.lua` (`TREE_OPEN` → `TREE_TOGGLE`), `modules/ReagentBadges.lua` (sends `TREE_TOGGLE`), `core/LauncherSetup.lua`, `settings/Slash.lua`, `core/TradeCraft.lua`, `modules/Diagnostics.lua`, `modules/TestMode.lua` callers (`NS.TreeWindow`/`NS.TreePanel` → `NS.RecipeTree`), `settings/Pages.lua` (`tree.dock` label "Dock beside the Professions window", description says the dock mark and dragging the title bar also set it; the new `tree.open` bool row with `skipRender = true`; the new drawn `tree.locked` bool row, "Lock the tree windows"), `defaults/Profile.lua` (`tree.open = true` and `tree.locked = false` in the `tree` defaults).
- Modify (every other caller of the old modules, found by `grep -rlE "TreeWindow|TreePanel|TREE_OPEN|TREE_WINDOW|TREE_PANEL"` outside `libs/`, `tests/_kit/` and the frozen bundles): `modules/MatsBar.lua` (`ClickItem` calls `NS.RecipeTree.ShowItem(id, "usedIn")` until M4 moves it), `modules/TreeView.lua` (references and comments), `core/PerfSetup.lua` (the `tree` bracket comment names `modules/RecipeTree.lua`), `core/WidgetsSetup.lua` (comments), `Bindings.xml` (comment).
- Modify (docs): `docs/performance.md` (the `tree` bracket: one Recipe Tree window, either placement), `docs/slash-dispatch.md`, `docs/testing.md`, `docs/forever-quirks.md` (module names).
- Modify: `CLAUDE.md` (icons line gains `external-link`), `libs/LibKa0s/media/icons/external-link.tga` (restored from the tag, D6).
- Test: `tests/test_recipe_tree.lua` (replaces `test_tree_window.lua`; the "tree panel:" cases move here from `test_tree_view.lua`), `tests/run.lua` (list, `Kit.skinSwitch` surface names), `test_bus.lua`, `test_reagent_badges.lua`, `test_disabled.lua`, `test_launcher.lua`, `test_slash.lua`, `test_settings.lua` (or wherever the schema-row count lives: the new row), and the callers the grep finds: `tests/perf.lua` (the `treeRefresh` and `treeBuild4` scenarios call `NS.RecipeTree.Refresh`/`ShowRecipe`), `tests/test_perf.lua`, `tests/test_loadorder.lua` (asserts `modules/RecipeTree.lua` before `settings/General.lua`), `tests/test_surface_parity.lua` (`NS2.RecipeTree.Toggle`), `tests/test_test_mode.lua`, `tests/test_tree_model.lua`, `tests/test_tree_view.lua`, `tests/test_matsbar.lua`, `tests/test_keybinds.lua`.
- Done check: after Step 3 the same grep finds the old names only in the frozen bundles and the plans.

**Interfaces:**
- Consumes: `NS.TreeView:Create(parent, opts)`, `view:SetRoot`, `view:ShowNode`, `view:Clear` (unchanged); `Compat.RightEdgeTabs(pf, skip)`, `Compat.ProfessionsFrame()`, `Compat.RegisterCallback`.
- Produces:

```
NS.RecipeTree (RT)
RT.Show() -> boolean            RT.Hide()            RT.Toggle() -> boolean       RT.IsShown() -> boolean
RT.ShowRecipe(recipeID) -> boolean        -- follows the selection again; writes tree.open = true
RT.ShowItem(item, mode) -> boolean        -- id or link; pins (stops following); mode "usedIn" kept until M4 moves it
RT.ToggleFromButton(recipeID) -> boolean  -- TREE_TOGGLE's subscriber: shown, following and Current() == recipeID -> Hide, else ShowRecipe
RT.Placement() -> "docked" | "floating"   -- docked = tree.dock and follower:IsVisible()
RT.Float()  RT.Dock()                     -- write tree.dock through NS.SetByPath, then re-place
                                          -- (Float: at the current screen spot; Dock with pf closed: stays put, docks on the host's next show)
RT.IsFollowing() -> boolean   RT.Current() -> recipeID|nil   RT.ShownItem() -> itemID|nil
RT.Frame()  RT.View()  RT.Follower()  RT.Offset() -> px   RT.ApplySettings()  RT.StandDown()  RT.HookItemClicks()
RT.TOGGLE_BUTTON = "TradeCraftToggleTree"
NS.MSG.TREE_TOGGLE = "Ka0s_TradeCraft_TreeToggle"   -- payload recipeID
profile.tree.open   -- bool schema row, default true, skipRender; one writer (RT), through NS.SetByPath
profile.tree.point  -- the floating drop point (drag-only, unchanged writer: RT's drag stop)
profile.tree.locked -- bool schema row, default false, drawn on the Recipe tree page; the lock mark and the row write it
                    -- through NS.SetByPath; read by both tree windows (M4's Mats Tree too)
```

- [x] Step 1: write the failing tests in `tests/test_recipe_tree.lua`.
  - "recipe tree: one frame, a child of UIParent in both placements": `RT.Frame():GetParent() == UIParent` docked and floating; `RT.Frame():GetName() == "TradeCraftRecipeTree"`.
  - "recipe tree: docked anchors past the side tabs at ProfessionsFrame's right edge; there is no edge tab": with a fake 30 px side tab, TOPLEFT is at pf TOPRIGHT x = 30 + GAP; `RT.Tab == nil`.
  - "recipe tree: never writes to ProfessionsFrame": the moved v0.1.0 case, extended with a float, a dock and a pf hide/show.
  - "recipe tree: the Recipe tree button toggles it and remembers": `TREE_TOGGLE(id)` → shown, `NS.GetSetting("tree.open") == true`; again → hidden, `tree.open == false`; pf hide+show → stays hidden. The writes go through `NS.SetByPath` (spy).
  - "recipe tree: the button shows this recipe when the tree shows another root": pin it with `ShowItem(item)`, then `TREE_TOGGLE(id)` → still shown, `Current() == id`, following; showing recipe A, `TREE_TOGGLE(B)` → shows B.
  - "recipe tree: tree.open is a schema row, default true, drawn by no control": the row exists with `skipRender == true`, the defaults hold `true`, and the Recipe tree page builds no control for it.
  - Review Focus 1: "recipe tree: docked hides with ProfessionsFrame and returns on its next show only when left open; floating stays". Open docked, fire the follower's OnHide → hidden and `tree.open` still true; OnShow → shown docked. Float it, fire OnHide → still shown.
  - "recipe tree: Escape (a plain hide) remembers closed": floating, `RT.Frame():Hide()` → `tree.open == false`.
  - "recipe tree: Escape while docked closes both and keeps it open for next time": docked; pf hides first (the follower's quiet hide), then `RT.Frame():Hide()` is a no-op → `tree.open == true`. Reversed order in the same frame (the tree's Hide, then pf's) → `tree.open` still true. pf show → shown docked.
  - "recipe tree: Placement reads the follower's visibility, not its shown flag": `tree.dock == true`, pf hidden (the follower's `IsShown()` still true) → `Placement() == "floating"`.
  - "recipe tree: dragging the docked title bar floats it where it was": OnDragStart → `tree.dock == false`, its point is relative to UIParent at the old left/top.
  - "recipe tree: the dock mark docks and undocks": docked, `hb.extras.dock` click → floating at its current screen spot, `tree.dock == false`, crop `{ 1, 0, 1, 0 }`; click again → `tree.dock == true`, anchored to pf, crop default. `GetArt() == "external-link"` in both, and the tooltip follows the state.
  - "recipe tree: docking with the Professions window closed stays where it floats and docks on the next show": floating, pf hidden, click the mark → `tree.dock == true`, the point unchanged, `Placement() == "floating"`, the tooltip is the "docks when it opens" line; pf show → docked.
  - "recipe tree: the binding opens it floating while the Professions window is closed, writing no tree.dock; Professions opening then docks it" (`tree.dock` stays true; the follower's OnShow re-places it docked).
  - "recipe tree: lock mark present; locked blocks drag-to-float and moving": `hb.extras.lock` exists with `GetArt() == "unlock"`; clicking it writes `tree.locked = true` through `NS.SetByPath` (spy) and flips the face to `"lock"`; while locked, OnDragStart on the docked title bar leaves it docked (`tree.dock` unchanged) and on the floating one starts no move (`IsMovable()` false, the point unchanged); the dock mark still docks and undocks; unlocked again, both drags work.
  - "recipe tree: strata is ProfessionsFrame's while docked and HIGH while floating".
  - "recipe tree: follows RECIPE_SELECTED; ShowItem pins it until ShowRecipe".
  - The v0.1.0 window cases, renamed: show/hide/toggle, `/tc tree <id>`, refused while disabled, the drop point, HIGH strata (floating) and UISpecialFrames, stood down hides and unregisters.
  - Update the callers' suites listed under Files (perf scenarios, load order, surface parity, test mode, tree model, tree view, mats bar, keybinds) to `NS.RecipeTree`.
- [x] Step 2: run. Expect FAIL (`NS.RecipeTree` is nil).
- [x] Step 3: implement as *Builder decisions* says.
  - The follower is `CreateFrame("Frame", nil, pf)`, sized 1×1, its scripts calling `RT.OnHostShown(true|false)`. Its OnHide stamps the frame it ran in (`GetTime()`), for the Escape rule.
  - The quiet hide sets a local flag around `frame:Hide()`, and the window's OnHide writes `tree.open = false` (through `NS.SetByPath`) only when that flag is clear and the host is not going away in the same frame.
  - The edge re-read keeps v0.1.0's "now and next frame" on every host show.
  - The dock mark is a `HeaderButtons` extra `{ key = "dock", icon = "external-link", tip = …, onClick = … }` (a catalog name, not `NS.Icon`).
  - Rename the perf scenarios and the `PerfSetup` comment to the Recipe Tree.
- [x] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [x] Step 5: docs and smoke.
  - `ARCHITECTURE.md`: Overview; Taint Notes (follower frame, nothing hooked on ProfessionsFrame); Known Limitations (the collapse tab is gone); bus row `TREE_TOGGLE`; deviation **TC-06 retired**: its register row is removed, because the tree windows now carry the standard lock mark (owner ruling 3).
  - `module-map.md`, `schema.md` (`tree.locked` as a drawn `bool` row, default false, shared by both tree windows; `tree.open` as a `bool` row with `skipRender`, default true, written through `NS.SetByPath` by its one writer `modules/RecipeTree.lua`; the Writers section's `tree.point` writer renamed; session state loses the collapse), `data-flow.md`, `settings-panel.md` (the row is not drawn), `performance.md` (the `tree` bracket).
  - `smoke-tests.md`:
    - retire TREE-5 (collapse tab; the number is never reused);
    - update TREE-1, TREE-6 and TREE-12;
    - add **TREE-13** (`Recipe tree ›` opens and closes the tree and the choice survives closing the Professions window and `/reload`), **TREE-14** (drag the docked title bar → it floats where dropped; the dock mark returns it, and clicked again undocks it; `/reload` keeps the placement), **TREE-15** (docked clear of ForeverCore's and WhatsTraining's tabs, with no ‹ tab; open the character pane with Professions open: the pushed panel and the side tabs are not covered by the docked tree), **TREE-16** (the binding with the Professions window closed opens it floating; opening Professions then docks it; also the lock mark: locked, the floating tree does not move and the docked one does not drag off to float, and the dock mark still works; the lock survives `/reload`) and **TREE-21** (Escape with both windows open closes both; reopening Professions brings the tree back).
- [x] Step 6: regenerate test-cases and the badge, then commit `feat(tree): one Recipe Tree window, docked or floating, opened by its button with the open state remembered`.

**TC-07:** not yet (the tree still draws its host footer). It retires in M3.

## M3: Ka0s window chrome on the tree view (spec 3, 4)

**Files:**
- Create: `modules/TreeChrome.lua` (the shared window chrome), `modules/TreeRows.lua` (row build and paint, out of `TreeView.lua`).
- Modify: `modules/TreeView.lua`. It takes columns, an optional detail pane and an action bar. The old footer band goes: the stepper, Track and + Shopping list move to the action bar, and the roll-up moves to the chrome's Footer.
- Modify: `modules/RecipeTree.lua` (builds through `TreeChrome`; one title, `TradeCraft - Recipe Tree`, in both placements), `core/Constants.lua` (`C.TREE.COL_SOURCE = 72`, `COL_HAVE = 56`, `ACTION_H = 26`, `HEADER_H = 20`; delete `TITLE_H`, read `title.height` through `S.TitleBar`'s `place`, D7), `locales/enUS.lua` (column titles, `L["v%s"]`, row tooltip lines), `TradeCraft.toc`.
- Modify: `CLAUDE.md` (icons line gains `transfer`, which the disabled swap mark draws from this milestone on) and `libs/LibKa0s/media/icons/transfer.tga` (restored from the tag, D6).
- Modify: `core/PerfSetup.lua` and `docs/performance.md` only if the chrome adds a refresh path outside `RT.Refresh` (it should not; the `tree` bracket stays the one key).
- Modify: `docs/ARCHITECTURE.md`, which **retires TC-07**: the register row goes, and the Taint Notes say why the watch cannot reach ProfessionsFrame. LibKa0s#132 stays open as a library issue but no longer gates anything here.
- Test: `tests/test_tree_chrome.lua` (new), `tests/test_tree_view.lua` (footer cases move to the action bar), `tests/run.lua` (`Kit.skinSwitch`).

**Interfaces:**
- Consumes: `NS.Widgets.HeaderButtons`, `NS.Widgets.TestStrip`, `NS.MakeFooter(parent)`, `NS.Skin.TitleBar`, `NS.Skin.SortHeaderBar`, `NS.Skin.ListRow`, `NS.Skin.Shell`, `NS.Skin.Header`, and `Tip.ShowLines` through a file-local `local Tip = LibStub("LibKa0s-Tooltip-1.0", true)` in `TreeRows.lua` (the pattern `MatsBar.lua` uses; there is no `NS.Tip`), nil-safe without the library.
- Produces:

```
NS.TreeChrome.Build(f, spec) -> chrome
  spec = { title = string, owner = addonName, close = fn, companion = bool|nil,
           extras = { HeaderButtons extra specs }, columns = { { key, title, width = px|nil (nil = flex), justify } },
           actions = bool, testText = string, onDragStart = fn|nil, onDragStop = fn|nil }
  chrome = { titleBar, title, hb, strip, header, headerTexts = { [key] = fs }, body, actionBar|nil, footer,
             SetTitle(text), SetStatus(text), SetColumns(columns) }
NS.TreeChrome.Title(name) -> "TradeCraft - " .. name   -- C.BRAND_SHORT; one title in every placement (owner ruling 1)
NS.TreeChrome.VersionText() -> L["v%s"]:format(NS.Version())
NS.TreeView:Create(parent, opts)  -- opts gains: columns (as above, each with cell(node) -> text, token),
                                  -- detail = fn(view, pane, node)|nil, actionBar = frame|nil, onStatus = fn(text)|nil
NS.TreeRows.Build(view, i) -> row     NS.TreeRows.Paint(view, row, node, i)
NS.TreeRows.Tooltip(view, node) -> title, lines   -- what a row's OnEnter shows
```

- [x] Step 1: write the failing tests in `tests/test_tree_chrome.lua`.
  - "tree chrome: the title reads TradeCraft - Recipe Tree, docked and floating alike": `NS.TreeChrome.Title("Recipe Tree") == "TradeCraft - Recipe Tree"`, the title text is that string in both placements, and no title contains "Ka0s".
  - "tree chrome: the header marks are extras, then settings, then close": `hb.order` for the Recipe Tree is `{ "swap", "dock", "lock", "settings", "close" }` (the lock mark from M2, owner ruling 3). The swap mark (`icon = "transfer"`, a catalog name) ships disabled until M4 wires it.
  - "tree chrome: the column header reads Reagent / Source / Have, painted by SortHeaderBar": spy `NS.Skin.SortHeaderBar` was called with `chrome.header`, and `headerTexts.name:GetText() == L["Reagent"]`.
  - "tree chrome: rows stripe every other row, and hover and selection go through ListRow": spy records `"stripe"` for row 2 and `"selected"` for the selected row; OnEnter records `"hover"`, OnLeave restores.
  - "tree chrome: every row has a tooltip": for each of `view:Rows()`, OnEnter calls `LibStub("LibKa0s-Tooltip-1.0").ShowLines` (spied) with the node's name as its title and at least one line.
  - "tree chrome: the footer is the library Footer, the roll-up left and v<version> right": `chrome.footer.right:GetText() == "v" .. NS.Version()`, the left line equals the roll-up text.
  - "tree chrome: the Footer's pixel watch never reaches ProfessionsFrame (TC-07 retired)": open docked; `keys(pf)` unchanged and `rawget(pf, "SetScale") == nil`.
  - "tree chrome: the action bar holds the stepper, Track ×N and + Shopping list, sending TRACK_ADD and SHOP_ADD": the v0.1.0 footer case, moved.
  - "tree chrome: the test strip docks under the title bar and pushes the column header down".
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement.
  - Mirror ItemSearch's `modules/ItemSearchWindow.lua` for the title bar, marks, strip and `S.Shell`/`S.Header`, and `modules/ItemSearchGrid.lua` for the `SortHeaderBar` band.
  - The body's bottom is `FOOTER.HEIGHT` plus the gap, plus `ACTION_H` while an action bar shows.
  - Row washes come from `S.ListRow(row.frame, state)`; the `tc.pipSubBg` mark is dropped.
  - The Source cell is the node's kind word in its `tc.badge*` token, and the Have cell is v0.1.0's count text.
- [x] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [x] Step 5: docs and smoke.
  - `ARCHITECTURE.md` (TC-07 row removed; one line in Overview), `module-map.md`, `data-flow.md`.
  - `smoke-tests.md` gains **TREE-17** (title band reading `TradeCraft - Recipe Tree` in both placements, marks including the lock, and their tooltips), **TREE-18** (column header, striped rows, hover, selection in two skins), **TREE-19** (every row's tooltip opens beside the window) and **TREE-20** (the Footer: hairline, roll-up left, version right, no fill, docked and floating).
- [x] Step 6: regenerate test-cases and the badge, then commit `feat(chrome): Ka0s window chrome on the Recipe Tree; the library Footer replaces the host footer (TC-07 retired)`.

**TC-07:** retired by this milestone, if the pixel-watch test holds. If it does not, stop: the row stays and the owner rules.

## M4: Mats Tree window and cross-tree navigation (spec 3, 7)

**Files:**
- Create: `modules/MatsTree.lua` (the window), `modules/TreeNav.lua` (targets, history, the row menu, swap).
- Modify:
  - `modules/TreeRows.lua`: the hover mark is a sibling button in the row frame, never inside the select button. Ctrl-click opens the other tree, Shift-click links to chat, right-click opens the menu.
  - `modules/RecipeTree.lua`: the swap mark is wired, and `ShowItem`'s `"usedIn"` mode is removed.
  - `modules/MatsBar.lua`: `ClickItem` opens `NS.MatsTree.ShowItem`.
  - `core/Compat.lua`: `OpenRecipe`.
  - `core/Constants.lua`: `C.MATS_TREE = { NAME = "TradeCraftMatsTree", WIDTH = 520, HEIGHT = 420 }`, `C.NAV = { HISTORY_MAX = 20, SHOW_IN_PROFESSIONS = true }`.
  - `modules/TestMode.lua`: `MatsRoot()`, a used-in sample in `NS.TreeModel`'s node shape.
  - `locales/enUS.lua`, `TradeCraft.toc`.
  - `CLAUDE.md`: icon `chevron-left`, plus its file (D6). `chevron-right` is already declared.
  - `core/WidgetsSetup.lua`: the degraded `NS.Widgets` table gains `ContextMenu = function() return nil end`.
  - `modules/TreeView.lua` / `TreeChrome.lua`: the Mats Tree's action bar (Track, + Shopping list) acting on the selected recipe row.
- Keep: `modules/Probe.lua` already has the `C_TradeSkillUI.OpenRecipe` presence row (line 19). Nothing is added there.
- Test: `tests/test_mats_tree.lua`, `tests/test_tree_nav.lua` (new); `tests/test_matsbar.lua` (the slot click); `tests/test_surface_parity.lua` (`ContextMenu` in the `reached` list; the degraded-load case opens `NS2.MatsTree` and right-clicks a row); `tests/run.lua` (`Kit.skinSwitch` surfaces "the Mats tree window" and "the Mats tree window in test mode").

**Interfaces:**
- Consumes: `NS.TreeChrome.Build`, `NS.TreeView:Create` with `columns`, `NS.TreeModel:Build({ itemID, usedIn = true })`, `NS.RecipeTree.ShowRecipe/ShowItem`, `NS.Craft:Possible(recipeID)`, `NS.Known:IsKnown`, `NS.RecipeFacts:Get/MakersOf`, `NS.Widgets.ContextMenu`, `Compat.ItemLink`, `Compat.InsertLink`.
- Produces:

```
NS.MatsTree (MT)
MT.ShowItem(item) -> boolean   MT.Show() -> boolean   MT.Hide()   MT.Toggle() -> boolean   MT.IsShown() -> boolean
MT.Back() -> boolean   MT.Forward() -> boolean   MT.CanBack() -> boolean   MT.CanForward() -> boolean
MT.Frame()  MT.View()  MT.ApplySettings()  MT.StandDown()
profile.tree.matsPoint   -- drag-only, no default, one writer (MT's drag stop); no write while tree.locked

NS.TreeNav
TreeNav.Target(node, from) -> { tree = "mats"|"recipe", root = table } | nil
    from "recipe": a node with itemID -> { "mats", { itemID, usedIn = true } };
                   the recipe root -> its made item's used-in, or nil when it makes none (an enchant)
    from "mats":   a recipe row -> { "recipe", { recipeID } };
                   the item root -> { "recipe", { itemID } } when MakersOf(item) is non-empty, else nil
TreeNav.Open(target) -> boolean                      -- pins the Recipe Tree; pushes the Mats Tree's history
TreeNav.Swap(view, from) -> boolean                  -- the selected node, or the root when none
TreeNav.MenuRows(node, from) -> rows                 -- W.ContextMenu rows, in order:
    open in the other tree (disabled with no Target) · Show in Professions (known recipe, API present,
    out of combat, C.NAV.SHOW_IN_PROFESSIONS) · Link to chat · + Shopping list (recipe: SHOP_ADD id, 1)
    · Track (recipe: TRACK_ADD id, 1)
TreeNav.NewHistory(max) -> h ; h:Push(root) ; h:Back() -> root|nil ; h:Forward() -> root|nil ; h:Current() -> root|nil
Compat.OpenRecipe(recipeID) -> boolean               -- C_TradeSkillUI.OpenRecipe under pcall; false without the API or in combat
```

- [x] Step 1: write the failing tests.
  - `test_mats_tree.lua`:
    - "mats tree: a mats-bar slot opens the Mats Tree on the item, titled TradeCraft - Mats Tree, with columns Used in / Uses / Status / Can";
    - "mats tree: the marks are back, forward, swap, lock, settings, close": `hb.order` is `{ "back", "forward", "swap", "lock", "settings", "close" }`, and their `GetArt()` names are `"chevron-left"`, `"chevron-right"`, `"transfer"`, `"unlock"`;
    - "mats tree: lock mark present; locked blocks drag-to-float and moving": the lock mark writes the shared `tree.locked` through `NS.SetByPath`; while locked, OnDragStart starts no move (`IsMovable()` false, `tree.matsPoint` unchanged); unlocked, the drag moves it and saves the point;
    - "mats tree: the action bar tracks or lists the selected recipe row; disabled for the item root, an unlearned recipe or no selection" (Track sends `TRACK_ADD(id, 1)`, + Shopping list `SHOP_ADD(id, 1)`);
    - "mats tree: the footer reads Used in N recipes · K known and v<version>";
    - "mats tree: the drop point is saved under tree.matsPoint; HIGH strata; in UISpecialFrames";
    - "mats tree: test mode shows the used-in sample under the strip".
  - `test_tree_nav.lua`:
    - "tree nav: back and forward step through what was opened; a new open drops the forward entries; the cap is 20" (open 22 → `h` keeps the last 20; back twice, open one → `CanForward()` false);
    - "tree nav: the row under the pointer alone shows the other tree's mark" (OnEnter on row 2 → its mark shown with text `L["Mats tree"]`, every other row's hidden; OnLeave hides it);
    - "tree nav: ctrl-click opens the other tree; shift-click links to chat and opens nothing";
    - "tree nav: the right-click menu offers open in the other tree, Show in Professions, link to chat, + Shopping list, Track" (spy `NS.Widgets.ContextMenu`; for an unlearned recipe Show in Professions is absent; for a reagent row the shopping and track rows are absent);
    - Review Focus 2: "tree nav: no other-tree target for an enchant or an unmade item; swap and the menu row are disabled; back at the start is a no-op" (`Target` → nil for a recipe whose facts have no `made`, and for an item root with no makers; the swap mark's `IsEnabled()` is false and its tint `"icon.dim"`; `MT.Back()` returns false with no error);
    - "tree nav: Show in Professions calls only C_TradeSkillUI.OpenRecipe, refuses in combat with one line, and is absent without the API" (spy counts exactly one call with the recipe id);
    - "tree nav: swap from the Recipe Tree's selected reagent opens the Mats Tree on it; from the Mats Tree's selected recipe opens the Recipe Tree on it".
  - `test_matsbar.lua`: "mats bar: a slot click opens the Mats Tree in used-in mode" (replaces the TreeWindow case).
  - `test_surface_parity.lua`: "the Perf and Widgets stubs carry every member the addon reaches" now lists `ContextMenu`; the degraded-load case opens `NS2.MatsTree`, right-clicks a row (no menu, no error) and swaps.
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement.
  - The Mats Tree's cells:
    - Used in: the recipe's name, or the item's name on the root;
    - Uses: the reagent count per craft;
    - Status: `L["Known"]` / `L["Not learned"]`, in `sem.good` / `text.muted`;
    - Can: `NS.Craft:Possible(id)` for a known recipe, else `-`.
  - Back, forward and swap are disabled with `SetEnabled(false)` plus `SetTint("icon.dim")`, and enabled with `SetTint(nil)`.
  - The menu opens with `NS.Widgets.ContextMenu(row.frame, rows, { owner = addonName, cursor = true })`. Without the library the degraded member answers nil and a right-click does nothing.
  - The extras pass catalog names: `{ key = "back", icon = "chevron-left" }`, `{ key = "forward", icon = "chevron-right" }`, `{ key = "swap", icon = "transfer" }`, and the lock mark `{ key = "lock", icon = "lock" }` exactly as the Recipe Tree's (Builder decisions *Lock mark*).
- [x] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [x] Step 5: docs and smoke.
  - `ARCHITECTURE.md` (Overview; Taint Notes on `OpenRecipe`), `module-map.md`, `schema.md` (`tree.matsPoint`), `data-flow.md`, `compat-layer.md`. In `forever-quirks.md`, **rewrite** the bullet that says no "Open recipe" action is drawn (about line 267) to the v0.2.0 rule: "Show in Professions" is offered when `C_TradeSkillUI.OpenRecipe` is present, out of combat, behind the kill switch `C.NAV.SHOW_IN_PROFESSIONS`; *Measured:* not yet.
  - `smoke-tests.md`:
    - new theme **MATS-1..5**: a bar slot opens the Mats Tree with its four columns; back and forward; the drop point survives `/reload`, and locked (the lock mark) the window does not move; strata over the Professions window; the action bar tracks and lists the selected recipe row;
    - new theme **NAV-1..6**: the hover mark; Ctrl-click; Shift-click links; the menu's rows; ⇄ swap both ways; Show in Professions selects a known recipe, then craft it → no taint or blocked-action error;
    - BAR-8 updated to the Mats Tree.
- [x] Step 6: regenerate test-cases and the badge, then commit `feat(nav): Mats Tree window, cross-tree navigation, history and the row menu`.

**TC-07:** already retired. **TC-06:** retired in M2; the Mats Tree carries the same lock mark as the Recipe Tree (owner ruling 3), along with settings and close.

## M5: Recipe card and reagent card (spec 5)

**Files:**
- Create: `modules/Prices.lua` (vendor, auction, sell, unit), `modules/RecipeCard.lua` (the pure card model), `modules/TreeCard.lua` (paints a card into the Recipe Tree's detail pane, replacing its source list).
- Modify:
  - `core/Compat.lua`: `RecipeSkillThresholds`, `RecipeInfoFields`, `ProfessionSkill(recipeID)`, `ItemUseText`, `ItemSellPrice`, `OnSpellLoad`, `AuctionatorLoaded`, `AuctionPrice`.
  - `core/WidgetsSetup.lua`: the degraded `NS.Widgets` table gains `Bar = function() return nil end` and `BarStyle = function() return nil end`.
  - `modules/TreeModel.lua`: the file-local `vendorPrice` moves to `NS.Prices.Vendor`; TreeModel calls it.
  - `modules/TreeView.lua`: the card's waiting items join the existing `ITEM_DATA_LOAD_RESULT` path (`OnTreeItemData`), which repaints the detail pane.
  - `core/Constants.lua`: `C.SKILL_THRESHOLD_FIELDS = {}`, `C.PRICES = { AUCTION_CALLER = "TradeCraft" }`, `C.CARD` metrics.
  - `core/SkinSetup.lua`: owner tokens `tc.diffOrange` (1, 0.5, 0.25), `tc.diffYellow` (1, 1, 0), `tc.diffGreen` (0.25, 0.75, 0.25), `tc.diffGrey` (0.5, 0.5, 0.5), declared in `NS.SKIN_TOKENS`.
  - `modules/RecipeTree.lua`: `detail = NS.TreeCard.Paint`.
  - `modules/TestMode.lua`: `CardSample()`.
  - `modules/Probe.lua`: rows for the recipe-info field names, `C_TradeSkillUI.GetProfessionInfoByRecipeID`, `GetChildProfessionInfo().skillLevel`, `C_Item.GetItemSpell`, `C_Spell.GetSpellDescription`, `Spell.ContinueOnSpellLoad`, `Auctionator.API.v1`.
  - `TradeCraft.toc`: `Auctionator` in `## OptionalDeps`, and the three files.
  - `locales/enUS.lua`.
  - `DEPENDENCIES.md`: an **Optional: Auctionator** entry beside EllesmereUI and ForeverDB (a third-party addon, not vendored; read only through `Auctionator.API.v1`, nothing stored; without it the card says "No auction data"; an `## OptionalDeps:` line for load order only).
  - `docs/performance.md`: the card paint runs inside the Recipe Tree's `tree` bracket.
- Test: `tests/test_recipe_card.lua`, `tests/test_prices.lua` (new); `tests/test_probe.lua`, `tests/test_test_mode.lua`, `tests/test_tree_model.lua` (vendor prices still read the same through `NS.Prices.Vendor`), `tests/test_surface_parity.lua` (`Bar` and `BarStyle` in the `reached` list; the degraded-load case opens `NS2.RecipeTree` and selects a recipe row, and the card draws without a bar).

**Interfaces:**
- Consumes: `NS.RecipeFacts:Get`, `NS.Craft:Evaluate/Possible`, `NS.Classify:Primary/Sources/BestVendor`, `NS.Recipes.GatherNode`, `NS.TreeView.SourcesFor(node)`, `NS.Waypoint:To`, `NS.TreeNav.Open`, `NS.Widgets.Bar`/`BarStyle`.
- Produces:

```
Compat.RecipeSkillThresholds(recipeID) -> { orange, yellow, green, grey, source = "client" | "recipes" } | nil
    -- first the GetRecipeInfo fields named in C.SKILL_THRESHOLD_FIELDS (source "client"); else LibKa0s-Recipes-1.0's
    -- NS.Recipes.Get(recipeID): orange = min, yellow = yellow, grey = gray, green = the record's green if present,
    -- else floor((yellow + gray) / 2) (source "recipes"); nil when neither has plain numbers
Compat.RecipeInfoFields(recipeID) -> { "name=type", ... }                      -- the probe's row
Compat.ProfessionSkill(recipeID) -> integer | nil  -- GetProfessionInfoByRecipeID(recipeID).skillLevel where present;
                                                   -- else the open profession's skillLevel only when the recipe belongs to it
                                                   -- (Compat.OpenProfessionParent), nil otherwise; plain numbers only
Compat.ItemUseText(itemID) -> string | nil      -- C_Item.GetItemSpell -> spellID -> C_Spell.GetSpellDescription; non-empty plain string
Compat.OnSpellLoad(spellID, fn)                 -- Spell:CreateFromSpellID(id):ContinueOnSpellLoad(fn) where present; no-op otherwise
Compat.ItemSellPrice(itemID) -> copper | nil    -- C_Item.GetItemInfo's 11th answer; nil uncached
Compat.AuctionatorLoaded() -> boolean           Compat.AuctionPrice(itemID) -> copper | nil  -- pcall; positive plain only
NS.Prices.Vendor(itemID) -> copper|nil   -- ForeverDB sources (only while loaded) -> Classify:BestVendor(src) -> its price; TreeModel's old vendorPrice
NS.Prices.Auction(itemID) -> copper|nil   NS.Prices.Sell(itemID) -> copper|nil
NS.Prices.Unit(itemID) -> copper|nil, "vendor"|"auction"|nil
NS.RecipeCard.SkillUpChance(skill, yellow, grey) -> 0..1 | nil
    nil when any is nil; 1 at or below yellow; 0 at or above grey; else (grey - skill) / (grey - yellow);
    grey <= yellow: 1 below grey, else 0
NS.RecipeCard.ProfitPerSkillUp(profit, chance) -> number | nil   -- profit / chance for chance > 0; nil for nil or 0
NS.RecipeCard.Recipe(recipeID) -> {
    recipeID, name, made, madeMin, craftNow, afterSub,
    thresholds = { orange, yellow, green, grey } | nil, skill = n | nil, chance = 0..1 | nil, useText = s | nil,
    sources = { { itemID, text } },              -- one per gathered reagent (Classify kind "gathered"), ForeverDB only while loaded
    costs = { rows = { { itemID, count, unit|nil, source = "vendor"|"auction"|nil, total|nil } },
              total, unpriced, partial = (unpriced > 0), auctionData = bool,
              sell = { unit, value, profit, perSkillUp } | nil, auction = { unit, value, profit, perSkillUp } | nil } }
              -- profit and perSkillUp are nil while partial; waiting = { itemIDs } for the late-data repaint
NS.RecipeCard.Reagent(node) -> { itemID, have, need, sources = TreeView.SourcesFor(node), unit, source, usedIn, known }
NS.TreeCard.Paint(view, pane, node)      NS.TreeCard.Lines(view) -> { strings }   -- what the pane shows (the suites read it)
```

- [x] Step 1: write the failing tests.
  - `test_recipe_card.lua`:
    - "recipe card: skill-up chance is 1 at or below yellow, 0 at grey, (grey - skill)/(grey - yellow) between": with yellow 100 and grey 150, skill 90 → 1, 100 → 1, 125 → 0.5, 150 → 0, 160 → 0; `SkillUpChance(nil, 100, 150) == nil`.
    - Review Focus 3: "recipe card: without thresholds or skill the bar and chance hide, grey == yellow never divides by zero": `Compat.RecipeSkillThresholds` stubbed nil → `card.thresholds == nil`, `card.chance == nil`, and the pane's bar is not shown; `SkillUpChance(110, 120, 120) == 1` and `SkillUpChance(120, 120, 120) == 0`; with skill nil and thresholds set, `chance == nil`; the profit lines read `L["%s per craft"]`.
    - "recipe card: client threshold fields win over LibKa0s-Recipes": `C.SKILL_THRESHOLD_FIELDS` names stubbed fields present in `GetRecipeInfo`, and `NS.Recipes.Get` also answers min/yellow/gray → the client's numbers, `source == "client"`.
    - "recipe card: thresholds fall back to LibKa0s-Recipes when the client lacks them": no client fields, `NS.Recipes.Get` answers `{ min = 1, yellow = 45, gray = 75 }` → `{ orange = 1, yellow = 45, green = 60, grey = 75, source = "recipes" }` (green = floor((45 + 75) / 2)); a record carrying `green` uses it.
    - "recipe card: no thresholds when neither the client nor LibKa0s-Recipes has them": no client fields and `NS.Recipes.Get` nil (or non-numeric) → `Compat.RecipeSkillThresholds == nil`, `card.thresholds == nil`, the bar and chance hidden.
    - "recipe card: the Use text comes from the crafted item's spell; none for an item with no Use".
    - "recipe card: one source line per gathered reagent from ForeverDB; none for vendor or crafted reagents; none before ForeverDB loads".
    - "recipe card: the cost table prices vendor first, then auction; the total sums the priced; profit per skill-up = profit / chance": 2 × 12c vendor plus 1 × 50c auction → `total == 74`, `unpriced == 0`; sell 30c × madeMin 2 → `value == 60`, `profit == -14`, at chance 0.5 → `perSkillUp == -28`.
    - "recipe card: an unpriced reagent marks the total partial and withholds profit": the same plus 1 unpriced → `total == 74`, `unpriced == 1`, `partial == true`, `sell.profit == nil`, `sell.perSkillUp == nil`, and `TreeCard.Lines` shows the partial total and `L["Profit: %d reagents have no price"]`.
    - "recipe card: a recipe of another profession reads no skill": `GetProfessionInfoByRecipeID` absent, the open profession Tailoring, an Alchemy recipe → `card.skill == nil`, the chance hidden, the profit lines per craft; with `GetProfessionInfoByRecipeID` present it reads that recipe's profession's `skillLevel`.
    - "recipe card: the skill bar is a W.Bar with markers on": spy `NS.Widgets.BarStyle` was asked for `"row"` with `showMarkers == true`, and `SetValues` got markers at yellow and green; with `NS.Widgets.Bar` answering nil the card still paints, with no bar.
    - "recipe card: late item and spell data repaint the pane": the made item's sell price nil, then `ITEM_DATA_LOAD_RESULT` for it → the pane repaints once with the sell line; the Use spell's load callback fires → the Use text appears; a callback for a node no longer selected repaints nothing.
    - "recipe card: at grey the profit lines read no skill-ups".
    - "recipe card: the reagent card shows held and needed, sources with waypoint buttons, the price, and used in N recipes, K known; its link opens the Mats Tree".
    - "recipe card: the pane follows the selected row: a recipe row draws the recipe card, a reagent row the reagent card".
    - "recipe card: building a card never loads ForeverDB".
  - `test_prices.lua`:
    - Review Focus 4: "prices: Auctionator absent, raising or unscanned reads nil; the card says no auction data and stores nothing": three stubs (no `Auctionator`; `GetAuctionPriceByItemID` errors; it answers nil) each give `NS.Prices.Auction == nil`, `costs.auctionData == false`, and `TreeCard.Lines` contains `L["No auction data"]`; a deep copy of `NS.db` taken before equals the after.
    - "prices: the auction read asks Auctionator.API.v1.GetAuctionPriceByItemID with the caller id TradeCraft".
    - "prices: Unit prefers the best vendor, then the auction price".
    - "prices: Vendor reads ForeverDB's sources through Classify:BestVendor, only while ForeverDB is loaded, and TreeModel uses the same function" (spy: `BestVendor` gets a sources table, never an id; ForeverDB unloaded → nil, no load).
    - "prices: the sell price is nil for an uncached item".
  - `test_probe.lua`: "probe: reports the recipe-info field names, GetProfessionInfoByRecipeID, the profession skill read, GetItemSpell, GetSpellDescription, ContinueOnSpellLoad and Auctionator.API.v1".
  - `test_surface_parity.lua`: `Bar` and `BarStyle` join the `reached` list; the degraded-load case selects a recipe row in `NS2.RecipeTree` and the pane paints without a bar.
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement.
  - The pane draws, top to bottom:
    1. the name, with "Craft now: N · after sub-crafts: +N";
    2. the `W.Bar` skill bar and the colored threshold line (both only with thresholds and skill);
    3. "Skill-up chance: N%";
    4. the Use text;
    5. the source lines;
    6. the cost rows: "N× <item> · <unit> (<vendor|auction>) · <total>", or `L["no price"]` for an unpriced reagent;
    7. the total (marked partial when unpriced > 0);
    8. the sell and auction lines with profit per skill-up, or the "N reagents have no price" line while partial.
  - The bar is built only when `NS.Widgets.Bar` answers a frame, styled `NS.Widgets.BarStyle("row", { showMarkers = true })`.
  - The reagent card reuses the source-line buttons (waypoint click) and adds a link button `L["Open in Mats tree"]`.
  - Pure functions stay in `RecipeCard.lua`, so each painter function stays under CCN 15.
- [x] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [x] Step 5: docs and smoke.
  - `scope.md` lifts the v0.1 auction non-goal (read only, nothing stored), and `README.md` FAQ (prices; why the skill bar may be missing, including a recipe of a profession that is not open). `DEPENDENCIES.md` gains the Auctionator entry, and `performance.md` the card's place in the `tree` bracket.
  - `ARCHITECTURE.md` Known Limitations: thresholds read from LibKa0s-Recipes-1.0 until the probe reports client fields, hidden only for a recipe neither knows; Auctionator optional.
  - `forever-quirks.md` (thresholds, `skillLevel`, `GetItemSpell` unverified), `compat-layer.md` (eight new shims; the count is re-measured), `module-map.md`.
  - `smoke-tests.md` new theme **CARD-1..7**:
    1. `/tc probe` on a selected recipe lists the recipe-info fields; record whether client thresholds exist;
    2. the bar and threshold line (from the client fields or, failing them, LibKa0s-Recipes); the owner judges the look;
    3. the chance against a known skill;
    4. the Use text on a potion;
    5. a gathered reagent's source line;
    6. the cost table with Auctionator loaded and scanned, then with Auctionator disabled ("No auction data");
    7. the reagent card's waypoint and Mats Tree link.
- [x] Step 6: regenerate test-cases and the badge, then commit `feat(card): the recipe and reagent cards, with skill chance, Use text, sources and Auctionator prices`.

**TC-07:** n/a.

## M6: Shopping list on the chrome (spec 3, 4)

**Files:**
- Modify: `modules/ShoppingWindow.lua`. It builds through `NS.TreeChrome.Build` with `companion = true`, title `TradeCraft - Shopping List` (`NS.TreeChrome.Title`), columns `{ check (20), Item (flex), Need (44), Price (64) }`, striped rows through `S.ListRow`, row tooltips, an action bar holding Later and Buy, and the Footer (total left, version right). Every buy rule is unchanged.
- Modify: `core/Constants.lua` (`C.SHOP_WINDOW` loses `TITLE_H`), `locales/enUS.lua`.
- Test: `tests/test_shopping.lua`.

**Interfaces:**
- Consumes: `NS.TreeChrome.Build`, `NS.TreeChrome.Title`, `NS.TreeChrome.VersionText`.
- Produces: the unchanged `SW.*` surface plus `SW.Chrome() -> chrome`.

- [x] Step 1: write the failing tests in `test_shopping.lua`.
  - "shopping: titled TradeCraft - Shopping List; a companion with the close alone": `hb.settings == nil`, `hb.companion == true`, `hb.close ~= nil`.
  - "shopping: the column header reads Item / Need / Price".
  - "shopping: rows stripe, hover, and show a tooltip naming the item, the recipes it is for and its price".
  - "shopping: Later and Buy sit in the action bar above the Footer; the Footer's left line is the total and its right line v<version>".
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement. The checkbox stays in the row (`S.Checkbox`). "Buy missing mats" stays as the action bar's left-hand hint text, so the title can carry the brand.
- [x] Step 4: run the gate. Expect PASS. The existing SHOP buy cases stay green.
- [x] Step 5: docs and smoke. Update `ARCHITECTURE.md`'s surface classification (the shopping window is still a companion, now on the shared chrome) and `module-map.md`. `smoke-tests.md` gains **SHOP-9** (title band, column header, striped rows and the row tooltip beside a merchant) and **SHOP-10** (the Footer's total and version; Later and Buy above it).
- [x] Step 6: regenerate test-cases and the badge, then commit `feat(shop): the shopping list on the Ka0s window chrome`.

## M7: Mats bar in ConsumableMaster's macro-bar look (spec 8, 4)

Copy the look of ConsumableMaster's `modules/MacroBarButton.lua`, `MacroBarFlyout.lua` and `MacroBar.lua`. None of its secure flyout machinery comes across.

**Files:**
- Create: `modules/MatsBarSlot.lua`. `NewButton`, `PaintButton` and the slot tooltip move here from `MatsBar.lua`.
- Modify: `modules/MatsBar.lua` (the backdrop in `bar.bg` / `bar.border`; the `DragHandle` label becomes `NS.TreeChrome.Title(L["Mats bar"])`, i.e. `TradeCraft - Mats bar`), `modules/MatsBarBar.lua` (the flyout: a column, biggest nearest the bar, rows of four past six, no header and no hint), `modules/MatsBarGrid.lua` (the same slot), `core/Constants.lua` (`C.MATS_BAR.FLY_COLS = 4`, `FLY_COLUMN_MAX = 6`; delete `FLY_HEADER_H` and `FLY_HINT_H`, and update the `C.MATS_BAR` comment to the headerless, hintless flyout), `locales/enUS.lua` (the flyout header and hint keys go; tooltip keys and `L["Mats bar"]` added), `TradeCraft.toc`.
- Test: `tests/test_matsbar.lua`.

**Interfaces:**
- Consumes: `NS.Skin.IconBorder`, `NS.Skin.HudFont`, `NS.Skin.Text`, `NS.SkinColor`, `NS.Classify:Primary`, `NS.Recipes.ByReagent`, `NS.Known:IsKnown`, `NS.MatsTree.ShowItem`.
- Produces:

```
NS.MatsBarSlot.New(parent) -> button        -- icon with a black edge (S.IconBorder(icon, { hud = true }) -> icon.border),
                                            -- count: S.HudFont, hud.text, BOTTOMRIGHT; label under it: S.HudFont, hud.label
NS.MatsBarSlot.Paint(b, itemID, n, look, info)
NS.MatsBarSlot.TooltipExtras(info, blockWrote) -> lines   -- owner ruling 8: the slot shows GameTooltip:SetItemByID;
    -- these are the lines after it: the shopping-list need, (block off: used in, held), the click hints last
NS.MatsBarBar.FlyoutLayout(n) -> { cols, rows }   -- n <= FLY_COLUMN_MAX: 1 x n; else FLY_COLS x ceil(n / FLY_COLS)
```

Flyout order (the one rule the layout function does not fix): sort the category's items by count, descending. Slot 1 sits next to the category button: the bottom slot for `up`, the top slot for `down`, the nearest column for `left`/`right`. In the rows-of-four form, the first row is the one next to the button.

- [x] Step 1: write the failing tests in `test_matsbar.lua`.
  - "mats bar: a slot is a square icon with a black edge, the count in the HUD face at the bottom right and a label under it": spies on `NS.Skin.IconBorder` (`opts.hud == true`) and `NS.Skin.HudFont` (count and label).
  - "mats bar: the bar's backdrop paints bar.bg and bar.border".
  - Review Focus 5: "mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar". `FlyoutLayout(6) == { cols = 1, rows = 6 }`, `FlyoutLayout(7) == { cols = 4, rows = 2 }`, `FlyoutLayout(30) == { cols = 4, rows = 8 }`. Opening "up" with counts 5, 20, 10 puts 20 in the slot with the lowest offset from the button. The flyout `IsClampedToScreen()`.
  - "mats bar: the flyout has no header and no hint line": `fly.header == nil`, `fly.hint == nil`.
  - Owner ruling 8: "mats bar: a slot tooltip is the game item tooltip (SetItemByID on GameTooltip, placed beside the bar) with the shopping-list need and the click hints after the TradeCraft block, and no duplicate lines"; "mats bar: with the TradeCraft block off the slot still adds used in and held"; "mats bar: an uncached slot item refills on GET_ITEM_INFO_RECEIVED while hovered"; "tree rows: a reagent row's tooltip is the game item tooltip with Need and Have and the click hints; a recipe row keeps the Ka0s tooltip".
  - "mats bar: the drag strip reads TradeCraft - Mats bar while unlocked".
  - "mats bar: the grid layout draws the same slot".
  - "mats bar: the flyout opens on hover out of combat only and builds no secure frame" (no `CreateFrame` template containing "Secure").
- [x] Step 2: run. Expect FAIL.
- [x] Step 3: implement. Keep v0.1.0's direction choice (screen half) and its `GLOBAL_MOUSE_DOWN` close. The bar layout's category buttons use the same `MatsBarSlot` look.
- [x] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [x] Step 5: docs and smoke.
  - `ARCHITECTURE.md` Known Limitations: the flyout's direction rule is unchanged and its shape is new. Also `module-map.md` and `settings-panel.md` (labels and counts rows describe the new look).
  - `smoke-tests.md`:
    - update BAR-6 (flyout) and BAR-13 (tooltip placement);
    - add **BAR-14** (slot look against ConsumableMaster's bar in two skins), **BAR-15** (a category of seven or more mats becomes rows of four, biggest by the bar), **BAR-16** (the slot tooltip is the game's item tooltip with the TradeCraft block, Auctionator's price when loaded, the shopping-list need and the click hints last; owner ruling 8), **TREE-n** (a reagent row in either tree shows the game item tooltip; ruling 8) and **BAR-17** (the drag strip reads TradeCraft - Mats bar while unlocked).
- [x] Step 6: regenerate test-cases and the badge, then commit `feat(bar): the mats bar in the macro-bar look, a column flyout and slot tooltips`.

## M8: Release v0.2.0: bump, record and push, with no merge and no tag (versioning-git, documentation, automated-tests)

- [x] Step 1: mark the M7 ledger row. Run the full gate on a clean tree.
- [x] Step 2: run the docs sync (`/dev-copilot:sync-docs`, then a de-AI pass on the changed prose).
  - Check that `ARCHITECTURE.md`'s Overview, Message Bus, Taint Notes, Known Limitations, Documentation map and the deviation register (TC-06 and TC-07 gone) match the code.
  - Check `module-map.md` (every new file: `RecipeTree`, `MatsTree`, `TreeChrome`, `TreeRows`, `TreeNav`, `Prices`, `RecipeCard`, `TreeCard`, `MatsBarSlot`; `TreePanel` and `TreeWindow` gone), `schema.md` (`tree.open` as a `skipRender` row, `tree.matsPoint`), `compat-layer.md` count, `settings-panel.md`, `data-flow.md`, `scope.md`, `performance.md` (the `tree` bracket), `forever-quirks.md` (the rewritten "Open recipe" bullet), `DEPENDENCIES.md` (the Auctionator entry), and README Usage (the shipped classification order), FAQ and Screenshots.
- [x] Step 3: check the smoke rows. Every behavior M0–M7 added has a row: BADGES-6, TREE-13..21, MATS-1..5, NAV-1..6, CARD-1..7, SHOP-9..10, BAR-14..17. Also:
  - the Index ranges name each theme;
  - TREE-5 is marked retired;
  - *Pending sign-off* gains the row `| Every v0.2.0 check | v0.2.0 (the plan's M0 to M7) | no client run has been recorded yet; the owner runs them on WoW Forever before the merge |`.
- [x] Step 4: regenerate `docs/test-cases.md` (`KA0S_KIT_CLIENT=forever lua tests/run.lua --list`) and the README badge.
- [x] Step 5: **done (2026-12-04).** The standards audit is `docs/audits/2026-12-04-v0.2.0/` and the principal review `docs/reviews/2026-12-04-v0.2.0/` (committed in 3def647). Fixes, test-first where behavior changed: e3159df (F-001, test mode's sample tree never writes `tree.open`), 2d03368 (TC-13, the GameTooltip register row moved into the taint notes), d65c8f1 (TC-14/TC-14a, `docs/taint.md` and `docs/known-limitations.md` spilled from the hub), b83d711 (TC-15/F-006, `LAYERS.LEVEL.SLOT_TEXT`), a544a51 (F-003, `refillExtras`' cheapest exits first), bab3ff4 (F-008, a locked drag stop saves no point), 9699916 (F-007, `RT.BuildFollower`, TreeCard's `Card` alias). Skipped, recorded under *Open questions and risks*: F-004 and F-005 (follow-ups); F-009 and F-010 are upstream LibKa0s changes already in the register. **The release record was re-run at the final HEAD** (TC-04, F-002): `docs/automated-tests/20261204-212117/` measured `b85f5d7` (clean), verdict green, all four suites pass, 583 passed / 1 skipped / 584, 0 CCN warnings (max 15), `blindFiles` 0, `crashedFiles` 0. It ran with `../LibKa0s` present (a temporary symlink beside the worktree, removed afterwards), so `test_vendor_sync` compared the payloads against v1.127.0 and passed; the one skip is the diagnostics opt-out case. The commit that adds the bundle also carries this plan note, which is docs-only.
- [x] Step 6: **no hold point** (owner ruling 5: the owner's "0.2.0" is the explicit instruction to release v0.2.0). Go straight on to the bump. Steps 7 to 10 are the *M8 Bump, release record and push* ledger row.
- [x] Step 7: run `/dev-copilot:bump-version 0.2.0`, the repo's bump procedure (gated on the battery). It bumps `## Version:`, `NS.version` in `core/Namespace.lua`, the test mock's version and the README `## Version History` row for 0.2.0. That row is the player-facing change list. **No root `CHANGELOG.md`** (D2).
- [x] Step 8: run `/dev-copilot:wow-automated-tests` with `--release 0.2.0`. Expect all four suites green, CCN ≤ 15, `blindFiles` 0. Its ANALYSIS.md records the release-time look at test mode's samples, now including the Mats Tree's and the card's (versioning-git, preview-mode).
- [x] Step 9: commit `Release v0.2.0` with the bump, the README Version History row and the automated-tests release record bundle. Then a separate `docs(plan)` commit marks the *M8 Bump, release record and push* row with the release commit's hash (a commit cannot record its own hash).
- [x] Step 10: push the branch (`git push -u origin feat/2026-12-04-v0.2.0-feedback`). **No merge, no tag.** The `v0.2.0` tag is created at merge time, after the owner's merge go-ahead. Hand the owner:
  - the release commit's hash and the merge go-ahead request;
  - the audit and review results;
  - the smoke checklist (the v0.2.0 rows, BADGES-6 included);
  - the deviations below and the *Plan review dispositions*;
  - the roster-row proposal for WowAddonStandards `standards/ADDONS.md` (D5);
  - the open questions.

**Cleanup (only after the owner's go-ahead merge of `feat/2026-12-04-v0.2.0-feedback`, and the `v0.2.0` tag at merge time):**

- [x] Run from the main checkout `/mnt/d/Profile/Users/Tushar/Documents/GIT/TradeCraft`:
  - `git worktree remove "../#Worktrees/tradecraft-v020"`, then `git worktree prune`;
  - `git branch -d feat/2026-12-04-v0.2.0-feedback fix/classify-limited-vendor` (local);
  - `git push origin --delete feat/2026-12-04-v0.2.0-feedback fix/classify-limited-vendor` (remote; a remote write, run only on the owner's say-so);
  - confirm `git stash list` holds nothing this run created.
- [x] Mark the cleanup ledger row.

---

## Deviations flagged (owner's call; none applied silently)

- **D1 (versioning-git): resolved, renamed; conforming.** The branch was `feat/v0.2.0`; the owner renamed it to `feat/2026-12-04-v0.2.0-feedback` (`feat/<YYYY-MM-DD>-<topic>`) on 2026-12-04. `fix/classify-limited-vendor` (already merged at 772de85) is deleted in the cleanup.
- **D2 (documentation):** the task's "CHANGELOG" is the README `## Version History`, because the standard forbids a root `CHANGELOG.md` in an addon repo.
- **D3 (standalone-windows, *Which marks a window owes*): resolved, conforming.** The owner ruled (2026-12-04) that the floating Recipe Tree and the Mats Tree carry the standard Ka0s lock mark (`HeaderButtons` lock, ItemSearch's pattern) over the shared `tree.locked` row. The TC-06 waiver is retired: M2's docs step removes its row from `docs/ARCHITECTURE.md`'s register.
- **D4 (standalone-windows, *The footer*):** TC-07 is retired in M3, if the pixel-watch test holds. If it fails, the row stays and the owner rules.
- **D5 (ADDONS.md roster):** the launcher column reads "Show window (the Mats tree)", and after the rename it should read "(the Recipe tree)". That is a WowAddonStandards change; M8 proposes it and does not make it.
- **D6 (library-stack-§7, the icon subset):** M2, M3 and M4 add `external-link` (M2), `transfer` (M3, for the swap mark the chrome draws) and `chevron-left` (M4) to the `LibKa0s icons:` line and restore those three files byte for byte from the v1.127.0 tag into `libs/LibKa0s/media/icons/`. This follows the declared-subset flow and is not a hand edit, and `tests/test_vendor_sync.lua` pins it. Flagged because CLAUDE.md says never edit `libs/`.
- **D7 (standalone-windows, *Window chrome geometry*):** `C.TREE_WINDOW.TITLE_H` and `C.SHOP_WINDOW.TITLE_H` copy `title.height`. These are existing drift, removed in M3 and M6.
- **D8 (spec 5, not the standard):** the skill bar shows its four colors on a threshold line under a single-fill `W.Bar` with markers on (`showMarkers = true`; marker labels are never drawn). The Bar's `segmented`/`segments` exist, but they shade a single hue (`BAR.SHADE`), so they cannot carry four threshold colors. If the owner wants true colored bands, that is a LibKa0s issue, not host art.
- **D9 (v0.1.0 Global Constraints):** "Show in Professions" now shows when `C_TradeSkillUI.OpenRecipe` exists, where v0.1.0 kept "Open recipe" hidden. Spec 7 asks for it, and `C.NAV.SHOW_IN_PROFESSIONS` turns it off if smoke row NAV-6 sees taint.
- **D10 (v0.1.0 layering, not the standard):** the docked Recipe Tree takes ProfessionsFrame's strata, read through `Compat.FrameStrata`, and only the floating placement is HIGH (`LAYERS.STRATA.WINDOW`). This keeps v0.1.0's docked layering. It does not cover panels pushed beside ProfessionsFrame, such as the character pane. Smoke TREE-15 checks it.

## Plan review dispositions (2026-12-04, review of ab1a7c0)

Settled the conforming way, so no register row is needed (the bump is now settled by owner ruling 5):

- **`tree.open` is a preference (review item 4).** It becomes a `bool` schema row, default true, `skipRender = true`, written through `NS.SetByPath` by `modules/RecipeTree.lua`, with no panel control (architecture-§5). It is not drag-only state. If `skipRender` is not honored on a `bool` row, stop and flag it (M2).
- **The version bump (review item 7).** Owner ruling 5 (2026-12-04): the answer "0.2.0" is the explicit instruction to release v0.2.0, so M8 has no hold point. It runs the bump, the README Version History, the automated-tests release record and the `Release v0.2.0` commit, then pushes the branch, under their own ledger row. It does not merge or tag; the tag is made at merge time after the owner's merge go-ahead.

Every other finding is fixed in the milestone named:

| Finding | Where it is fixed |
|---|---|
| HeaderButtons extras and `SetArt` take art names, not `NS.Icon` paths | Builder decisions *Icon arguments*; M2 Step 3; M3, M4 tests and Step 3 |
| Degraded `NS.Widgets` lacks `ContextMenu`, `Bar`, `BarStyle`; parity suite | Builder decisions *Degraded load*; M4 and M5 Files and tests |
| The skill came from the open profession, not the recipe's | Builder decisions *The player's skill*; M5 `Compat.ProfessionSkill(recipeID)`, probe row, test |
| The dock mark only docked; docking with Professions closed | Builder decisions *Drag to float, dock mark*; M2 tests |
| M2's file list missed callers of the old modules and `performance.md` | M2 Files, Test list and done check; perf bracket decision |
| The Mats Tree had no action bar | Builder decisions; M4 Files, tests, MATS-5 |
| `DEPENDENCIES.md` had no Auctionator entry | M5 Files and docs; M8 Step 2 |
| M0's doc ripple (README line 46, no herb smoke row, sign-off range) | M1 Files and Step 3 (BADGES-6); M8 Step 3 |
| `Placement()` used the follower's shown flag; binding-then-open | Builder decisions *The placement rule*; M2 tests; TREE-16 |
| Escape while docked | Builder decisions *Escape while docked*; M2 test; TREE-21 |
| The button hid the tree while it showed another root | Builder decisions *The button's toggle*; M2 interface and test |
| `NS.Tip` does not exist | Builder decisions *The tooltip handle*; M3 Interfaces and test |
| `Classify:BestVendor` takes a sources table; TreeModel's `vendorPrice` copy | Builder decisions *Prices*; M5 Files, interface and test |
| The Bar's `row` preset hides markers; D8's reason | Builder decisions *The skill bar*; M5 tests; D8 reworded |
| No repaint on late item or spell data; profit on a partial total | Builder decisions *Late item and spell data* and *Profit*; M5 tests |
| The `OpenRecipe` probe row already exists; the forever-quirks bullet | M4 Files (keep the row) and docs (rewrite the bullet) |
| `FLY_HINT_H` left behind | M7 Files |
| The M8 ledger row could not record its own hash | Run ledger rule; M8 Steps 5 and 9 |
| The layering risk was aimed at the wrong thing | Builder decisions *Docked* (pf's strata); D10; TREE-15; *Open questions* |

Skipped: none.

## Open questions and risks

- **Leftover brand surfaces: open, for the owner (raised in the M1 review).** Ruling 1 limits "Ka0s TradeCraft" to the TOC Title and the top-level settings page (`settings/OptionsSetup.lua:19` `parentTitle`, `settings/General.lua:47` `addonName`); ruling 6 settles the tooltip block, test mode's sample and the binding category (`modules/TreeWindow.lua:300`). These player-facing surfaces still print `C.BRAND` ("Ka0s TradeCraft") and need one ruling that covers them all (`C.BRAND_SHORT` "TradeCraft", or keep):
  - in-game chrome: the launcher label (`core/LauncherSetup.lua:48`), the debug console title (`core/DebugLogSetup.lua:95`), the perf window title (`core/PerfSetup.lua:53`), the skin-owner label (`core/SkinSetup.lua:257`), and the mats bar's drag-handle tooltip title (`modules/MatsBar.lua:397`, which M7 rewrites to `TradeCraft - Mats bar` under ruling 1 anyway);
  - chat: the disabled-gate line (`settings/Slash.lua:106` `DisabledLine`) and the slash library's `brandName` (`settings/Slash.lua:127`), the diagnostics dump markers (`core/DebugLogSetup.lua:124` `brandName`), the Schema error and warning prefixes (`settings/Schema.lua:93`, `:103`, `:105`, `:163`), and the LibKa0s-missing message (`core/Namespace.lua:19`, the literal in `locales/enUS.lua:245`).
  **Resolved by owner ruling 7 (2026-12-04, applied with M6):** the debug console and the perf window are TradeCraft's own windows and read `TradeCraft - Debug` and `TradeCraft - Perf`; the launcher label and the skin-owner label keep `Ka0s TradeCraft` (they list the addon among others); the chat prefixes, the diagnostics markers, the Schema prefixes and the LibKa0s-missing message keep `C.BRAND`; the mats bar's drag-handle tooltip title is M7's (ruling 1).
- **Thresholds: resolved** (owner ruling 2, 2026-12-04). WoW Forever's recipe info likely carries no skill thresholds, so `Compat.RecipeSkillThresholds` falls back to LibKa0s-Recipes-1.0's `min`/`yellow`/`gray` (wago `wowf` DB2 SkillLineAbility, MIT-clean, our own generated data), with green `floor((yellow + gray) / 2)`. The bar and the chance show at release for every recipe the library knows; the client fields win once the probe names them.
- **APIs unverified on WoW Forever:** `C_TradeSkillUI.OpenRecipe`, `C_TradeSkillUI.GetProfessionInfoByRecipeID`, `C_Item.GetItemSpell` + `C_Spell.GetSpellDescription`, `Spell:ContinueOnSpellLoad`, `GetChildProfessionInfo().skillLevel` and Auctionator's API. Each is guarded, has a probe row, and degrades to a hidden line.
- **Layering:** Blizzard menus open at FULLSCREEN_DIALOG (frame-layering-§1), so they do not sit under our windows. The real risk was a HIGH docked tree covering UI panels pushed beside ProfessionsFrame (the character pane) and other addons' MEDIUM windows on that edge. The docked placement therefore takes ProfessionsFrame's strata (D10). Smoke TREE-15 opens the character pane with Professions and checks the side tabs.
- **Escape order on Forever:** whether `CloseWindows` hides ProfessionsFrame before `CloseSpecialWindows` reaches the tree is unverified. The same-frame guard covers both orders. Smoke TREE-21 confirms it.
- **Kit mocks:** the kit may not mock `W.ContextMenu`, `W.Bar` or `SortHeaderBar` in full. The suites spy on `NS.Widgets` and `NS.Skin` members, and a missing mock shape is a kit follow-up in LibKa0s, never a `tests/_kit/` edit.
- **Size:** M3 is the largest milestone (chrome plus rows plus the Footer move). If its review finds too much, split the row work (`TreeRows.lua`) into its own commit within M3.
- **Follow-up (v0.2.0 review F-004, skipped for this release):** add two offline perf scenarios, the Mats tree on a used-in root (`matsTreeBuild`) and `treeBuild4` with a mocked Auctionator (`treeBuild4Auction`), with their rows in `docs/performance.md`; until then neither path has a number.
- **Follow-up (v0.2.0 review F-005, skipped for this release):** raise the frame-fidelity mock in `tests/tree_env.lua` (OnShow/OnHide propagation, parent-walking `IsVisible`, recorded anchors, the movable flag) as a LibKa0s kit issue, then name it in that file's header and drop the overlap after the re-vendor; never a `tests/_kit/` edit.
