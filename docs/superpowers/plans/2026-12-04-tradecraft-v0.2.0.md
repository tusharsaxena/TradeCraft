# Ka0s TradeCraft v0.2.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan milestone by milestone. Steps use checkbox (`- [ ]`) syntax for tracking. Each milestone is one reviewable unit: implement, review, fix, then the ledger row.

**Goal:** Ship Ka0s TradeCraft v0.2.0, which makes every TradeCraft surface read as a Ka0s window and adds the missing recipe facts and the link between the two trees, as the owner asked after the first in-game look.

**Architecture:** The docked panel and the standalone window become one window, the **Recipe Tree** (`modules/RecipeTree.lua`). It is always parented to UIParent and has two placements: docked beside ProfessionsFrame, anchored to its edge and following its visibility through a follower frame of our own, or floating. A second window, the **Mats Tree** (`modules/MatsTree.lua`), holds the "used in" roots. Both trees and the shopping list share one chrome builder (`modules/TreeChrome.lua`), which uses the LibKa0s skin title bar, `HeaderButtons`, the list header band, `ListRow` washes and `Footer`. A pure card model (`modules/RecipeCard.lua` with `modules/Prices.lua`) feeds the Recipe Tree's right pane.

**Tech Stack:** Lua 5.1 (WoW Forever, Interface 16001), Ace3, LibKa0s v1.127.0 (vendored, never edited), the headless kit (`tests/_kit/`), luacheck, lizard.

**Spec:** `docs/superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md` (amends `docs/superpowers/specs/2026-12-04-tradecraft-design.md`; anything it does not change still applies). Mockup board: https://claude.ai/artifact/J6zKhUZJ5oRub51Fd8PFXH. The v0.1.0 plan `docs/superpowers/plans/2026-12-04-tradecraft.md` holds the house decisions this plan builds on.

**Owner answers relayed with this run (2026-12-04):** the classification fix ships in v0.2.0, not as v0.1.1. Unlimited vendors stay above drops. The UX board picks are 1A, with the recommendations for the rest. Auctionator pricing is approved.

## Run ledger (resume from here)

Worktree `#Worktrees/tradecraft-v020`, branch `feat/v0.2.0` (already checked out; never switch, push, merge or tag). Mark a row when its milestone's last commit lands, in the next milestone's first commit (M8 gets its own ledger commit). **Nothing merges without the owner's go-ahead.**

| Milestone | Status | Commits |
|---|---|---|
| M0 Classification fix (spec decision 1) | [x] done before this plan | aa633ce, merged 772de85 |
| M1 Rename: Recipe Tree / Mats Tree | [ ] todo | |
| M2 One Recipe Tree window: two placements and its ingress | [ ] todo | |
| M3 Ka0s window chrome on the tree view (TC-07 retired) | [ ] todo | |
| M4 Mats Tree window and cross-tree navigation | [ ] todo | |
| M5 Recipe card and reagent card (prices, skill, Use text) | [ ] todo | |
| M6 Shopping list on the chrome | [ ] todo | |
| M7 Mats bar in ConsumableMaster's look | [ ] todo | |
| M8 Release prep for 0.2.0 (no merge) | [ ] todo | |
| M8 Cleanup (after the owner's merge go-ahead only) | [ ] todo | |

Resume rule: read this ledger and `git log feat/v0.2.0`, then restart at the first unchecked row's first unchecked step.

## Global Constraints

- **Client:** Forever only (`## Interface: 16001`, `camelot` only). Gate on every commit: `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed), `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0), `~/.claude/dev-copilot/bin/ka0s-bounded lizard -C 15 -w core modules settings defaults locales` (no warnings).
- **Repo hygiene:** never edit `libs/` or `tests/_kit/`. Never switch branches, push, merge, tag or run a bare `git stash`. Files are CRLF on disk and stay CRLF. Every commit that adds or renames a test regenerates `docs/test-cases.md` (`KA0S_KIT_CLIENT=forever lua tests/run.lua --list`) and the README tests badge.
- **Standard:** the Ka0s WoW Addon Standard v2.126.0 (`WowAddonStandards` `origin/master`). A change that would deviate stops and is flagged (CLAUDE.md). The deviations this plan already sees are listed under *Deviations flagged* below.
- **Taint (carried from v0.1.0):** no field is ever written onto a Blizzard frame. No `CraftRecipe`, no `CraftingPage:Init`, no `ShowUIPanel`. Numeric reads go through `NS.Compat` with the secret guard. "Show in Professions" uses only taint-safe, documented selection calls, and is dropped if none exists (spec 7).
- **Data:** "Skill thresholds come only from the client's recipe info, if WoW Forever exposes them … Without them, the bar and the chance are hidden. Never copy ItemTree or SkillUpForever data." Auction prices come only from `Auctionator.API.v1` when it is loaded, otherwise "no auction data". Prices are read only, and nothing is stored. Vendor buy prices come from ForeverDB, and sell prices from item info.
- **Skill-up chance:** "(grey − skill) / (grey − yellow) between yellow and grey".
- **Classification order (shipped, aa633ce):** crafted, then gathered by a profession (herb or mining node, skinning, or a Herb/Ore/Stone/Leather/Fish category), then unlimited vendor, then mob drop or container, then limited vendor when it is the only source. A limited-stock vendor never makes a mat a vendor mat.
- **Names:**
  - window titles, exactly: `Ka0s TradeCraft - Recipe Tree`, `Ka0s TradeCraft - Mats Tree`, `Ka0s TradeCraft - Shopping List`; the docked placement's title is `TradeCraft - Recipe Tree`;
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
3. **Missing or degenerate skill data:** no thresholds (the expected case until `/tc probe` reports), no skill read, grey equal to yellow, or skill above grey. The bar and the chance hide, nothing divides by zero, and profit per skill-up falls back to per craft. Test: `test_recipe_card.lua` "recipe card: without thresholds or skill the bar and chance hide, grey == yellow never divides by zero" (M5).
4. **Auctionator absent, raising, or with no scan for an item, plus reagents with no price:** the card says "no auction data" and marks the total as partial, nothing errors, and nothing is written to SavedVariables. Test: `test_prices.lua` "prices: Auctionator absent, raising or unscanned reads nil; the card says no auction data and stores nothing" (M5).
5. **A category of 6, 7 or 30 mats, or a bar near the screen top.** Six mats stay one column, and seven become rows of four. The biggest stack sits next to the bar, and the flyout stays on screen. Test: `test_matsbar.lua` "mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar" (M7).

## Builder decisions (spec *Left to the builder*, recorded here)

