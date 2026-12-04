# TradeCraft window redo Implementation Plan

> **For agentic workers:** each milestone runs implement (test-first) → two review lenses (correctness, standards) → fix, driven by the session's workflow. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Recipe Tree, its card, the tooltips and the tracker read as Ka0s surfaces, and give the mats bar full settings plus item whitelist, blacklist and category control, as the owner approved on the mockup board.

**Architecture:** Same modules as v0.2.0. The tree's header band and the card's sections are re-drawn on LibKa0s skin primitives. The tracker moves onto `NS.TreeChrome`. The mats bar reads a larger `bar.*` schema subtree, plus three new item tables (`bar.always`, `bar.catOf`, `bar.custom`), through one resolver.

**Tech Stack:** Lua 5.1 WoW addon, Ace3, LibKa0s v1.127.0 (vendored), the Ka0s kit's headless harness.

**Spec:** `docs/superpowers/specs/2026-12-04-tradecraft-window-redo-design.md` (decisions 1–10). It amends `docs/superpowers/specs/2026-12-04-tradecraft-v0.2.0-design.md`.

## Run ledger (resume from here)

Worktree `#Worktrees/tradecraft-v030`, branch `feat/2026-12-04-window-redo`, already checked out. Never switch, merge or tag. Only the orchestrator pushes.

Mark a row when its milestone's last commit lands, in a `docs(plan)` commit or in the milestone's `fix(review)` commit.

| Milestone | Status | Commits |
|---|---|---|
| R1 Recipe Tree: one width, header bands, the go column, shopping mark | [x] done (unpushed) | 26d954a, 2604948, 5b02fa6 |
| R2 Recipe card in ItemTree's layout | [x] done (unpushed) | db4b141, 101908c, a176c1b, 3047ea9, 0ad674a |
| R3 Tooltips: no block on our surfaces, a two-line block elsewhere | [x] done (unpushed) | c1ea535, 0942fea, 61893f0 |
| R4 Tracker as a Ka0s HUD | [x] done (unpushed) | 1209750, 902a924, 9c123bb |
| R5 Mats bar settings: Layout and Look tabs | [x] done (unpushed) | 8df6e90, 4be8b37, 1ca2c10, 191f892 |
| R6 Mats bar items: always, never, category overrides, custom categories, slot menu | [x] done (unpushed) | 0c42052, 4240012, 0c865c2 |
| R7 Docs sync, smoke rows, automated-test record (no bump) | [x] done (unpushed) | a1a1e7b, 120e996, 237eac3, 2e2f641 |

Resume rule: read this ledger and `git log feat/2026-12-04-window-redo`, then restart at the first unchecked row.

## Global Constraints

- **Client:** WoW Forever only (Interface 16001); the Forever kit profile.
- **Taint:**
  - never write a field onto a Blizzard frame (use weak-keyed side tables);
  - `hooksecurefunc` post-hooks only;
  - `issecretvalue` and `IsForbidden` guards;
  - nothing protected in combat;
  - GameTooltip only through LibKa0s-Tooltip `Own`/`PlaceBeside` and `NS.Tooltip.ShowItem`.
- **Brand:** titles are `TradeCraft - <Window>`; the tracker reads `TradeCraft - Tracker`. "Ka0s TradeCraft" appears only in the TOC Title and the top settings page.
- **Colours:** skin tokens only.
  - New tokens go in `core/SkinSetup.lua` with `follow` to the nearest library token.
  - A user colour row stores `nil` for "skin default" and is painted through the token otherwise.
- **Settings:** every new setting is a schema row (`settings/Schema.lua` and `settings/Pages.lua`) with a default in `defaults/Profile.lua`, written only through `NS.SetByPath`.
  - Renames and reshapes get a migration in the store's runner, with its test.
  - Every label and tooltip goes through `locales/enUS.lua`.
- **Icons:** only icons on CLAUDE.md's `LibKa0s icons:` line.
  - A new mark that needs another catalog icon draws a glyph and lists the name in `C.ICONS_PENDING`.
  - The owner rules on restoring it (the D6 precedent). Never write under `libs/`.
- **Size and complexity:** no function above CCN 15; files within the standard's size bands. Split before a file passes 1000 lines.
- **Docs:** keep these in step in the same commit: `docs/module-map.md`, `docs/schema.md`, `docs/settings-panel.md`, `docs/data-flow.md`, `docs/smoke-tests.md`, `docs/known-limitations.md`, `docs/test-cases.md` (regenerated from `lua tests/run.lua --list`) and the README badge.
- **Line endings:** files are CRLF on disk; keep CRLF.
- **Version:** no version bump; the owner has not asked for one. The footer shows the current version.

## Review Focus

1. **A skin switch with every window open** repaints the header bands, the card sections, the tracker bars and the mats bar's backdrop, border and slot borders. A custom colour survives the switch.
2. **Narrow and long content:** a 40-character recipe name and a 6-level crafted chain in a 720 px window.
   - Nothing overlaps, and names truncate before the Source column.
   - Nested bands indent and still fold.
3. **An empty whitelist** with "only my Always show list" shows an empty bar with a one-line hint, not a broken frame. Removing a custom category that holds items returns them to their natural category, and the order list stays valid.
4. **The migration from v0.2.0 profiles:**
   - `bar.orientation` horizontal becomes `bar.grow` right, and vertical becomes down;
   - `bar.hidden` survives as Never show;
   - nothing is lost on a profile reset or copy.
5. **Combat:**
   - the slot right-click menu and the settings list editors refuse protected work in combat;
   - "show the bar: out of combat only" hides on `PLAYER_REGEN_DISABLED` without taint;
   - the tracker keeps updating in combat.

## Builder decisions