- **One frame, two placements (spec 6).** `TradeCraftRecipeTree` is always a child of UIParent (HIGH, `LAYERS.STRATA.WINDOW`).
  - **Docked:** anchored TOPLEFT/BOTTOMLEFT to ProfessionsFrame's TOPRIGHT/BOTTOMRIGHT, past the side tabs (`Compat.RightEdgeTabs`, unchanged), `C.RECIPE_TREE.DOCK_W` wide.
  - **Floating:** at `tree.point`, `FLOAT_W` × `FLOAT_H`.
  - **Following the Professions window:** a 1×1 follower frame of ours, parented to ProfessionsFrame (as v0.1.0's panel was), drives the docked window through its own OnShow/OnHide. Nothing is hooked on ProfessionsFrame and nothing is written to it.
  - **Why this shape:** the Footer's pixel watch (`__WatchPixels`, hooksecurefunc on `SetScale` of every ancestor) walks only our window → UIParent, so it never reaches ProfessionsFrame. That is what lets TC-07 retire (M3).
  - **The placement rule:** `Placement()` is `"docked"` exactly when `tree.dock` is true and the follower is shown; otherwise it is `"floating"`.
- **Remembered open state.** `profile.tree.open` is drag-only-style state with no default: nil reads open. It has one named writer, `modules/RecipeTree.lua`.
  - A show through the button, `TREE_TOGGLE` or `ShowRecipe` writes `true`.
  - Any hide the host did not cause (the close mark, Escape, `/tc hide`, the button) writes `false`.
  - The follower's OnHide and the stand-down hide it quietly and write nothing.
  - No migration is needed, because the key is new and has no default (savedvariables-§1).
- **Drag to float, dock mark.** Dragging the docked title bar writes `tree.dock = false` through `NS.SetByPath` (the row the Recipe tree page already has), re-anchors the window at its current screen position and starts moving. The dock mark is one `HeaderButtons` extra, `external-link`, whose face flips with `btn:SetArt("external-link", { 1, 0, 1, 0 })` while floating (the doc's "detach mark turned 180 degrees into the attach mark"). Its click writes `tree.dock = true`.
- **Messages.** `TREE_OPEN` is renamed `TREE_TOGGLE` (`Ka0s_TradeCraft_TreeToggle`, payload `recipeID`), which keeps the catalog at ten, under message-bus.md's trigger.
- **Who opens what.**
  - The Recipe Tree is the launcher's *Show window*, `/tc show|hide|toggle`, the binding, `/tc tree <item>`, an item link's Alt+click and the `Recipe tree ›` button.
  - The Mats Tree is a mats-bar slot click and cross-tree navigation. No new slash verb is added.
- **Following the selection.** The Recipe Tree follows `RECIPE_SELECTED` in both placements while `IsFollowing()`. `ShowItem` and cross-tree navigation pin it, and `ShowRecipe` or the button un-pin it.
- **Skill thresholds (spec 5).** `Compat.RecipeSkillThresholds(recipeID)` reads only the `C_TradeSkillUI.GetRecipeInfo(recipeID)` fields named in `C.SKILL_THRESHOLD_FIELDS`, which ships **empty**, so the accessor answers nil until `/tc probe` reports the names. Filling that table is the follow-up. The probe gains a row listing every field of the selected recipe's info.
- **The skill bar.** The bar is a `W.Bar`: value = the player's skill, max = grey, markers at yellow and green, and a fill colored by the band the skill sits in. Under it, one line gives the four thresholds, each in its band's owner token (`tc.diffOrange`, `tc.diffYellow`, `tc.diffGreen`, `tc.diffGrey`). The library Bar has no multi-color bands, so the four colors live on that line. The owner checks the look in smoke row CARD-2.
- **Auctionator.** `Compat.AuctionPrice(itemID)` mirrors Item Search's `core/CompatSearch.lua`. It reads `Auctionator.API.v1.GetAuctionPriceByItemID(C.PRICES.AUCTION_CALLER, itemID)` under pcall, with `AUCTION_CALLER = "TradeCraft"`, and accepts only a positive plain number. The TOC gains `Auctionator` in `## OptionalDeps`.
- **Prices.** `NS.Prices.Unit(itemID)` tries the best vendor first (`Classify:BestVendor`, ForeverDB only while loaded, never loading it), then the auction price. Profit per skill-up is `profit / chance` when the chance is above 0. With the chance hidden, the line reads per craft; at grey it reads "no skill-ups".
- **"Show in Professions" (spec 7).** It goes through `Compat.OpenRecipe(recipeID)` → `C_TradeSkillUI.OpenRecipe` only, a documented C call whose response Blizzard's own event handler acts on. The menu offers it only for a known recipe, when the API exists and out of combat. `C.NAV.SHOW_IN_PROFESSIONS = true` is a one-line kill switch if smoke row NAV-6 sees taint. This replaces v0.1.0's conservative "Open recipe hidden", because spec 7 asks for the row.
- **Columns.**
  - Recipe Tree: Reagent (flex) / Source (`C.TREE.COL_SOURCE` = 72) / Have (`COL_HAVE` = 56).
  - Mats Tree: Used in (flex) / Uses (44) / Status (80) / Can (44). The Mats Tree has no right pane; its row tooltips carry the detail.
- **Footer text.**
  - Recipe Tree: the left line is "To gather: N · To buy: N (cost)". The craft counts move to the recipe card's header, because the Footer is one line.
  - Mats Tree: "Used in N recipes · K known".
  - Shopping list: the total.
  - Each footer's right line is `v<NS.Version()>`.
- **History (spec 7, ‹ ›).** The Mats Tree keeps one history of the roots it opened, capped at `C.NAV.HISTORY_MAX = 20`; a new open drops the forward entries. Back and forward are disabled at the ends (`SetEnabled(false)` + `SetTint("icon.dim")`).
- **New icons.** `chevron-left`, `external-link` and `transfer` join the `LibKa0s icons:` line in CLAUDE.md. Their files are restored byte for byte from the v1.127.0 tag into `libs/LibKa0s/media/icons/`, and `tests/test_vendor_sync.lua` holds the result (see deviation D6).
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
- Test: `tests/test_locale.lua`, `tests/test_keybinds.lua`, and every suite asserting an old string.

**Interfaces:** none new. Consumers read the same keys under their new text.

- [ ] Step 1: write the failing tests.
  - `test_locale.lua` "locale: \"Mats tree\" names only the used-in tree": walk the raw locale table; every key matching `[Mm]ats tree` is in the test's allow-list `{ "Click: Mats tree · Shift-click: link · Alt-click: hide", "Used in %d recipe · %d known", "Used in %d recipes · %d known" }` (adjust the list only to the used-in direction), and `L["Recipe tree ›"]` exists.
  - `test_keybinds.lua` "keybinds: the binding keeps TradeCraftToggleTree and reads Toggle Recipe tree": `_G["BINDING_NAME_CLICK TradeCraftToggleTree:LeftButton"] == NS.L["Toggle Recipe tree"]`.
  - `test_slash.lua` "slash: help names the Recipe tree": the help lines contain "Recipe tree" and no "Mats tree" for `show`/`hide`/`toggle`/`tree`.
- [ ] Step 2: run the gate. Expect these three to FAIL.
- [ ] Step 3: make the string and doc edits. In the docs, rename the theme and describe each surface by its new name. The roster row is left alone (D5).
- [ ] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean. Regenerate `docs/test-cases.md` and the badge.
- [ ] Step 5: commit `refactor(rename): Recipe Tree and Mats Tree in every string, binding label and doc`.

## M2: One Recipe Tree window, two placements, and its ingress (spec 6)

**Files:**
- Create: `modules/RecipeTree.lua` (`git mv modules/TreeWindow.lua modules/RecipeTree.lua`, then fold in `modules/TreePanel.lua`'s selection callback and edge anchoring). Delete `modules/TreePanel.lua`. It keeps the binding button and `NS.BINDINGS` at file scope, so its TOC line stays in `# Modules`, before `# Settings`.
- Modify: `TradeCraft.toc` (drop TreePanel, rename TreeWindow).
- Modify: `core/Constants.lua`. `C.RECIPE_TREE = { NAME = "TradeCraftRecipeTree", DOCK_W = 520, FLOAT_W = 640, FLOAT_H = 480, GAP = 2 }` replaces `C.TREE_WINDOW` and `C.TREE_PANEL`, and `C.BRAND_SHORT = "TradeCraft"` is added.
- Modify: `core/Bus.lua` (`TREE_OPEN` → `TREE_TOGGLE`), `modules/ReagentBadges.lua` (sends `TREE_TOGGLE`), `core/LauncherSetup.lua`, `settings/Slash.lua`, `core/TradeCraft.lua`, `modules/Diagnostics.lua`, `modules/TestMode.lua` callers (`NS.TreeWindow`/`NS.TreePanel` → `NS.RecipeTree`), `settings/Pages.lua` (`tree.dock` label "Dock beside the Professions window", description says the dock mark and dragging the title bar also set it).
- Modify: `CLAUDE.md` (icons line gains `external-link`), `libs/LibKa0s/media/icons/external-link.tga` (restored from the tag, D6).
- Test: `tests/test_recipe_tree.lua` (replaces `test_tree_window.lua`; the "tree panel:" cases move here from `test_tree_view.lua`), `tests/run.lua` (list, `Kit.skinSwitch` surface names), `test_bus.lua`, `test_reagent_badges.lua`, `test_disabled.lua`, `test_launcher.lua`, `test_slash.lua`.

**Interfaces:**
- Consumes: `NS.TreeView:Create(parent, opts)`, `view:SetRoot`, `view:ShowNode`, `view:Clear` (unchanged); `Compat.RightEdgeTabs(pf, skip)`, `Compat.ProfessionsFrame()`, `Compat.RegisterCallback`.
- Produces:

```
NS.RecipeTree (RT)
RT.Show() -> boolean            RT.Hide()            RT.Toggle() -> boolean       RT.IsShown() -> boolean
RT.ShowRecipe(recipeID) -> boolean        -- follows the selection again; writes tree.open = true
RT.ShowItem(item, mode) -> boolean        -- id or link; pins (stops following); mode "usedIn" kept until M4 moves it
RT.ToggleFromButton(recipeID) -> boolean  -- TREE_TOGGLE's subscriber: shown -> Hide, else ShowRecipe
RT.Placement() -> "docked" | "floating"
RT.Float()  RT.Dock()                     -- write tree.dock through NS.SetByPath, then re-place
RT.IsFollowing() -> boolean   RT.Current() -> recipeID|nil   RT.ShownItem() -> itemID|nil
RT.Frame()  RT.View()  RT.Follower()  RT.Offset() -> px   RT.ApplySettings()  RT.StandDown()  RT.HookItemClicks()
RT.TOGGLE_BUTTON = "TradeCraftToggleTree"
NS.MSG.TREE_TOGGLE = "Ka0s_TradeCraft_TreeToggle"   -- payload recipeID
profile.tree.open   -- nil|true|false, one writer (RT); profile.tree.point -- the floating drop point (unchanged writer: RT's drag stop)
```

- [ ] Step 1: write the failing tests in `tests/test_recipe_tree.lua`.
  - "recipe tree: one frame, a child of UIParent in both placements": `RT.Frame():GetParent() == UIParent` docked and floating; `RT.Frame():GetName() == "TradeCraftRecipeTree"`.
  - "recipe tree: docked anchors past the side tabs at ProfessionsFrame's right edge; there is no edge tab": with a fake 30 px side tab, TOPLEFT is at pf TOPRIGHT x = 30 + GAP; `RT.Tab == nil`.
  - "recipe tree: never writes to ProfessionsFrame": the moved v0.1.0 case, extended with a float, a dock and a pf hide/show.
  - "recipe tree: the Recipe tree button toggles it and remembers": `TREE_TOGGLE(id)` → shown, `tree.open == true`; again → hidden, `tree.open == false`; pf hide+show → stays hidden.
  - Review Focus 1: "recipe tree: docked hides with ProfessionsFrame and returns on its next show only when left open; floating stays". Open docked, fire the follower's OnHide → hidden and `tree.open` still true; OnShow → shown docked. Float it, fire OnHide → still shown.
  - "recipe tree: Escape (a plain hide) remembers closed": `RT.Frame():Hide()` → `tree.open == false`.
  - "recipe tree: dragging the docked title bar floats it where it was; the dock mark docks it". OnDragStart → `tree.dock == false`, its point is relative to UIParent at the old left/top; `hb.extras.dock` click → `tree.dock == true`, anchored to pf; `GetArt()` is `"external-link"` in both, with the crop reversed while floating.
  - "recipe tree: the binding opens it floating while the Professions window is closed, writing no tree.dock".
  - "recipe tree: follows RECIPE_SELECTED; ShowItem pins it until ShowRecipe".
  - The v0.1.0 window cases, renamed: show/hide/toggle, `/tc tree <id>`, refused while disabled, the drop point, HIGH strata and UISpecialFrames, stood down hides and unregisters.
- [ ] Step 2: run. Expect FAIL (`NS.RecipeTree` is nil).
- [ ] Step 3: implement as *Builder decisions* says.
  - The follower is `CreateFrame("Frame", nil, pf)`, sized 1×1, its scripts calling `RT.OnHostShown(true|false)`.
  - The quiet hide sets a local flag around `frame:Hide()`, and the window's OnHide writes `tree.open = false` only when that flag is clear.
  - The edge re-read keeps v0.1.0's "now and next frame" on every host show.
  - The dock mark is a `HeaderButtons` extra `{ key = "dock", icon = NS.Icon("external-link"), tip = … }`.
- [ ] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [ ] Step 5: docs and smoke.
  - `ARCHITECTURE.md`: Overview; Taint Notes (follower frame, nothing hooked on ProfessionsFrame); Known Limitations (the collapse tab is gone); bus row `TREE_TOGGLE`; deviation TC-06's window renamed to the Recipe Tree, `modules/RecipeTree.lua`.
  - `module-map.md`, `schema.md` (`tree.open` under drag-only state with its writer; session state loses the collapse), `data-flow.md`, `settings-panel.md`.
  - `smoke-tests.md`:
    - retire TREE-5 (collapse tab; the number is never reused);
    - update TREE-1, TREE-6 and TREE-12;
    - add **TREE-13** (`Recipe tree ›` opens and closes the tree and the choice survives closing the Professions window and `/reload`), **TREE-14** (drag the docked title bar → it floats where dropped; the dock mark returns it; `/reload` keeps the placement), **TREE-15** (docked clear of ForeverCore's and WhatsTraining's tabs, with no ‹ tab) and **TREE-16** (the binding with the Professions window closed opens it floating).
- [ ] Step 6: regenerate test-cases and the badge, then commit `feat(tree): one Recipe Tree window, docked or floating, opened by its button with the open state remembered`.

**TC-07:** not yet (the tree still draws its host footer). It retires in M3.

## M3: Ka0s window chrome on the tree view (spec 3, 4)

**Files:**
- Create: `modules/TreeChrome.lua` (the shared window chrome), `modules/TreeRows.lua` (row build and paint, out of `TreeView.lua`).
- Modify: `modules/TreeView.lua`. It takes columns, an optional detail pane and an action bar. The old footer band goes: the stepper, Track and + Shopping list move to the action bar, and the roll-up moves to the chrome's Footer.
- Modify: `modules/RecipeTree.lua` (builds through `TreeChrome`; the title follows the placement), `core/Constants.lua` (`C.TREE.COL_SOURCE = 72`, `COL_HAVE = 56`, `ACTION_H = 26`, `HEADER_H = 20`; delete `TITLE_H`, read `title.height` through `S.TitleBar`'s `place`, D7), `locales/enUS.lua` (column titles, `L["v%s"]`, row tooltip lines), `TradeCraft.toc`.
- Modify: `docs/ARCHITECTURE.md`, which **retires TC-07**: the register row goes, and the Taint Notes say why the watch cannot reach ProfessionsFrame. LibKa0s#132 stays open as a library issue but no longer gates anything here.
- Test: `tests/test_tree_chrome.lua` (new), `tests/test_tree_view.lua` (footer cases move to the action bar), `tests/run.lua` (`Kit.skinSwitch`).

**Interfaces:**
- Consumes: `NS.Widgets.HeaderButtons`, `NS.Widgets.TestStrip`, `NS.MakeFooter(parent)`, `NS.Skin.TitleBar`, `NS.Skin.SortHeaderBar`, `NS.Skin.ListRow`, `NS.Skin.Shell`, `NS.Skin.Header`, `NS.Tip.ShowLines` (the existing LibKa0s-Tooltip handle used by `MatsBar.lua`).
- Produces:

```
NS.TreeChrome.Build(f, spec) -> chrome
  spec = { title = string, owner = addonName, close = fn, companion = bool|nil,
           extras = { HeaderButtons extra specs }, columns = { { key, title, width = px|nil (nil = flex), justify } },
           actions = bool, testText = string, onDragStart = fn|nil, onDragStop = fn|nil }
  chrome = { titleBar, title, hb, strip, header, headerTexts = { [key] = fs }, body, actionBar|nil, footer,
             SetTitle(text), SetStatus(text), SetColumns(columns) }
NS.TreeChrome.Title(name, narrow) -> "Ka0s TradeCraft - " .. name | "TradeCraft - " .. name
NS.TreeChrome.VersionText() -> L["v%s"]:format(NS.Version())
NS.TreeView:Create(parent, opts)  -- opts gains: columns (as above, each with cell(node) -> text, token),
                                  -- detail = fn(view, pane, node)|nil, actionBar = frame|nil, onStatus = fn(text)|nil
NS.TreeRows.Build(view, i) -> row     NS.TreeRows.Paint(view, row, node, i)
NS.TreeRows.Tooltip(view, node) -> title, lines   -- what a row's OnEnter shows
```

- [ ] Step 1: write the failing tests in `tests/test_tree_chrome.lua`.
  - "tree chrome: the title reads Ka0s TradeCraft - Recipe Tree floating and TradeCraft - Recipe Tree docked".
  - "tree chrome: the header marks are extras, then settings, then close": `hb.order` for the Recipe Tree is `{ "swap", "dock", "settings", "close" }`. The swap mark ships disabled until M4 wires it.
  - "tree chrome: the column header reads Reagent / Source / Have, painted by SortHeaderBar": spy `NS.Skin.SortHeaderBar` was called with `chrome.header`, and `headerTexts.name:GetText() == L["Reagent"]`.
  - "tree chrome: rows stripe every other row, and hover and selection go through ListRow": spy records `"stripe"` for row 2 and `"selected"` for the selected row; OnEnter records `"hover"`, OnLeave restores.
  - "tree chrome: every row has a tooltip": for each of `view:Rows()`, OnEnter calls `Tip.ShowLines` with the node's name as its title and at least one line.
  - "tree chrome: the footer is the library Footer, the roll-up left and v<version> right": `chrome.footer.right:GetText() == "v" .. NS.Version()`, the left line equals the roll-up text.
  - "tree chrome: the Footer's pixel watch never reaches ProfessionsFrame (TC-07 retired)": open docked; `keys(pf)` unchanged and `rawget(pf, "SetScale") == nil`.
  - "tree chrome: the action bar holds the stepper, Track ×N and + Shopping list, sending TRACK_ADD and SHOP_ADD": the v0.1.0 footer case, moved.
  - "tree chrome: the test strip docks under the title bar and pushes the column header down".
- [ ] Step 2: run. Expect FAIL.
- [ ] Step 3: implement.
  - Mirror ItemSearch's `modules/ItemSearchWindow.lua` for the title bar, marks, strip and `S.Shell`/`S.Header`, and `modules/ItemSearchGrid.lua` for the `SortHeaderBar` band.
  - The body's bottom is `FOOTER.HEIGHT` plus the gap, plus `ACTION_H` while an action bar shows.
  - Row washes come from `S.ListRow(row.frame, state)`; the `tc.pipSubBg` mark is dropped.
  - The Source cell is the node's kind word in its `tc.badge*` token, and the Have cell is v0.1.0's count text.
- [ ] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [ ] Step 5: docs and smoke.
  - `ARCHITECTURE.md` (TC-07 row removed; one line in Overview), `module-map.md`, `data-flow.md`.
  - `smoke-tests.md` gains **TREE-17** (title band, brand, marks and their tooltips), **TREE-18** (column header, striped rows, hover, selection in two skins), **TREE-19** (every row's tooltip opens beside the window) and **TREE-20** (the Footer: hairline, roll-up left, version right, no fill, docked and floating).
- [ ] Step 6: regenerate test-cases and the badge, then commit `feat(chrome): Ka0s window chrome on the Recipe Tree; the library Footer replaces the host footer (TC-07 retired)`.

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
  - `modules/Probe.lua`: the `C_TradeSkillUI.OpenRecipe` fact.
  - `locales/enUS.lua`, `TradeCraft.toc`.
  - `CLAUDE.md`: icons `chevron-left` and `transfer`, plus their files (D6).
- Test: `tests/test_mats_tree.lua`, `tests/test_tree_nav.lua` (new); `tests/test_matsbar.lua` (the slot click); `tests/run.lua` (`Kit.skinSwitch` surfaces "the Mats tree window" and "the Mats tree window in test mode").

**Interfaces:**
- Consumes: `NS.TreeChrome.Build`, `NS.TreeView:Create` with `columns`, `NS.TreeModel:Build({ itemID, usedIn = true })`, `NS.RecipeTree.ShowRecipe/ShowItem`, `NS.Craft:Possible(recipeID)`, `NS.Known:IsKnown`, `NS.RecipeFacts:Get/MakersOf`, `NS.Widgets.ContextMenu`, `Compat.ItemLink`, `Compat.InsertLink`.
- Produces:

```
NS.MatsTree (MT)
MT.ShowItem(item) -> boolean   MT.Show() -> boolean   MT.Hide()   MT.Toggle() -> boolean   MT.IsShown() -> boolean
MT.Back() -> boolean   MT.Forward() -> boolean   MT.CanBack() -> boolean   MT.CanForward() -> boolean
MT.Frame()  MT.View()  MT.ApplySettings()  MT.StandDown()
profile.tree.matsPoint   -- drag-only, no default, one writer (MT's drag stop)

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

- [ ] Step 1: write the failing tests.
  - `test_mats_tree.lua`:
    - "mats tree: a mats-bar slot opens the Mats Tree on the item, titled Ka0s TradeCraft - Mats Tree, with columns Used in / Uses / Status / Can";
    - "mats tree: the marks are back, forward, swap, settings, close": `hb.order` is `{ "back", "forward", "swap", "settings", "close" }`;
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
- [ ] Step 2: run. Expect FAIL.
- [ ] Step 3: implement.
  - The Mats Tree's cells:
    - Used in: the recipe's name, or the item's name on the root;
    - Uses: the reagent count per craft;
    - Status: `L["Known"]` / `L["Not learned"]`, in `sem.good` / `text.muted`;
    - Can: `NS.Craft:Possible(id)` for a known recipe, else `-`.
  - Back, forward and swap are disabled with `SetEnabled(false)` plus `SetTint("icon.dim")`, and enabled with `SetTint(nil)`.
  - The menu opens with `NS.Widgets.ContextMenu(row.frame, rows, { owner = addonName, cursor = true })`. Without the library, a right-click does nothing.
- [ ] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [ ] Step 5: docs and smoke.
  - `ARCHITECTURE.md` (Overview; Taint Notes on `OpenRecipe`), `module-map.md`, `schema.md` (`tree.matsPoint`), `data-flow.md`, `forever-quirks.md` (`OpenRecipe` unverified), `compat-layer.md`.
  - `smoke-tests.md`:
    - new theme **MATS-1..4**: a bar slot opens the Mats Tree with its four columns; back and forward; the drop point survives `/reload`; strata over the Professions window;
    - new theme **NAV-1..6**: the hover mark; Ctrl-click; Shift-click links; the menu's rows; ⇄ swap both ways; Show in Professions selects a known recipe, then craft it → no taint or blocked-action error;
    - BAR-8 updated to the Mats Tree.
- [ ] Step 6: regenerate test-cases and the badge, then commit `feat(nav): Mats Tree window, cross-tree navigation, history and the row menu`.

**TC-07:** already retired. TC-06 is unchanged: the Mats Tree is a secondary window, owing close and settings, and it has both.

## M5: Recipe card and reagent card (spec 5)

**Files:**
- Create: `modules/Prices.lua` (vendor, auction, sell, unit), `modules/RecipeCard.lua` (the pure card model), `modules/TreeCard.lua` (paints a card into the Recipe Tree's detail pane, replacing its source list).
- Modify:
  - `core/Compat.lua`: `RecipeSkillThresholds`, `RecipeInfoFields`, `ProfessionSkill`, `ItemUseText`, `ItemSellPrice`, `AuctionatorLoaded`, `AuctionPrice`.
  - `core/Constants.lua`: `C.SKILL_THRESHOLD_FIELDS = {}`, `C.PRICES = { AUCTION_CALLER = "TradeCraft" }`, `C.CARD` metrics.
  - `core/SkinSetup.lua`: owner tokens `tc.diffOrange` (1, 0.5, 0.25), `tc.diffYellow` (1, 1, 0), `tc.diffGreen` (0.25, 0.75, 0.25), `tc.diffGrey` (0.5, 0.5, 0.5), declared in `NS.SKIN_TOKENS`.
  - `modules/RecipeTree.lua`: `detail = NS.TreeCard.Paint`.
  - `modules/TestMode.lua`: `CardSample()`.
  - `modules/Probe.lua`: rows for the recipe-info field names, `GetChildProfessionInfo().skillLevel`, `C_Item.GetItemSpell`, `C_Spell.GetSpellDescription`, `Auctionator.API.v1`.
  - `TradeCraft.toc`: `Auctionator` in `## OptionalDeps`, and the three files.
  - `locales/enUS.lua`.
- Test: `tests/test_recipe_card.lua`, `tests/test_prices.lua` (new); `tests/test_probe.lua`, `tests/test_test_mode.lua`.

**Interfaces:**
- Consumes: `NS.RecipeFacts:Get`, `NS.Craft:Evaluate/Possible`, `NS.Classify:Primary/Sources/BestVendor`, `NS.Recipes.GatherNode`, `NS.TreeView.SourcesFor(node)`, `NS.Waypoint:To`, `NS.TreeNav.Open`, `NS.Widgets.Bar`/`BarStyle`.
- Produces:

```
Compat.RecipeSkillThresholds(recipeID) -> { orange, yellow, green, grey } | nil  -- only GetRecipeInfo fields named in C.SKILL_THRESHOLD_FIELDS; nil today
Compat.RecipeInfoFields(recipeID) -> { "name=type", ... }                      -- the probe's row
Compat.ProfessionSkill() -> integer | nil       -- GetChildProfessionInfo().skillLevel, else GetBaseProfessionInfo().skillLevel; plain numbers only
Compat.ItemUseText(itemID) -> string | nil      -- C_Item.GetItemSpell -> spellID -> C_Spell.GetSpellDescription; non-empty plain string
Compat.ItemSellPrice(itemID) -> copper | nil    -- C_Item.GetItemInfo's 11th answer; nil uncached
Compat.AuctionatorLoaded() -> boolean           Compat.AuctionPrice(itemID) -> copper | nil  -- pcall; positive plain only
NS.Prices.Vendor(itemID) -> copper|nil   NS.Prices.Auction(itemID) -> copper|nil   NS.Prices.Sell(itemID) -> copper|nil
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
              total, unpriced, auctionData = bool,
              sell = { unit, value, profit, perSkillUp } | nil, auction = { unit, value, profit, perSkillUp } | nil } }
NS.RecipeCard.Reagent(node) -> { itemID, have, need, sources = TreeView.SourcesFor(node), unit, source, usedIn, known }
NS.TreeCard.Paint(view, pane, node)      NS.TreeCard.Lines(view) -> { strings }   -- what the pane shows (the suites read it)
```

- [ ] Step 1: write the failing tests.
  - `test_recipe_card.lua`:
    - "recipe card: skill-up chance is 1 at or below yellow, 0 at grey, (grey - skill)/(grey - yellow) between": with yellow 100 and grey 150, skill 90 → 1, 100 → 1, 125 → 0.5, 150 → 0, 160 → 0; `SkillUpChance(nil, 100, 150) == nil`.
    - Review Focus 3: "recipe card: without thresholds or skill the bar and chance hide, grey == yellow never divides by zero": `Compat.RecipeSkillThresholds` stubbed nil → `card.thresholds == nil`, `card.chance == nil`, and the pane's bar is not shown; `SkillUpChance(110, 120, 120) == 1` and `SkillUpChance(120, 120, 120) == 0`; with skill nil and thresholds set, `chance == nil`; the profit lines read `L["%s per craft"]`.
    - "recipe card: thresholds come only from the client's recipe info, never from LibKa0s-Recipes": `NS.Recipes.Get` answers yellow/gray and Compat answers nil → `card.thresholds == nil`.
    - "recipe card: the Use text comes from the crafted item's spell; none for an item with no Use".
    - "recipe card: one source line per gathered reagent from ForeverDB; none for vendor or crafted reagents; none before ForeverDB loads".
    - "recipe card: the cost table prices vendor first, then auction; it counts the unpriced; the total sums the priced; profit per skill-up = profit / chance": 2 × 12c vendor plus 1 × 50c auction plus 1 unpriced → `total == 74`, `unpriced == 1`; sell 30c × madeMin 2 → `value == 60`, `profit == -14`, at chance 0.5 → `perSkillUp == -28`.
    - "recipe card: at grey the profit lines read no skill-ups".
    - "recipe card: the reagent card shows held and needed, sources with waypoint buttons, the price, and used in N recipes, K known; its link opens the Mats Tree".
    - "recipe card: the pane follows the selected row: a recipe row draws the recipe card, a reagent row the reagent card".
    - "recipe card: building a card never loads ForeverDB".
  - `test_prices.lua`:
    - Review Focus 4: "prices: Auctionator absent, raising or unscanned reads nil; the card says no auction data and stores nothing": three stubs (no `Auctionator`; `GetAuctionPriceByItemID` errors; it answers nil) each give `NS.Prices.Auction == nil`, `costs.auctionData == false`, and `TreeCard.Lines` contains `L["No auction data"]`; a deep copy of `NS.db` taken before equals the after.
    - "prices: the auction read asks Auctionator.API.v1.GetAuctionPriceByItemID with the caller id TradeCraft".
    - "prices: Unit prefers the best vendor, then the auction price".
    - "prices: the sell price is nil for an uncached item".
  - `test_probe.lua`: "probe: reports the recipe-info field names, the profession skill read, GetItemSpell, GetSpellDescription and Auctionator.API.v1".
- [ ] Step 2: run. Expect FAIL.
- [ ] Step 3: implement.
  - The pane draws, top to bottom:
    1. the name, with "Craft now: N · after sub-crafts: +N";
    2. the `W.Bar` skill bar and the colored threshold line (both only with thresholds and skill);
    3. "Skill-up chance: N%";
    4. the Use text;
    5. the source lines;
    6. the cost rows: "N× <item> · <unit> (<vendor|auction>) · <total>", or `L["no price"]` for an unpriced reagent;
    7. the total (marked partial when unpriced > 0);
    8. the sell and auction lines with profit per skill-up.
  - The reagent card reuses the source-line buttons (waypoint click) and adds a link button `L["Open in Mats tree"]`.
  - Pure functions stay in `RecipeCard.lua`, so each painter function stays under CCN 15.
- [ ] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [ ] Step 5: docs and smoke.
  - `scope.md` lifts the v0.1 auction non-goal (read only, nothing stored), and `README.md` FAQ (prices; why the skill bar may be missing).
  - `ARCHITECTURE.md` Known Limitations: thresholds hidden until the probe reports; Auctionator optional.
  - `forever-quirks.md` (thresholds, `skillLevel`, `GetItemSpell` unverified), `compat-layer.md` (seven shims; the count is re-measured), `module-map.md`.
  - `smoke-tests.md` new theme **CARD-1..7**:
    1. `/tc probe` on a selected recipe lists the recipe-info fields; record whether thresholds exist;
    2. the bar and threshold line, if thresholds exist; the owner judges the look;
    3. the chance against a known skill;
    4. the Use text on a potion;
    5. a gathered reagent's source line;
    6. the cost table with Auctionator loaded and scanned, then with Auctionator disabled ("No auction data");
    7. the reagent card's waypoint and Mats Tree link.
- [ ] Step 6: regenerate test-cases and the badge, then commit `feat(card): the recipe and reagent cards, with skill chance, Use text, sources and Auctionator prices`.

**TC-07:** n/a.

## M6: Shopping list on the chrome (spec 3, 4)

**Files:**
- Modify: `modules/ShoppingWindow.lua`. It builds through `NS.TreeChrome.Build` with `companion = true`, title `Ka0s TradeCraft - Shopping List`, columns `{ check (20), Item (flex), Need (44), Price (64) }`, striped rows through `S.ListRow`, row tooltips, an action bar holding Later and Buy, and the Footer (total left, version right). Every buy rule is unchanged.
- Modify: `core/Constants.lua` (`C.SHOP_WINDOW` loses `TITLE_H`), `locales/enUS.lua`.
- Test: `tests/test_shopping.lua`.

**Interfaces:**
- Consumes: `NS.TreeChrome.Build`, `NS.TreeChrome.Title`, `NS.TreeChrome.VersionText`.
- Produces: the unchanged `SW.*` surface plus `SW.Chrome() -> chrome`.

- [ ] Step 1: write the failing tests in `test_shopping.lua`.
  - "shopping: titled Ka0s TradeCraft - Shopping List; a companion with the close alone": `hb.settings == nil`, `hb.companion == true`, `hb.close ~= nil`.
  - "shopping: the column header reads Item / Need / Price".
  - "shopping: rows stripe, hover, and show a tooltip naming the item, the recipes it is for and its price".
  - "shopping: Later and Buy sit in the action bar above the Footer; the Footer's left line is the total and its right line v<version>".
- [ ] Step 2: run. Expect FAIL.
- [ ] Step 3: implement. The checkbox stays in the row (`S.Checkbox`). "Buy missing mats" stays as the action bar's left-hand hint text, so the title can carry the brand.
- [ ] Step 4: run the gate. Expect PASS. The existing SHOP buy cases stay green.
- [ ] Step 5: docs and smoke. Update `ARCHITECTURE.md`'s surface classification (the shopping window is still a companion, now on the shared chrome) and `module-map.md`. `smoke-tests.md` gains **SHOP-9** (title band, column header, striped rows and the row tooltip beside a merchant) and **SHOP-10** (the Footer's total and version; Later and Buy above it).
- [ ] Step 6: regenerate test-cases and the badge, then commit `feat(shop): the shopping list on the Ka0s window chrome`.

## M7: Mats bar in ConsumableMaster's macro-bar look (spec 8, 4)

Copy the look of ConsumableMaster's `modules/MacroBarButton.lua`, `MacroBarFlyout.lua` and `MacroBar.lua`. None of its secure flyout machinery comes across.

**Files:**
- Create: `modules/MatsBarSlot.lua`. `NewButton`, `PaintButton` and the slot tooltip move here from `MatsBar.lua`.
- Modify: `modules/MatsBar.lua` (the backdrop in `bar.bg` / `bar.border`; the `DragHandle` label becomes `C.BRAND`), `modules/MatsBarBar.lua` (the flyout: a column, biggest nearest the bar, rows of four past six, no header and no hint), `modules/MatsBarGrid.lua` (the same slot), `core/Constants.lua` (`C.MATS_BAR.FLY_COLS = 4`, `FLY_COLUMN_MAX = 6`; delete `FLY_HEADER_H`), `locales/enUS.lua` (the flyout header and hint keys go; tooltip keys added), `TradeCraft.toc`.
- Test: `tests/test_matsbar.lua`.

**Interfaces:**
- Consumes: `NS.Skin.IconBorder`, `NS.Skin.HudFont`, `NS.Skin.Text`, `NS.SkinColor`, `NS.Classify:Primary`, `NS.Recipes.ByReagent`, `NS.Known:IsKnown`, `NS.MatsTree.ShowItem`.
- Produces:

```
NS.MatsBarSlot.New(parent) -> button        -- icon with a black edge (S.IconBorder(icon, { hud = true }) -> icon.border),
                                            -- count: S.HudFont, hud.text, BOTTOMRIGHT; label under it: S.HudFont, hud.label
NS.MatsBarSlot.Paint(b, itemID, n, look, info)
NS.MatsBarSlot.TooltipLines(info) -> title, lines
    -- name; "<how gathered> · Held: N"; "Used in N recipes (K known)"; the click hints; C.BRAND last
NS.MatsBarBar.FlyoutLayout(n) -> { cols, rows }   -- n <= FLY_COLUMN_MAX: 1 x n; else FLY_COLS x ceil(n / FLY_COLS)
```

Flyout order (the one rule the layout function does not fix): sort the category's items by count, descending. Slot 1 sits next to the category button: the bottom slot for `up`, the top slot for `down`, the nearest column for `left`/`right`. In the rows-of-four form, the first row is the one next to the button.

- [ ] Step 1: write the failing tests in `test_matsbar.lua`.
  - "mats bar: a slot is a square icon with a black edge, the count in the HUD face at the bottom right and a label under it": spies on `NS.Skin.IconBorder` (`opts.hud == true`) and `NS.Skin.HudFont` (count and label).
  - "mats bar: the bar's backdrop paints bar.bg and bar.border".
  - Review Focus 5: "mats bar: six mats are one column, seven are rows of four, thirty clamp to the screen; the biggest stack is nearest the bar". `FlyoutLayout(6) == { cols = 1, rows = 6 }`, `FlyoutLayout(7) == { cols = 4, rows = 2 }`, `FlyoutLayout(30) == { cols = 4, rows = 8 }`. Opening "up" with counts 5, 20, 10 puts 20 in the slot with the lowest offset from the button. The flyout `IsClampedToScreen()`.
  - "mats bar: the flyout has no header and no hint line": `fly.header == nil`, `fly.hint == nil`.
  - "mats bar: a slot tooltip lists the name, how it is gathered and held, used in, the click hints, then Ka0s TradeCraft last".
  - "mats bar: the drag strip reads Ka0s TradeCraft while unlocked".
  - "mats bar: the grid layout draws the same slot".
  - "mats bar: the flyout opens on hover out of combat only and builds no secure frame" (no `CreateFrame` template containing "Secure").
- [ ] Step 2: run. Expect FAIL.
- [ ] Step 3: implement. Keep v0.1.0's direction choice (screen half) and its `GLOBAL_MOUSE_DOWN` close. The bar layout's category buttons use the same `MatsBarSlot` look.
- [ ] Step 4: run the gate. Expect PASS, luacheck 0/0, lizard clean.
- [ ] Step 5: docs and smoke.
  - `ARCHITECTURE.md` Known Limitations: the flyout's direction rule is unchanged and its shape is new. Also `module-map.md` and `settings-panel.md` (labels and counts rows describe the new look).
  - `smoke-tests.md`:
    - update BAR-6 (flyout) and BAR-13 (tooltip placement);
    - add **BAR-14** (slot look against ConsumableMaster's bar in two skins), **BAR-15** (a category of seven or more mats becomes rows of four, biggest by the bar), **BAR-16** (the slot tooltip's lines with the brand last) and **BAR-17** (the drag strip reads Ka0s TradeCraft while unlocked).
- [ ] Step 6: regenerate test-cases and the badge, then commit `feat(bar): the mats bar in the macro-bar look, a column flyout and slot tooltips`.

## M8: Release prep for 0.2.0, with no merge (versioning-git, documentation, automated-tests)

- [ ] Step 1: mark the M7 ledger row. Run the full gate on a clean tree.
- [ ] Step 2: run the docs sync (`/dev-copilot:sync-docs`, then a de-AI pass on the changed prose).
  - Check that `ARCHITECTURE.md`'s Overview, Message Bus, Taint Notes, Known Limitations, Documentation map and the deviation register (TC-06 renamed, TC-07 gone) match the code.
  - Check `module-map.md` (every new file: `RecipeTree`, `MatsTree`, `TreeChrome`, `TreeRows`, `TreeNav`, `Prices`, `RecipeCard`, `TreeCard`, `MatsBarSlot`; `TreePanel` and `TreeWindow` gone), `schema.md` (`tree.open`, `tree.matsPoint`), `compat-layer.md` count, `settings-panel.md`, `data-flow.md`, `scope.md`, `forever-quirks.md` and README Usage, FAQ and Screenshots.
- [ ] Step 3: check the smoke rows. Every behavior M1–M7 added has a row: TREE-13..20, MATS-1..4, NAV-1..6, CARD-1..7, SHOP-9..10, BAR-14..17. Also:
  - the Index ranges name each theme;
  - TREE-5 is marked retired;
  - *Pending sign-off* gains the row `| Every v0.2.0 check | v0.2.0 (the plan's M1 to M7) | no client run has been recorded yet; the owner runs them on WoW Forever before the merge |`.
- [ ] Step 4: regenerate `docs/test-cases.md` (`KA0S_KIT_CLIENT=forever lua tests/run.lua --list`) and the README badge.
- [ ] Step 5: run `/dev-copilot:wow-standards-audit`, then fix each deviation it reports test-first, or flag it to the owner as a register-row question. Never add a row silently. Then run `/dev-copilot:review` and fix the confirmed findings test-first.
- [ ] Step 6: run `/dev-copilot:bump-version 0.2.0`, the repo's bump procedure (gated on the battery). It bumps `## Version:`, `NS.version` in `core/Namespace.lua`, the test mock's version and the README `## Version History` row for 0.2.0. That row is the player-facing change list. **No root `CHANGELOG.md`** (D2).
- [ ] Step 7: run `/dev-copilot:wow-automated-tests` with `--release 0.2.0`. Expect all four suites green, CCN ≤ 15, `blindFiles` 0. Its ANALYSIS.md records the release-time look at test mode's samples, now including the Mats Tree's and the card's (versioning-git, preview-mode).
- [ ] Step 8: commit `Release v0.2.0` with the record bundle, plus the ledger row.
- [ ] Step 9: **no merge, no tag, no push.** Hand the owner:
  - the smoke checklist (the v0.2.0 rows);
  - the deviations below;
  - the roster-row proposal for WowAddonStandards `standards/ADDONS.md` (D5);
  - the open questions;
  - the merge go-ahead request.

**Cleanup (only after the owner's go-ahead merge of `feat/v0.2.0`):**

- [ ] Run from the main checkout `/mnt/d/Profile/Users/Tushar/Documents/GIT/TradeCraft`:
  - `git worktree remove "../#Worktrees/tradecraft-v020"`, then `git worktree prune`;
  - `git branch -d feat/v0.2.0 fix/classify-limited-vendor`;
  - `git push origin --delete feat/v0.2.0 fix/classify-limited-vendor` (a remote write; run only on the owner's say-so);
  - confirm `git stash list` holds nothing this run created.
- [ ] Mark the cleanup ledger row.

---

## Deviations flagged (owner's call; none applied silently)

- **D1 (versioning-git):** the branch name `feat/v0.2.0` (and `fix/classify-limited-vendor`) does not follow `feat/<YYYY-MM-DD>-<topic>`. The owner created it; this plan does not rename it. Ratify or rename before the merge.
- **D2 (documentation):** the task's "CHANGELOG" is the README `## Version History`, because the standard forbids a root `CHANGELOG.md` in an addon repo.
- **D3 (standalone-windows, *Which marks a window owes*):** the TC-06 waiver (no lock mark) carries over to the Recipe Tree, the renamed primary window. The register row is renamed in M2, and its re-check trigger is unchanged.
- **D4 (standalone-windows, *The footer*):** TC-07 is retired in M3, if the pixel-watch test holds. If it fails, the row stays and the owner rules.
- **D5 (ADDONS.md roster):** the launcher column reads "Show window (the Mats tree)", and after the rename it should read "(the Recipe tree)". That is a WowAddonStandards change; M8 proposes it and does not make it.
- **D6 (library-stack-§7, the icon subset):** M2 and M4 add `external-link`, `chevron-left` and `transfer` to the `LibKa0s icons:` line and restore those three files byte for byte from the v1.127.0 tag into `libs/LibKa0s/media/icons/`. This follows the declared-subset flow and is not a hand edit, and `tests/test_vendor_sync.lua` pins it. Flagged because CLAUDE.md says never edit `libs/`.
- **D7 (standalone-windows, *Window chrome geometry*):** `C.TREE_WINDOW.TITLE_H` and `C.SHOP_WINDOW.TITLE_H` copy `title.height`. These are existing drift, removed in M3 and M6.
- **D8 (spec 5, not the standard):** the skill bar shows its four colors on a threshold line under a single-fill `W.Bar` (the library Bar has no multi-color bands). If the owner wants true bands, that is a LibKa0s issue, not host art.
- **D9 (v0.1.0 Global Constraints):** "Show in Professions" now shows when `C_TradeSkillUI.OpenRecipe` exists, where v0.1.0 kept "Open recipe" hidden. Spec 7 asks for it, and `C.NAV.SHOW_IN_PROFESSIONS` turns it off if smoke row NAV-6 sees taint.

## Open questions and risks

- **Thresholds:** WoW Forever's recipe info likely carries no skill thresholds, so the bar and the chance will be hidden at release. LibKa0s-Recipes-1.0 already carries `min`/`yellow`/`gray` from the wago `wowf` DB2 (SkillLineAbility, MIT-clean, our own generated data). The spec says client recipe info only, so this plan does not use it. The owner may rule that the DB2 table counts as the client's data.
- **APIs unverified on WoW Forever:** `C_TradeSkillUI.OpenRecipe`, `C_Item.GetItemSpell` + `C_Spell.GetSpellDescription`, `GetChildProfessionInfo().skillLevel` and Auctionator's API. Each is guarded, has a probe row, and degrades to a hidden line.
- **Layering:** the docked window is HIGH while ProfessionsFrame is a UI panel. A Blizzard dropdown that opens rightward could sit under it (smoke TREE-15).
- **Kit mocks:** the kit may not mock `W.ContextMenu`, `W.Bar` or `SortHeaderBar` in full. The suites spy on `NS.Widgets` and `NS.Skin` members, and a missing mock shape is a kit follow-up in LibKa0s, never a `tests/_kit/` edit.
- **Size:** M3 is the largest milestone (chrome plus rows plus the Footer move). If its review finds too much, split the row work (`TreeRows.lua`) into its own commit within M3.