- **The fold state of a header band** is the tree view's existing expand state; a click on the band toggles it. Ctrl-click opens the other tree, right-click opens the menu, and Shift-click links, as in v0.2.0. Only a plain left click folds.
- **The go column** is 22 px. TreeRows' hover mark moves into it, and the header band's mark sits in the same column so the marks line up.
- **One width:** `C.RECIPE_TREE.W = 720` and `C.RECIPE_TREE.TREE_W = 330` replace `DOCK_W` and `FLOAT_W`. `FLOAT_H` stays.
- **Chance colour** comes from `NS.RecipeCard.BandOf(skill, thresholds) -> "orange"|"yellow"|"green"|"gray"`, which also picks the bar's marker side.
- **R1, decided while building:**
  - A plain click on a band folds or unfolds it AND selects it (`View:Toggle(key, true)`, one paint), so a crafted reagent's card still shows; the chevron alone folds without selecting.
  - Bands take no ListRow wash (no stripe, hover or selection), as Character Ledger's headers take none; they keep `ROW_H` (the pooled list lays rows by index at one height).
  - A band shows the Have cell as its count (the root's `×N`, a crafted reagent's have/need) and hides the Source cell; its name runs up to the count. The fill is inset by the band's depth so nested bands indent.
  - Bands are the Recipe tree's only; the Mats tree draws none. The go column (and its header slot, an unlabeled `go` column) is in both trees, since they share `NS.TreeRows`.
  - The go mark is a LibKa0s-Widgets `HeaderButton` with the declared `external-link` art (`>` glyph fallback), its row enter and leave hooked after the mark's own hover paint; it has no tip of its own (the row's tooltip is up). `C.TREE.MARK_W` and the `Mats tree` locale key are retired; `C.TREE.GO_W = 22`.
  - `C.TREE.TREE_SHARE` is retired: `TV:Create` takes `opts.treeWidth` (default `C.RECIPE_TREE.TREE_W`), clamped to what the window leaves.
  - The shop mark's art is `cart` (in the catalog, not declared), listed in `C.ICONS_PENDING`; it draws a `$` glyph until the owner rules (D6 precedent). `NS.ShoppingWindow.Toggle()` opens as `/tc shop` does (beside a vendor when one is open) or closes; R6's slot menu can reuse it.
  - Smoke IDs: TREE-21 and TREE-22 were already taken (Escape with both windows; the reagent row's item tooltip), so the plan's TREE-21/22/23 landed as **TREE-23** (one width), **TREE-24** (bands) and **TREE-25** (shop mark).
- **R1, decided in the review fixes (fix(review)):**
  - **The root band's plain click only selects it** (the recipe card comes back, the tree stays open); its chevron folds it. A nested band's plain click still folds and selects. Reason: the root band is the only way back to the recipe card, and folding it emptied the tree every time. This narrows spec decision 2 ("a click anywhere on the band folds") for the root alone, the smallest change that fixes it. **Pending the owner's ruling**; the review's other option (every band: the first plain click selects, a click on the selected band folds) is the alternative.
  - **A selected band shows the list's selection** (S.ListRow `selected`: the wash and the `list.selOutline` edge); bands still take no stripe or hover. Character Ledger's headers are never selectable, so its no-wash rule did not cover a band that can be.
  - **The band's name is a size up:** its own GameFontNormal string (`row.bandName`, `heading`) beside the plain row's GameFontHighlightSmall one (`row.plainName`, `body`); `row.name` is the one in use. `ROW_H` stays.
  - **The row's note is on the reagent card** (muted, under the name) and **always in `TR.ItemExtras`**, whatever the TradeCraft block wrote: "not learned", a cycle and the depth cap were shown nowhere live after decision 3 took the row's sub-text off. R3's own-surface tooltip rework must keep the note on the card. (Replaced by R3's decision below: the note stays on the card only and leaves `TR.ItemExtras`.)
  - **The select button spans to the row's right edge** (under the go column), so a pointer entering from the card pane's side gets the hover, tooltip and mark at once; the mark (a frame level above) takes its own clicks while shown.
  - **The go mark's click goes through HeaderButton's `onClick` spec** (no SetScript over the widget's handler); `m.goW` is gone (the test records the laid-out SetSize); `TR.PaintBand` returns nothing.
  - **Docked overflow:** 720 px docked and unclamped is recorded in docs/known-limitations.md; TREE-14 and TREE-23 ask the tester to note the cut at the default scale. A fallback (float, or dock on the host's left) waits on the owner after that in-game check, since decision 1 fixes the width.
- **R2, decided while building:**
  - **The skill bar is plain textures** (`modules/TreeCardBar.lua`, `NS.TreeCardBar`), not LibKa0s's W.Bar: W.Bar's segments shade one hue up to a value and never draw marker labels, and the spec wants four colored bands at full width with labels under them. It needs no library, so the Widgets stub's `Bar` and `BarStyle` (no caller left) are dropped, with the parity test's list. New owner tokens `tc.barEdge` (follows `bar.border`) and `tc.barMarker` (follows `text.body`).
  - **The gray tail** runs `C.CARD.TAIL` (10%) of orange..gray past gray, at least one point (the mockup's 110 → 118 over 40..110). The "You: N" label is kept `C.CARD.YOU_HALF` px inside the bar's ends.
  - **Fonts:** card body GameFontHighlight (`normal`), heads GameFontNormal (`head`, `heading` role), the title GameFontNormalLarge, notes and the caption GameFontHighlightSmall; one string per size per part (a skin keeps a string's stock size). `C.CARD.WRAP` 38 → 52 for the larger body font in the 390 px pane; `C.CARD.BAR_H` 12 → 14; `C.CARD.INDENT` retired.
  - **The line list** (`TV.PaintLines`) takes per line a role, a font, a gap above, a height, a right-aligned value (`right`, `rightRole`, `rightFont`) and a small muted `note`. The scroll offset stays in lines; the pane paints into max(`LINES_MIN` plain lines, its height).
  - **The price source sits just before the price** (right side, small and muted), not straight after the name as in the mockup, so a long name is cut before it (Review Focus 2) with no width measuring.
  - **Profit** follows each sale's value in its right cell, and one muted caption line under the table names the figure ("profit per skill-up", "profit per craft", "profit per craft · no skill-ups", or "N reagents have no price" while partial), as the mockup's "profit per skill-up" caption. No vendor sell price reads `no price` at the right. The mockup's hairline over Reagents is not drawn.
  - **Gathered lines** (`RC.Gathered`): the best row's kind (Herb node or Mining node by the item's subtype, Node, Skinning, Drop; the subtype without a row), the node's required skill from `NS.Recipes.GatherNode` (a node's own name is never written) or the creature's name when it differs from the item's, and the zone of the nearest spot through `NS.Waypoint:Pick`.
  - **The reagent card's heads** are Sources, Price (the price at the right) and Recipes.
  - **`Card.Lines(view)`** now lists every built line, scrolled into view or not (note and right tab-joined), and `Card.Entries(view)` hands the entries to the suites.
  - Smoke: CARD-2..7 rewritten for the new layout, **CARD-8** added (the bar against ItemTree's), a pending sign-off row for CARD-2..8.
- **R2, decided in the review fixes (fix(review)):**
  - **The bar's orange start is an estimate for nearly every recipe.** LibKa0s-Recipes' `min` is MinSkillLineRank (1 for 2,475 of the 2,491 recipes with thresholds), so `RC.SkillBar` starts the scale at max(orange, yellow - (gray - yellow)): the orange band is never wider than yellow..gray. When that cuts orange short the model is `open`: the first number reads `<N` (new key `L["<%d"]`) and the card prints no "Skill range starts at" line. The chance still reads yellow and gray only, and "learnable" still compares the skill to the record's own orange. Reading the teaching item's required skill (the review's other option) was not taken: Compat has no read for it.
  - **Threshold numbers are measured** (`GetUnboundedStringWidth`, else `C.CARD.CHAR_W` a character) and placed gray first, then the first, then yellow and green; one that would come within `C.CARD.TICK_GAP` px of a placed one hides. This also covers yellow = orange.
  - **Thresholds out of order draw no Skill section** (`RC.SkillBar` answers nil unless orange <= yellow <= green <= gray), and `xOf` answers 0 on a scale with no span.
  - **A detail line's right-hand value and note are cut first** so the name keeps `C.TREE.NAME_MIN_W` (120 px) of the pane. The two reviews proposed a minimum name width and a 0.6 share for the right side; the minimum name width was taken, since it is what Review Focus 2 protects.
  - **The gathered "where" stays right-aligned**, now small and muted (`rightFont = "small"`), not the mockup's left-aligned second column: the line list has no second column, and right-aligned keeps the one cut rule (the name is cut before it).
  - **The zone of a gathered line** is left out when `NS.Waypoint:Pick` answers `far` (no spot on the player's continent), and kept per gathering row (`kind:id`) until `ZONE_CHANGED_NEW_AREA` or `FDB_LOADED` (`RC.ForgetZones`, a new feature-event row `OnCardZoneChanged` and a bus target in `modules/RecipeCard.lua`), so a card rebuild scans no spots.
  - **Cost table details:** one of a reagent reads its name alone (no `×1`); a missing vendor sell price and "No auction data" are muted like every other missing price; the auction source reads `Auctionator` (it is the only auction source; `L["auction"]` retired). The mockup's "today" is not shown: Auctionator's public API gives no scan age.
  - **The chance's percent** goes through `L["%d%%"]`; the bar's textures keep their token's alpha.
  - **The card suites split:** the R2 layout cases moved to `tests/test_recipe_card_layout.lua`, the shared fixture to `tests/card_env.lua` (the two reviews proposed different cuts; the R2 layout cases are the one cohesive block).
  - **db4b141 is red on its own** (the kit's skin-values suite, which scans tracked files only, flagged the bar's white placeholder; a176c1b fixed it). History was not rewritten: that needs the owner's go-ahead before the orchestrator pushes (a fixup of a176c1b into db4b141 and an autosquash would make it green). From here on, `git add -N` a new file before the pre-commit gate run.
- **R3, decided while building:**
  - **How our own surfaces lose the block:** the post call (and the `OnTooltipSetItem` fallback) writes nothing inside `ShowItem`'s own `SetItemByID` (the `filling` flag) or on a tooltip whose owner, read pcall- and secret-guarded, is one of our elements in the weak-keyed `extrasFor` table (`ShowItem` sets it for every call now, extras or not; `HideItem` drops it). A client refresh under a still pointer therefore brings no block back. The owner is read only while one of our tooltips is up (`next(extrasFor)` first). `TT.WroteBlock` stays (diagnostics and the suites); the extras callback takes no `wrote` argument any more.
  - **The need line** is in `gtip.title` (the mockup's gold), the hint line in `gtip.muted`. A tree row's hint line is the existing `Ctrl-click: the other tree · Shift-click: link · Right-click: menu` (its plain-click hint is dropped: the row says it). A slot's three hints became one key, `Click: Mats tree · Shift-click: link · Alt-click: hide`, kept to one line (wrap = false).
  - **A slot the shopping list does not need** shows `Held: N` as its need line (spec 6 names only the shopping-list need; a slot always has a count). The slot's own used-in line (`Used in N recipes, K known`) is gone with the block-off branch.
  - **The row's note and Source leave the item tooltip:** the note is on the card (R1's rule) and the Source in its column; spec 6 allows the need and one hint only.
  - **Line 1 elsewhere** is the badge and the best spot joined with `%s · %s` ("Vendor · 60c · 2 sellers · Nearest: X, Zone", "Crafted · Made by X", "Gathered · Herb · Best: X (30%)"), in the kind's token, with no `• ` bullet. A gathered item the recipe card can place reads `Gathered · <RC.Gathered>` ("Gathered · Herb node · Herbalism 50 · Ashenvale", the mockup's line); RC.Gathered's zones are kept per row, and a combat fill never reaches it.
  - **Line 2** counts the known recipes only and is left out when none is known (no "Used in 0 of your recipes").
  - **Before ForeverDB loads** a crafted item reads `Crafted` alone (it no longer adds "Sources: open the Recipe tree" under it); anything else reads the pointer line. In combat only `Crafted` and used-in; an item with nothing to say gets no block (nil, not an empty block).
  - **Shift** writes the badge, then every source under it, then used-in: more than two lines by design (spec 6: "Shift still lists every source").
  - **The memo key drops the bag generation:** no line reads the bags since the held line went.
  - **Review fixes (61893f0):** a tree row's hint line is kept to one line (wrap = false), as the slot's is, and a view that is not live (test mode, a static view) gets no hint line at all, because its Ctrl, Shift and Right-click (`TN.OpenMenu` too) do nothing there. The existing hint key is kept rather than the mockup's shorter `Ctrl-click: other tree` wording: the recipe row's Ka0s tooltip shares the key.
  - **The test-mode sample** keeps its `Test mode: sample data` marker as its first line (preview-mode: the block says it is sample data), then the live block's two lines; three lines in test mode only. The recipe names, held count and category left the sample.
  - **The tooltip setting's description** now says the block is for item tooltips outside TradeCraft (source, and how many of your recipes use it).
  - **Locale keys retired:** `• %s`, `Hold Shift for every source`, `Held: %d · Bar category: %s`, `Click: Mats tree`, `Shift-click: link`, `Alt-click: hide`. The setting label `Hold Shift for detail` stays.
  - **Smoke:** the plan's "TIP rows" are TOOLTIP-1..3 (rewritten); BAR-16 and TREE-22 rewritten (no block, need and one hint), the test-mode row's tooltip line updated, and a pending sign-off row for TOOLTIP-1..3, BAR-16 and TREE-22.
  - The planned "tooltip.enabled off writes nothing" case was already green (it is the v0.2.0 switch case, renamed); a new case holds that the switch leaves our own surfaces' lines in place.
- **R4, decided while building:**
  - **The marks are lock · settings · close**, not the spec's "lock and close" alone. The tracker is a display the player keeps on screen and moves with Locked, so it is not a companion, and standalone-windows (*Settings is on every window but a companion*, *A primary window carries close, settings and lock*) owes it the settings mark. Dropping it would need `settings = false` with a `settingsOptOut` reason and a register row. The settings mark opens the Shopping and tracker page (`NS.OpenOptionsPanel("shop")`). **Pending the owner's ruling**; the waiver row is the alternative.
  - **The chrome:** `NS.TreeChrome.BuildHud(f, spec)` builds the title bar and its marks alone (no test strip, column header, body or Footer) and paints the shell and the title band as `Build` does. `chrome:HeightFor` counts the title bar and the content on a HUD chrome. `spec.settings` now reaches `W.HeaderButtons` (the tree windows pass none, so nothing changes for them). The tracker keeps its own `dock = "hud"` test strip outside its edge. `f.header` is the title bar, so the drag stays on it.
  - **The rows are split into `modules/TrackerRows.lua`** (`NS.TrackerRows`: the band and the mat row, build and paint), loaded before `modules/Tracker.lua`. Tracker.lua would have stayed inside the band, but the split keeps layout and look apart.
  - **The tokens:** `tc.barTrough` follows `bar.bg` (the mockup's #0d0c0a) and `tc.barFill` follows `bar.fill` (the mockup's blue). The library has no bar done token, so `tc.barDone` follows `sem.good` (the mockup's green). The bar's 1 px edge reuses R2's `tc.barEdge`. The band's count is in `tc.pipFull`, as the Recipe tree root band's count is, and its fill is `tc.headerBg`.
  - **The kind colors leave the bars:** a fill is in-progress or done (spec 7). `TR.Info` still carries `leafKind`.
  - **Fold state is session state** per recipeID (`folded`), as the Recipe tree's expand state is. It is not stored, so `char.tracked` keeps its shape and no schema change is needed. Only a plain left click on a band folds it (a Shift-, Ctrl- or Alt-click does nothing, through `NS.Compat.Modifiers`), and the fold is cleared when the recipe is untracked or tracked anew. The band carries no menu, so there is nothing for a Ctrl- or right-click to keep.
  - **Sizes** (`C.TRACKER`) come from the mockup: `BAND_H` 26 with a 6 px side pad and gap (`BAND_PAD`, `GAP`), `LEAF_H` 36, `BAR_H` 14 (was 6), `INSET` 8. `HEADER_H` and `LINE_H` are retired, since the title bar takes the skin's `title.height`. `WIDTH` is 310 (was 220), not the mockup's 270: with three marks (72 px) a 14 pt centered `TradeCraft - Tracker` (about 150 px) needs a title bar of at least 302 px to clear the lock mark (review fix). If the owner rules the settings mark off, 270 fits again.
  - **Text:** the mat's name sits alone on its line. The count is `L["%d / %d"]` in the bar, capped at the need. A covered mat no longer reads "done", because the done color says it. A ready recipe's band reads `<name> · ready`. The lock mark's tooltip says what a click does (`Lock the tracker` / `Unlock the tracker`). Locale keys retired: `%s %d/%d`, `done`. Added: `%d / %d`, `Unlock the tracker`.
  - **No row stripe:** the mockup's every-other-row wash is not drawn. A mat row is a plain frame with no list-row wash, and the bar already marks each row.
  - **Combat (Review Focus 5):** everything is plain frames and textures. A bag change repaints in combat, a band folds in combat, and the suite walks the frame tree to check that no frame uses a secure template.
  - **Smoke:** TRACK-1..4 are rewritten. **TRACK-5** (the Ka0s HUD look, a skin switch, combat) and **TRACK-6** (folding bands) are added. TEST-1's tracker line is updated, and a pending sign-off row covers TRACK-1..6.
  - **Review fixes:** the two reviews disagreed on the settings mark: one offered dropping it (spec 7, a register row) or widening, the other held that standalone-windows requires it. The mark stays and the tracker widens to 310 px, so it stays in the standard and the owner's pending ruling stays open (dropping the mark later is one spec field). The fill is sized against the trough (`BarWidth` takes off the title bar's `NS.TreeChrome.TITLE_INSET`), so a full bar no longer spills 2 px past it. A modified click no longer folds a band. The band is the mockup's 26 px with a 6 px pad. The lock's tooltip on screen follows a click. The fold is cleared on Remove and on a fresh Add. The `tracker.locked` row's description says title bar (locale key renamed). TRACK-1, -4, -5 and -6 gain a line each.
- **R5, decided while building:**
  - **The suite split** landed first and alone (8df6e90): the fixture in `tests/matsbar_env.lua`, the layout cases in `tests/test_matsbar_layout.lua`, the look cases in `tests/test_matsbar_look.lua`; no case changed.
  - **Tabs are schema groups** (the Options composer's tabbed page already supports host tabs): Layout (subsections Bar, Flyout), Look (Backdrop and border, Slots, When to show, Colors), Items (`bar.hidden`, drawn by a host tab) and Order (`bar.order`, a host tab). The Never show list moved from the old "Order and hidden mats" tab to Items, where R6 adds the rest. The page moved to `settings/PageMatsBar.lua` for cohesion (Pages.lua was not near its band); Pages.lua builds it from `NS.Settings.MatsBarPage`.
  - **"Skin default" is stored as `"@skin"`, not nil.** LibKa0s-Schema's reset skips a row whose default is nil and its path would not resolve against the defaults, so the plan's "stores nil" could not reset to the skin. `"@skin"` is the library's own FROM_SKIN value. New maker `M.color(path, default, token, ...)`: validate `"@skin"` or a color, and `skinValue` shows the skin's token in the swatch while on the skin. The library's other convention, a `<key>FromSkin` companion bool beside each swatch, was not taken: it doubles every color row and the spec asks for one row per color. **The owner may prefer the companion**; it is a schema reshape with a migration.
  - **Scale and opacity keep their Master controls paths** (`scale`, `alpha`), as the plan said. The Layout and Look tabs draw them as path-less mirror rows (`get`/`set` through the seam, rendered by an `afterSubgroup` hook), so one setting has one path and two controls. `bar.scale` and `bar.alpha` were not created.
  - **`bar.show` sits beside the Master controls' `visibility`; both apply.** "Out of combat only" hides the bar at the combat-start edge as `outOfCombat` does. "On hover" keeps the bar on screen at alpha 0 until the pointer is over the bar, a slot or the open flyout (geometric `IsMouseOver`, re-read on every enter and leave). `bar.fadeAlpha` (1 = off) and `bar.combatAlpha` (1 = no change) multiply the Master controls' opacity. Unlocked or in test mode the bar is never faded, so it can be found and placed. **The overlap with `visibility` is the owner's to rule on** (folding one into the other would be a reshape).
  - **Defaults keep the v0.2.0 look:** `slotBorder = "skin"` (the owner's "HUD icons keep black edges"), `wrapAfter = 0`, `fadeAlpha = 1`, `combatAlpha = 1`, `flyCloseDelay = 0.3` (the old grace), `iconZoom = 7` (the library's 0.07), `borderSize = 0` (0 = the skin's bar border; a value draws a flat edge of that many physical pixels). The mockup's sample values (Item quality, 8 per row, 60% fade, 0.5 s) are examples, not defaults.
  - **`bar.wrapGrow`** stores any of the four directions (the CLI may set it before `bar.grow`). Its dropdown lists only the two across `bar.grow` (a `values` function), and a stored value along the bar reads as the first across it (down, or right). The migration sets `wrapGrow = "right"` on a vertical profile.
  - **The grid does not wrap;** it reads `bar.grow` up or down as v0.2.0's vertical (columns). Grow left/up mirror the bar layout only.
  - **The slot edge:** "skin" is the library's HUD edge (`S.IconBorder(icon, { hud = true, zoom = false })`). "quality" and "category" draw a 1 px BackdropTemplate edge of ours, a child of the slot's text overlay, over the library's. Quality comes from `Compat.ItemQuality`/`Compat.QualityColor` (`C_Item.GetItemQualityByID`, `C_Item.GetItemQualityColor`, else `ITEM_QUALITY_COLORS`). The zoom is ours (`SetTexCoord`), because the library's zoom only tightens.
  - **Category accents** are six new owner tokens, one per family (`tc.catHerb` follows `sem.good`, `tc.catMetal` `sem.neutral`, `tc.catHide` `sem.gold`, `tc.catFood` `sem.warn`, `tc.catMagic` `sem.info`, `tc.catOther` `sem.unknown`), mapped by `C.CATEGORY_ACCENT`. With `bar.accents` on, a category's label (bar and grid) is drawn in its accent. The "category" slot edge uses the same token.
  - **Short labels** (`bar.labelText = "short"`): Elem., Ench., Leath.; every other category's name is already short.
  - **Labels:** `bar.labelSize` (6..16, scaled by the skin's HUD size) sets the label line at size + `C.MATS_BAR.LABEL_PAD` (`LABEL_H` retired). "Above" puts the label over the slot and shifts the slot down in its cell. A flyout that opens over the label's side clears it.
  - **Migration 1 -> 2** (`core/Database.lua`, per profile): an `orientation` present means a v0.2.0 store, so grow is set from it whatever the defaults merge left, and the key is removed. AceDB strips defaults, so a horizontal bar usually has nothing stored and takes grow right.
  - **Smoke:** BAR-7, -9, -10 and -15 reworded (Bar grows, Order and Items tabs). **BAR-18..22** added, with a pending sign-off row.
  - **Review fixes (fix(review) commit):**
    - **The skin follow is the standard's companion, not `"@skin"`** (both reviews; skinning-§6, §9, options-ui-§16). `bar.backdropColorFromSkin` and `bar.borderColorFromSkin` are bool rows (default true, "Use the skin's color") beside plain `{ r, g, b, a }` swatches with real defaults (Ka0s Default's `bar.bg` and `bar.border`); the swatch stays live and is not read while its companion is on. `M.color` lost its token and `skinValue`, and the sentinel is gone from defaults and RowMakers (so the "one source" nit is moot). The unpushed 1 -> 2 step drops a stored `"@skin"`. This supersedes the earlier "stored as `"@skin"`" decision and fixes the cancel-picker bug (the companion decides what draws). The border block stays hand-written rather than `O.BorderGroup`: a **register row** in docs/ARCHITECTURE.md (no style picker, no class color, English composer words), awaiting the owner's ruling.
    - **Border through `S.BarBorder`:** `S.BarBorder(nil, bar.border, size, size == 0)`; a skin's real style wins over Bar border at thickness 0 (the toggle then reads ticked and dims), a set thickness is flat and the player's.
    - **An open flyout holds the fade** (`OpenKey() ~= nil` counts as hovered); `BL.Close` re-applies it.
    - **Wrap grows:** a change of Bar grows writes `bar.wrapGrow` across it (its onChange), so the dropdown never shows blank. The decision that any of four may be stored stands.
    - **Dimming:** every Look row keeps the bar-off half (`offOr(also)`), and under the grid the wrap rows and the Flyout block dim. Fade when not hovered moved beside Opacity under Backdrop and border, as the mockup has it. The Bar grows, Buttons before wrap and Show the bar tooltips say what the grid ignores and that Out of combat only with the Master In combat never shows the bar.
    - **Flyout scale:** the anchor offsets are divided by the flyout's scale, so the gap and the label clearance stay in bar pixels; the label line is `S.HudFontSize(labelSize, true) + LABEL_PAD`.
    - **Repaint cost:** a slot sets its fonts and edge backdrop, and the bar its backdrop, only when what they would set changed; a skin switch sets everything again.
    - **Quality:** `Compat.ItemQuality` falls back to `C_Item.GetItemInfo`'s third answer; both quality reads are in `/tc probe`, docs/forever-quirks.md and docs/known-limitations.md (with the grid's no-wrap, no-mirror limit).
    - **Category accents are meaning colors** (skinning-§9): the six `tc.cat*` tokens follow no library token and keep their hue under every skin, so metal and other no longer collapse to one gray. Recorded here; the owner may rule otherwise.
    - **Skipped:** none.
- **R6, decided while building:**
  - **The resolver** is `modules/MatsBarItems.lua` (`NS.MatsBarItems`), loaded before `modules/MatsBar.lua`. `CategoryOf` answers the override while it names a category that exists, else `NS.Classify`'s natural one, else "Other" for a non-mat that is on Always show or carries an override (the player asked for it), else nil. `Visible(itemID, held)` answers shown and grayed: Never show wins in both modes; an Always show item shows in both modes, grayed at 0; under "held" every bar item held. The model adds every Always show item none of is held at n 0 (`grayed = true`), so the bag scan never has to see it.
  - **Always show and Never show are kept apart:** adding an item to one takes it off the other (`SetAlways`, `SetNever`; `NS.MatsBar.HideItem` is `SetNever`, so Alt+click and the menu's Never show also take it off Always show). An override equal to the natural category is not stored (picking the natural category in the menu clears it).
  - **Custom keys** are `c` and one past the highest stored (`c1`, `c2`, ...), names trimmed, 1 to 24 letters (`C.MATS_BAR.NAME_MAX`), at most 12 (`CUSTOM_MAX`), refused when they match a built-in or custom name case-insensitively; each refusal is one chat line. `bar.order`'s check now takes every built-in key once plus custom-shaped keys at most once each; a key whose category is gone is read past by `MB.Order()`, which appends any custom category the stored order lacks, in creation order. Removing a category writes `bar.catOf` without its overrides, then `bar.order` without its key, then `bar.custom` (Review Focus 3).
  - **Grayed** is the slot icon's `SetDesaturated` whenever its count is 0 (a category button too, when its whole category is at 0); the count still reads `0`. The plan's test names "always-show items stay at count 0, greyed" landed as "grayed" (the prose suite rejects the British spelling, localization-§5, as R2 and R4 did).
  - **The empty whitelist's hint** (Review Focus 3) is one font string on the bar frame in the slot label's look, one line, `Always show is empty. Add mats on the Mats bar settings' Items tab.`; the locked bar stays on screen sized to it (at least `MIN_WIDTH`, `HINT_H` plus the padding high). Only under "only my Always show list" with that list empty; an empty bar under "held" still hides as before.
  - **The menus** are `NS.MatsBarSlot.MenuRows(info)` through LibKa0s-Widgets' ContextMenu at the pointer (`cursor = true`), on `RightButtonUp`: an item slot (grid and flyout) gets move (a `submenu` of every category in `MB.Order()`, `radio`, the current one `selected`) · always (`selected` while on; a toggle) · never (as Alt+click, with its chat line) · shop (`NS.ShoppingWindow.Toggle`); a category button gets shop · settings (`NS.OpenOptionsPanel("bar")`). **Mats bar settings is disabled in combat** with a tooltip (the settings panel is the client's; Review Focus 5); every other pick writes profile data or opens a window of ours and works in combat. The slot's hint line gained `· Right-click: menu` (one line still), and v0.2.0's "a right or middle click does nothing" case is now "takes no left-click action".
  - **The Items tab** moved to `settings/PageMatsBarItems.lua` (`NS.Settings.MatsBarItems`: its rows and its render), loaded before `settings/PageMatsBar.lua`, which would otherwise have reached about 650 lines (it was not near its band; the split is for cohesion, as R5's page split was). Its sections follow the mockup: Which items (Bar shows, a pick row drawn from the tab's rows), Always show and Never show (`O.IdList`, each entry suffixed with its bar category), Category for an item (a path-less Move it to dropdown, session state and no row, defaulting to the first category in the order, then an `O.IdList`, Move a mat, whose entries carry their category), My categories. **My categories is drawn by hand** (an AceGUI EditBox with Add, then one line per category, its name and `N items`, with Remove): `O.IdList` would print the internal key as the gray id (`Alchemy supplies (c1)`). Its add and remove refuse in combat with one chat line, as the library's id lists refuse theirs. The add boxes' candidates are every item in the bags (Always show and the overrides take any item, not only mats). The id lists' words (Add, Remove, the status lines) are routed through the locale with `O.IdList`'s `strings` (R6 review); only the settings shell's combat notice stays English, a register row (localization-§1).
  - **The Order tab** builds one more drag row whenever a custom category is added (rows are made once and hidden past the order's end), labels a custom row by its name, and exposes the painted labels as `NS.Settings.MatsBarPage.OrderRows()` for the suites.
  - **No migration:** `bar.mode`, `bar.always`, `bar.catOf` and `bar.custom` are new keys with defaults; `bar.hidden` keeps its key and shape as Never show (Review Focus 4 holds unchanged).
  - **The renderer the suites shared** (`renderListsTab`) moved into `tests/matsbar_env.lua` as `E.renderTab`, with `view.all(kind, label)`; the fixture answers `GetCursorPosition` for the menu at the pointer.
  - **R6 review fixes:** a category name counts UTF-8 letters (`MI.Letters`), in `AddCategory` and in `bar.custom`'s check, as the box's SetMaxLetters does; the hint line takes the slot label's look on every lay, so it follows `bar.labelSize`; a Never show entry that is no bar item reads Other; `SetAlways` and `SetCategory` refuse an item `Compat.ItemClass` does not know, and the add boxes say so in one chat line; Move a mat into the category an item already has by nature says `%s is already in %s.` instead of a silent no-op; Mats bar settings' `disabled` is a predicate, so an open menu follows combat's edge (its tooltip, `The settings open out of combat.`, stays on as a plain statement); every Items tab editor (the three lists, Move it to, the name box, each Remove) dims while the bar is off; a case covers My categories' combat refusal.
  - **Departures from the mockup, recorded (R6 review):** Always show and Never show are stacked, not side by side (`O.IdList`'s `columns` packs one list's entries; the canvas has no two-column holder), and an override's category is its gray suffix, not a per-line dropdown (`O.IdList` has no per-entry control): it is changed from the slot menu's Move to category or by Remove and add again. Both are in docs/settings-panel.md; the owner may rule otherwise.
  - Smoke: **BAR-23** (Always show, Bar shows, the hint), **BAR-24** (Never show's add box), **BAR-25** (overrides and custom categories on the bar and the Order tab), **BAR-26** (the menus, in combat too); BAR-16's hint line updated; a pending sign-off row for BAR-23..26 and BAR-16. docs/known-limitations.md: a custom category takes the Other family's accent and keeps its full name under Short name; Always show counts the bags only.
- **R7, decided while building:**
  - **Test-first for a docs milestone:** R7 names no failing tests, so the doc sync is held by a new suite, `tests/test_docs.lua` (five cases), written and run red first: the module map against the TOC's load order (green from the start, a guard), the smoke index's ID ranges against its checks (red: BAR-1..22 while BAR-23..26 existed), a pending sign-off row for the round (red: none), the hub's links to every design and plan (red: the window redo's were missing) and the README's FAQ and Usage naming the shop mark, the slot menu's Open the shopping list, `/tc shop`, Always show, Never show and Move to category (red).
  - **The round's sign-off row** is one row, Origin `the window redo round (R1 to R6, gathered at R7)`, listing every check R1..R6 added or rewrote (TREE-14, TREE-17, TREE-22..25, NAV-1, CARD-2..8, TOOLTIP-1..3, BAR-7, 9, 10, 15, 16, 18..26, TRACK-1..6, TEST-1, found by mapping the round's smoke-page diff to its checks); the per-milestone rows stay, since they say what each leaves unverified. R1 had no row of its own; the round row covers TREE-14, -17, -23..25 and NAV-1.
  - **README:** Usage says the recipe and crafted reagents are bands (a reagent's band folds on a click, the root's selects, its arrow folds) and names the shop mark; the shopping list paragraph names its three ways in; two FAQ rows added (Where is the shopping list?; keep, hide or move a mat). The badge reads 641/641. No Version History row: no bump.
  - **ARCHITECTURE.md:** the overview links the window redo's spec and plan and names the item resolver, the Layout and Look tabs, the slot menus and the tracker HUD. The bus (ten messages), the slash surface (25 verbs) and the event rows did not change, and no new deviation row was needed.
  - **known-limitations.md:** three owner-pending rulings that change what the player sees are now listed: `bar.show` beside the Master visibility, the root band's plain click, the tracker's 310 px width with its settings mark. The module map already matched the TOC (now held by the suite).
  - **The automated-test record** (`docs/automated-tests/20261205-023503/`, non-release, `forever` profile, clean at a1a1e7b) is green. Its analysis flags that the mats bar refresh scenarios do more API calls and allocate more per rebuild since R5 and R6 (`barRefresh200` 207 -> 356 API calls per iteration). That is recorded as an action to profile, not fixed here (perf gates neither the run nor the commit). The `../LibKa0s` link beside the worktree was made for the run and removed after it.
- **The new bar schema paths** (all under `bar.`):
  - layout: `grow` ("right"|"left"|"up"|"down"), `wrapAfter` (number, 0 = never), `wrapGrow` ("down"|"up"|"right"|"left", perpendicular to `grow`), `padding`, `scale`;
  - flyout: `flyGrow` ("auto"|"up"|"down"|"left"|"right"), `flyColumnMax` (6), `flyCols` (4), `flySort` ("count"|"name"|"quality"), `flyScale`, `flyGap`, `flyCloseDelay`;
  - backdrop and border: `backdrop` (bool), `backdropColor` (color or nil), `border` (bool), `borderColor` (color or nil), `borderSize`;
  - visibility and fade: `alpha`, `fadeAlpha` (alpha when not hovered; 1 = off), `show` ("always"|"nocombat"|"hover"), `combatAlpha`;
  - slots: `slotBorder` ("quality"|"category"|"skin"), `iconZoom`, `countPoint`, `labelText` ("name"|"short"), `labelPoint` ("below"|"above"), `labelSize`, `accents` (bool);
  - items: `mode` ("held"|"always"), `always` (set of item ids), `catOf` (itemID → category key), `custom` (array of { key, name }).

  Existing `scale`/`opacity`/`locked` rows keep their paths if they exist. The `C.MATS_BAR.FLY_COLS` and `FLY_COLUMN_MAX` constants become the defaults of `flyCols` and `flyColumnMax`.
- **The resolver** is `NS.MatsBarItems.CategoryOf(itemID) -> key` (override, else `NS.Classify` natural). Next to it, `NS.MatsBarItems.Visible(itemID, held) -> bool, greyed`, which applies mode, always and never. The bar model and the grid read only these two.

---

## R1: Recipe Tree — one width, header bands, the go column, the shopping mark (spec 1–4, 10)

**Files:**
- Modify: `core/Constants.lua` (`C.RECIPE_TREE`), `modules/RecipeTree.lua` (both placements size from `W`), `modules/TreeView.lua` (the tree pane `TREE_W`, header-band rows), `modules/TreeRows.lua` (band painter, no sub-text, go column), `modules/TreeChrome.lua` (the shopping mark in `hb.order`), `core/SkinSetup.lua` (`tc.headerBg` follow `list.header.bg`), `locales/enUS.lua`.
- Test: `tests/test_tree_chrome.lua`, `tests/test_recipe_tree.lua`, `tests/test_tree_nav.lua`.

**Interfaces:**
- Produces:
  - `TR.PaintBand(row, node, depth)`: the band look;
  - `TR.GO_W = 22`;
  - `NS.RecipeTree.Width() -> 720` in both placements;
  - the title mark `shop`, which toggles `NS.ShoppingWindow`.

- [x] Step 1, failing tests:
  - "recipe tree: docked and floating are the same width (720) and the tree pane is 330";
  - "tree rows: a recipe root and a crafted reagent with children draw as header bands in the heading token on list.header.bg";
  - "tree rows: a plain click on a band folds and unfolds it; Ctrl-click, Shift-click and right-click keep their meanings";
  - "tree rows: no row carries sub-text under its name";
  - "tree rows: the go mark sits in its own 22 px column, shown on the hovered row only and always on a band, and never overlaps the name";
  - Review Focus 2: "tree rows: a 40-character name truncates before Source; a six-level chain indents and folds";
  - "tree chrome: the title marks are swap, shop, dock, lock, settings, close; shop toggles the shopping list".
- [x] Step 2: run them red.
- [x] Step 3: implement.
- [x] Step 4: run the gate green.
- [x] Step 5: docs and smoke. Update TREE-14, TREE-17 and NAV-1. Add **TREE-21** (the same width in both placements), **TREE-22** (the bands look like Character Ledger's and fold on click) and **TREE-23** (the shop mark).
- [x] Step 6: commit `feat(tree): one width, Character Ledger header bands, the go column and the shopping mark`.

## R2: Recipe card in ItemTree's layout (spec 5)

**Files:**
- Modify: `modules/RecipeCard.lua` (model: `BandOf`, the gathered sources fix), `modules/TreeCard.lua` (painter: sections, the bar, the cost table with coins), `modules/TreeView.lua` only if its line painter needs a two-column row, `core/Constants.lua` (`C.CARD`: `SECTION_GAP = 12`, `BAR_H = 14`), `core/SkinSetup.lua` (card tokens), `locales/enUS.lua`.
- Test: `tests/test_recipe_card.lua`.

**Interfaces:**
- Produces:
  - `NS.RecipeCard.BandOf(skill, th) -> band`;
  - `NS.RecipeCard.Gathered(itemID) -> text`, where the text is the node kind, skill and nearest zone, and never the item's own name;
  - `NS.TreeCard.Coins(copper) -> string`, using the game's money icons (`GetCoinTextureString` through Compat, with a plain fallback).

- [x] Step 1, failing tests:
  - "recipe card: section heads Skill, Skill-up chance, Use, Gathered, Cost in the heading token, 12 px apart";
  - "recipe card: the bar has four segments sized by orange..yellow..green..gray, a marker at the skill, the four thresholds and You: N under it, no text inside";
  - "recipe card: Skill range starts at N";
  - "recipe card: the chance takes the band color (100% orange, then yellow, green, gray at 0%)" (landed with "color": the prose suite rejects the British spelling, localization-§5);
  - "recipe card: a gathered line names where the herb comes from, never the item twice" (the "Mageroyal: Mageroyal" regression);
  - "recipe card: the cost table right-aligns prices with coins, the source small and muted, and Reagents, Vendor sell price and Auction price in gold, a loss in sem.danger";
  - "reagent card: the same section style".
- [x] Step 2: run red.
- [x] Step 3: implement.
- [x] Step 4: run the gate.
- [x] Step 5: docs and smoke. Update the CARD rows and add **CARD-8** (the bar against ItemTree's).
- [x] Step 6: commit `feat(card): the recipe card in ItemTree's layout`.

## R3: Tooltips — no block on our surfaces, a two-line block elsewhere (spec 6)

**Files:**
- Modify: `modules/Tooltip.lua` (`ShowItem` suppresses the block for its owner; `TT.Lines` slim form), `modules/TreeRows.lua`, `modules/MatsBarSlot.lua` (extras), `modules/TestMode.lua` (sample block), `locales/enUS.lua`.
- Test: `tests/test_tooltip.lua`, `tests/test_matsbar.lua`, `tests/test_tree_chrome.lua`.

- [x] Step 1, failing tests:
  - "tooltip: TradeCraft's own surfaces get the item tooltip with no TradeCraft block, then the need line, then one hint line";
  - "tooltip: elsewhere the block is at most two lines, with no brand line, no Hold Shift line and no recipe names";
  - "tooltip: Shift still lists every source";
  - "tooltip: tooltip.enabled off writes nothing".
- [x] Step 2: run red.
- [x] Step 3: implement.
- [x] Step 4: run the gate.
- [x] Step 5: docs and smoke. Update the TIP rows and BAR-16.
- [x] Step 6: commit `feat(tooltip): no block on TradeCraft's own surfaces, two lines elsewhere`.

## R4: Tracker as a Ka0s HUD (spec 7)

**Files:**
- Modify: `modules/Tracker.lua` (split into `modules/TrackerRows.lua` if it would pass the band), `core/SkinSetup.lua` (`tc.barFill`, `tc.barDone`, `tc.barTrough` follow the library bar tokens), `TradeCraft.toc`, `locales/enUS.lua`.
- Test: `tests/test_tracker.lua`.

- [x] Step 1, failing tests:
  - "tracker: a title band TradeCraft - Tracker with lock and close marks";
  - "tracker: one header band per tracked recipe, folding on its own";
  - "tracker: a mat row's bar is trough, fill and centred have / need, in the done colour when complete" (landed as "centered" and "color": the prose suite rejects British spelling, localization-§5);
  - "tracker: a skin switch repaints the bands and bars";
  - "tracker: it updates in combat and takes nothing protected".
- [x] Step 2: run red.
- [x] Step 3: implement.
- [x] Step 4: run the gate.
- [x] Step 5: docs and smoke. Update the TRK rows.
- [x] Step 6: commit `feat(tracker): the tracker as a Ka0s HUD`.

## R5: Mats bar settings — Layout and Look tabs (spec 8)

**Files:**
- Modify:
  - `settings/Schema.lua` and `settings/Pages.lua`. The Mats bar page gets the tabs Layout, Look, Items and Order, using the panel's tab support. If `Pages.lua` would pass its band, move the Mats bar page to `settings/PageMatsBar.lua`.
  - `defaults/Profile.lua` and the migration (`bar.orientation` → `bar.grow`).
  - `modules/MatsBar.lua`, `modules/MatsBarBar.lua`, `modules/MatsBarGrid.lua` and `modules/MatsBarSlot.lua`: they read the new rows (grow and wrap, the flyout direction, shape, sort, scale, gap and close delay; backdrop, border, slot border, zoom, count, label and visibility).
  - `core/SkinSetup.lua` and `locales/enUS.lua`.
- Test: `tests/test_matsbar.lua`. It is past 1100 lines, so split it into `tests/test_matsbar_layout.lua` and `tests/test_matsbar_look.lua` first.

- [x] Step 1, failing tests:
  - "mats bar settings: the page has Layout, Look, Items and Order tabs, and every new row is a schema row with a default";
  - "mats bar: bar grows right, left, up or down and wraps after N in the wrap direction";
  - "mats bar: the flyout grows auto (away from the edge) or in the chosen direction; column max and rows-of follow the settings; sort by count, name or quality";
  - "mats bar: backdrop and border on or off, their colours default to the skin, a custom colour survives a skin switch, reset returns to skin";
  - "mats bar: slot border by quality, category or skin; icon zoom trims the texcoords; count and label positions and size";
  - "mats bar: show always, out of combat only or on hover; fade alpha when not hovered; combat alpha";
  - Review Focus 4: "migration: orientation horizontal becomes grow right, vertical becomes down, and hidden survives".
- [x] Step 2: run red.
- [x] Step 3: implement.
- [x] Step 4: run the gate.
- [x] Step 5: docs and smoke. Update `docs/schema.md` and `docs/settings-panel.md` (every row), and add **BAR-18..22**.
- [x] Step 6: commit `feat(bar): mats bar layout and look settings`.

## R6: Mats bar items — always, never, category overrides, custom categories, slot menu (spec 9, 10)

**Files:**
- Create: `modules/MatsBarItems.lua` (the resolver).
- Modify:
  - `modules/MatsBar.lua`: the model reads the resolver; greyed always-show slots.
  - `modules/MatsBarSlot.lua`: the slot and category right-click `ContextMenu`.
  - `settings/` (the Items tab: mode, three list editors with add boxes accepting name, id or link, a category dropdown; the Order tab includes custom categories).
  - `defaults/Profile.lua`, `TradeCraft.toc`, `locales/enUS.lua`.
- Test: `tests/test_matsbar_items.lua`.

- [x] Step 1, failing tests:
  - "mats bar items: an override moves an item to another category, built-in or custom";
  - "mats bar items: always-show items stay at count 0, greyed";
  - "mats bar items: mode always shows only the whitelist; an empty whitelist shows a one-line hint" (Review Focus 3);
  - "mats bar items: never show hides, and Alt-click adds to it";
  - "mats bar items: removing a custom category returns its items to their natural category and the order list stays valid";
  - "mats bar items: the add box takes a name, an id or a link; an unknown name is refused with a line";
  - "mats bar: a slot's right-click menu offers Move to category, Always show, Never show and Open the shopping list; a category button's offers Open the shopping list and Mats bar settings";
  - "mats bar: in combat the menu opens but writes nothing protected".
- [x] Step 2: run red.
- [x] Step 3: implement.
- [x] Step 4: run the gate.
- [x] Step 5: docs and smoke. Update `docs/schema.md` and `docs/settings-panel.md`, and add **BAR-23..26**.
- [x] Step 6: commit `feat(bar): always show, never show, category overrides and custom categories`.

## R7: Docs sync, smoke rows, automated-test record (no bump)

- [x] Run `/dev-copilot:sync-docs`-style checks by hand:
  - README usage and FAQ (the shopping list's access, the new settings);
  - `ARCHITECTURE.md` (overview, bus, deviations);
  - the module map;
  - `docs/known-limitations.md`.
- [x] Add the pending sign-off row for this round's smoke rows.
- [x] Run the automated-tests battery (non-release run) with a temporary `#Worktrees/LibKa0s` symlink to `../LibKa0s`, then remove the symlink. Commit the bundle.
- [x] Mark every ledger row.

## Open questions and risks

- **The shopping mark's icon:** no catalog icon is declared for it. It draws a glyph and is listed in `C.ICONS_PENDING` until the owner rules on restoring one (D6 precedent). *(Resolved R1: a `$` glyph, `cart` in `C.ICONS_PENDING`, listed in `docs/known-limitations.md`; the owner ruled on 2026-12-05 to restore `cart` from the v1.127.0 tag, done after R7.)*
- **Settings tabs:** LibKa0s's options composer must support tabbed subpages. If it doesn't, use subgroups on one page and flag it. *(Resolved R5: the composer's tabbed page supports host tabs; the Layout, Look, Items and Order tabs shipped in R5 and R6.)*
