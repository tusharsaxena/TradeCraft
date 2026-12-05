# TradeCraft Recipe Tree round 3 Implementation Plan

> **For agentic workers:** each milestone runs implement (test-first) → two review lenses (correctness, standards) → fix, driven by the session's workflow. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Match ItemTree's skill bar, give both cards an icon header, keep the row ↗ always visible, widen the Recipe Tree with a separated, foldable right pane, give the reagent card Sources and Used in list tabs, and retire the Mats tree window, as the owner approved on the round 3 mockup board.

**Architecture:** Same window (`modules/RecipeTree.lua` on `NS.TreeChrome` and `NS.TreeView`). The card pane gains a fixed icon header (`modules/TreeCard.lua`) over either the recipe card's line list or, for a reagent, a tabbed list (new `modules/TreeCardList.lua` painter over a new pure model, `modules/ReagentCard.lua`). The Mats tree's job moves into the Recipe Tree as a "mat view" root (`RT.ShowUsedIn`) and the card's Used in tab. Then `modules/MatsTree.lua`, its constants, history and suites go, and a store migration drops its drop point.

**Tech Stack:** Lua 5.1 WoW addon, Ace3, LibKa0s v1.127.0 (vendored), the Ka0s kit's headless harness.

**Spec:** `docs/superpowers/specs/2026-12-05-tradecraft-recipe-tree-round3-design.md` (decisions 1–7). It amends `docs/superpowers/specs/2026-12-04-tradecraft-window-redo-design.md` and the v0.2.0 spec. The mockup board (artifact 5f31373d-499a-4b90-88b7-8c3eb394e6a1) is the look reference. The owner answered it "remove that icon; go with your recommendation for all others": the ⇄ swap mark goes, and every other pick on the board stands.

## Run ledger (resume from here)

Worktree `#Worktrees/tradecraft-r3`, branch `feat/2026-12-05-recipe-tree-round3`, already checked out. Never switch, push, merge or tag. Only the orchestrator pushes.

Mark a row when its milestone's last commit lands, either in a `docs(plan)` commit or in the milestone's `fix(review)` commit.

| Milestone | Status | Commits |
|---|---|---|
| R1 Card polish: ItemTree skill bar, icon header on both cards, always-visible ↗ | [x] done (unpushed) | 9253900, 956b605, 8adb6a4 |
| R2 Window: 820 px, separated right pane, collapse mark (char-scope fold), ⇄ removed | [x] done (unpushed) | 2eca67b, 3e0e753, 75e679e |
| R3 Reagent card tabs: Sources and Used in lists; the row ↗ selects on Used in | [x] done (unpushed) | 7b412ff, 70375fb, 70c2b6a |
| R4 Retire the Mats tree: callers moved, files, constants and suites removed, migration | [x] done (unpushed) | 34c95d6, ebdb443, 7dd7812 |
| R5 Docs sync, smoke rows, automated-test record (no bump) | [x] done (unpushed) | 34e3191, 3f820d3, f1e6a58, 3efc40d |

Resume rule: read this ledger and `git log feat/2026-12-05-recipe-tree-round3`, then restart at the first unchecked row.

## Global Constraints

- **Client:** WoW Forever only (Interface 16001), on the Forever kit profile.
- **Gate (before every commit):** `KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed) and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0 warnings / 0 errors).
  - `git add -N` a new file before the gate run: the kit's skin-values and EOL suites scan tracked files only (the window redo R2 lesson).
- **Vendored code:** never edit `libs/` or `tests/_kit/`; re-vendor instead.
- **Version:** no version bump and no README Version History row; the owner has not asked for one. Never stage, commit or push without the workflow's instruction.
- **Line endings:** files are CRLF on disk; keep CRLF (the kit's `test_eol` holds it).
- **Brand:** window titles are `TradeCraft - <Window>` (`NS.TreeChrome.Title`), with no "Ka0s" in any window title. "Ka0s TradeCraft" appears only in the TOC Title, the top settings page and `C.BRAND` uses. Retiring the Mats tree leaves `TradeCraft - Recipe Tree`, `TradeCraft - Shopping List` and `TradeCraft - Tracker`.
- **Taint:**
  - never write a field onto a Blizzard frame (use weak-keyed side tables);
  - `hooksecurefunc` post-hooks only;
  - `issecretvalue` and `IsForbidden` guards;
  - nothing protected in combat;
  - GameTooltip only through LibKa0s-Tooltip `Own`/`PlaceBeside`/`ShowLines` and `NS.Tooltip.ShowItem`/`HideItem`.
  - Every new frame is a plain frame or button (no secure template).
- **Colours:** skin tokens only.
  - New tokens go in `core/SkinSetup.lua`'s owner table with `follow` set to the nearest library token. A meaning colour with no library equivalent (the bar gloss) follows none, as the `tc.cat*` tokens do.
  - No literal colour in module code where a token exists.
- **Settings:** every stored setting is a schema row with its default in `defaults/Profile.lua`, written only through `NS.SetByPath`.
  - A row no control draws carries `skipRender = true` (as `tree.open` does).
  - Renames, drops and reshapes get a step in `core/Database.lua`'s runner, with its test.
  - Every label, tooltip and chat line goes through `locales/enUS.lua`. A retired key is deleted (`test_locale` fails on an unused key).
- **Icons:** use only the icons on CLAUDE.md's `LibKa0s icons:` line.
  - A mark that needs another catalog icon draws its glyph and lists the name in `C.ICONS_PENDING` until the owner rules (D6 precedent).
  - `transfer` stays declared and shipped after the swap mark goes, because pruning `media/icons` edits `libs/`. It is flagged for the next re-vendor in docs/known-limitations.md.
- **Size and complexity:** no function above CCN 15, as measured by `~/.claude/dev-copilot/bin/ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` (0 warnings, max CCN 15): that is the complexity gate. The bare `lizard` line is blind past `#`, and `test_lizard_sighted` tests only the kit's sanitizer, never this addon's functions (R5 review). Files stay within the standard's size bands (`test_layout_cap`); split before a file passes 1000 lines. `modules/TreeView.lua` (793) and `modules/RecipeTree.lua` (647) must not cross the band, so new card code goes into new files.
- **Locales:** British spellings are rejected by the kit's prose suite (localization-§5). Test names and copy say "color", "gray" and "centered".
- **Docs, same-commit ripple:** a commit that changes behaviour updates, in the same commit, every doc it makes false: `docs/module-map.md`, `docs/schema.md`, `docs/settings-panel.md`, `docs/data-flow.md`, `docs/ARCHITECTURE.md`, `docs/known-limitations.md`, `docs/test-cases.md` (regenerated from `KA0S_KIT_CLIENT=forever lua tests/run.lua --list`), the README badge (tests passed / total), and every existing smoke row it makes wrong (rewritten, or marked retired with its reason). The new smoke rows for this round and the round's sign-off row land in R5.
- **Commits:** every commit message ends with exactly these two lines:

  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_01JV4dmP52nbU2Xg3Fbm14GW
  ```

## Review Focus

1. **The pointer moving between a row and its ↗ mark** (R1). Only one tooltip shows at a time: the mark's "Show where it's used" while on the mark, the row's item tooltip while on the rest of the row. Leaving both leaves no tooltip up, and the mark goes back to rest (dim). A repaint under a resting pointer keeps the right tooltip and the right mark state.
2. **The folded window** (R2):
   - at about 342 px the title and the five marks plus close never overlap (the title shifts or truncates);
   - folding a floating window keeps its left edge where it was;
   - `/reload` restores the fold;
   - a profile switch, copy or reset leaves the per-character fold alone;
   - docked, the fold keeps the left edge on the host.
3. **Extreme source lists** (R3):
   - A reagent with 200 drop sources scrolls inside the pane; the wheel stops at both ends, and only rows painted on screen look up a zone.
   - A reagent with no sources shows a one-line message in the list ("No source recorded", or "Source needs ForeverDB" before ForeverDB loads). Its tab still reads `Sources 0` and still opens.
4. **Tab state across selections and rebuilds** (R3):
   - selecting another reagent resets to Sources;
   - a rebuild (bags, known recipes, ForeverDB loaded) keeps the current tab and scroll for the same reagent;
   - the ↗ on the already-selected reagent switches it to Used in;
   - selecting the recipe row hides the tabs and the list;
   - folding the pane and unfolding it keeps the tab.
5. **The upgrade and the mats bar's new route** (R4):
   - a stored profile with `tree.matsPoint` migrates to schema 3 with the key gone and every other `tree.*` key intact;
   - a slot click opens the Recipe Tree's mat view floating when the Professions window is closed and docked when it is open;
   - it works in combat (nothing protected);
   - while stood down it refuses with one chat line and moves no state.

## Builder decisions

- **Skill bar (R1, `modules/TreeCardBar.lua`).** Plain textures as today, re-layered:
  - the outer 1 px edge is a new token `tc.barOuter` (default `{ 0.290, 0.247, 0.173, 1 }`, the mockup's #4a3f2c), which follows the library's window border token (the builder reads the exact name in `libs/LibKa0s/SkinDefs.lua`);
  - inside it is the dark 1 px border, the existing `tc.barEdge`;
  - segments sit 1 px apart over a backing in `tc.barTrough`, so the dark line between them is the backing;
  - each segment gets a gloss texture with a vertical gradient from `tc.barGlossHi` (`{ 1, 1, 1, 0.28 }`, follows none) at the top to `tc.barGlossLo` (`{ 0, 0, 0, 0.35 }`, follows none) at the bottom, through a new `Compat.SetGradient(tex, "VERTICAL", top, bottom)` that takes the modern `CreateColor` form and falls back to `SetGradientAlpha`;
  - the needle is 3 px wide in `tc.barMarker`, `C.CARD.NEEDLE_H` (24) tall over the 16 px bar, with a glow texture (ADD blend) in `tc.barNeedleGlow` (`{ 1, 1, 1, 0.7 }`, follows `text.body`, as `tc.barMarker` does);
  - the triangles above and below are solid triangles made from a colour texture with `SetVertexOffset` (`Compat.Triangle(tex, "DOWN"|"UP")`), which falls back to the declared `chevron-down` / `chevron-up` art when the method is missing;
  - `C.CARD.BAR_H` goes 14 → 16 and `C.CARD.BAR_LINE_H` 44 → 50.
- **Icon header (R1, `modules/TreeCard.lua`).** A fixed frame at the top of the card pane, `C.CARD.HEAD_H` (52) high:
  - a 44 px icon (`C.CARD.ICON`) with `S.IconBorder`;
  - the name in the title font, then up to two muted sub-lines;
  - recipe card: the icon is the crafted item's (the recipe spell's for an enchant), and the sub-line is the craft counts;
  - reagent card: the icon is the node's, the first sub-line is `<kind> · held N · needed N` (the mockup), and the second is the row's note when it has one;
  - the line list paints under it: `TV.PaintLines(view, lines, top)` gains an optional top inset in px (default 0), and `room` subtracts it;
  - the title and the craft-count line leave `Card.RecipeLines`. `Card.Lines(view)` still lists them first, so the suites read one sequence: `Card.HeadLines(view)` is prepended.
- **The ↗ mark (R1, `modules/TreeRows.lua`).** Shown on every row whose node has an item (`node.itemID`) while the view is live; hidden on test mode's sample, as today (preview acts on nothing). An enchant root has no item and no mark.
  - At rest: `btn:SetTint("icon.dim")`.
  - Hot (row hover, band hover or mark hover): `SetTint(nil)`, so the HeaderButton's own hot paint (the title-bar marks' hot state) applies, plus a soft ADD-blend glow behind it, `row.markGlow`, in a new token `tc.markGlow` (default `{ 1, 0.82, 0, 0.6 }`, follows `text.link`).
  - The mark gets its own tooltip `L["Show where it's used"]` through the HeaderButton spec's `tip`. On the mark the row's item tooltip is not shown: the mark's enter hook washes the row and lights the mark but calls `enter(view, row, false)`.
  - Until R3 a plain click keeps opening the Mats tree (`TN.OpenOther`), which does show where the item is used.
- **Window (R2):**
  - `C.RECIPE_TREE.W = 820`, `TREE_W = 330` (the right pane is 490), and `FOLD_W = TREE_W + 2 * C.TREE.PAD` (342);
  - `RT.Width()` answers `FOLD_W` while folded;
  - the right pane's fill is a texture in a new token `tc.paneBg` (default `{ 0.059, 0.051, 0.039, 1 }`, the mockup's #0f0d0a, follows the library's inset background token);
  - the divider is 2 px in `tc.paneDivider` (`{ 0, 0, 0, 1 }`, follows `bar.border`) plus a 1 px hairline in `tc.paneHairline` (`{ 0.227, 0.192, 0.133, 1 }`, the mockup's #3a3122, follows the window border token). All three are NS.SkinPaint targets.
- **Collapse mark (R2).**
  - A title-bar extra with key `fold`, between shop and dock. Its art is the declared `chevron-left` (fold the pane away), turned to `chevron-right` while folded (`SetArt`). The glyph is `L["«"]`, and no pending icon is needed.
  - The mockup draws a split-pane icon. That icon is not in the catalog, so the chevrons are used, pending the owner (recorded in docs/known-limitations.md).
  - Its tips are `L["Hide the details pane"]` / `L["Show the details pane"]`.
  - The fold is stored at `char.treeFolded` (bool, default false, `skipRender`). `settings/Schema.lua`'s `resolveRoot` gains `if parts[1] == "char" then return db and db.char, 2 end`, so the row lives in the AceDB char store. A profile reset skips char rows, because `resolveRoot` names their store.
  - Folding sets the view's detail off: `View:SetDetailShown(on)`, which replaces the constructor-only `noDetail` with a settable flag. Selection still works, and the card is not painted while folded.
  - While floating, a fold re-anchors to TOPLEFT at the current left and top (as `RT.Float` does) before it resizes, so the left edge stays. Docked, the window already anchors its left edge to the host.
  - Folded, the title is anchored LEFT (8 px) with its right bound at the leftmost mark − 4 px and truncates with an ellipsis. The `+ Shopping list` button reads `L["+ List"]` at `C.TREE.SHOP_W_FOLDED` (60) (the mockup).
- **The ⇄ swap mark (R2)** leaves the Recipe Tree's extras and `paintMarks`. The marks become shop · fold · dock · lock · settings · close. `TN.Swap` stays for the Mats tree's own swap mark until R4.
- **Reagent card model (R3, `modules/ReagentCard.lua`, `NS.ReagentCard`).** Pure, nothing drawn.
  - `Sources(node)` maps ForeverDB records to the kinds:
    - `drop` → Drops, sorted by chance, highest first;
    - `vendor` → Vendors, in `Classify:RankVendors` order, with its price in the Chance column;
    - `object` → Gathering nodes, by chance;
    - the item's makers (`RecipeFacts:MakersOf`, else the node's own recipe) → Crafted, with the recipe name and "not learned" muted;
    - `skinning`, `container` and a fishing subtype → Other, by chance.
  - Bands come only for the kinds present, in that order.
  - Zones: a vendor uses `RankVendors`' zone. Any other source has its zone computed lazily, only for rows painted, through `NS.RecipeCard.ZoneOf(src)`, which reuses RC's per-`kind:id` zone cache (dropped on `ZONE_CHANGED_NEW_AREA` and `FDB_LOADED`). A zone `NS.Waypoint:Pick` marks `far` is still named, unlike the gathered line, because the column is "where it is", not "near you".
  - A chance comes through the existing `rate()` rule ("~" while only the base ForeverDB answered). `rate` moves from `modules/TreeView.lua` to `NS.ReagentCard.Rate(chance)`, and TreeView calls it.
  - `UsedIn(itemID)` is `NS.TreeModel:Build({ itemID = id, usedIn = true }).children` in its own order (the Mats tree's sort), each row with `recipeID`, `name`, `icon`, `uses` (`need`, or `?`), `known`, `can` (`NS.Craft:Possible` for a known recipe) and the crafted `madeID`.
- **The card list (R3, `modules/TreeCardList.lua`, `NS.TreeCardList`).**
  - Built once per view, under the header; the recipe card hides it.
  - Two tab buttons painted with `S.Tab` and `S.SetTabSelection`, each a label plus a muted count.
  - A column header painted with `S.SortHeaderBar`, with labels only (no sorting).
  - Pooled rows `C.CARD_LIST.ROW_H` (24) high, washed with `S.ListRow` (stripe, hover); bands take no wash.
  - Mouse-wheel scroll by rows, clamped; a one-line muted footer hint.
  - The constants, `C.CARD_LIST = { ROW_H = 24, TAB_H = 22, ZONE_W = 120, CHANCE_W = 64, USES = 44, STATUS = 80, CAN = 44, FOOT_H = 18 }`, replace `C.MATS_COLS` (R4 deletes it).
  - Band fold is session state per view and kind (`view.cardFolds[kind]`), cleared on a new reagent. Bands start open.
  - The tab lives in `view.cardTab` (`"sources"` | `"usedIn"`). `View:Select` clears it, together with the list's scroll, when the key changes, so Sources is the default. `NS.TreeCard.SetTab(view, tab)` sets it and repaints the detail pane.
- **Row tooltips and clicks in the lists (R3).**
  - **Source rows** use the Ka0s line tooltip (`Tip.ShowLines`):
    - the title is the source's name;
    - then `type · level · zone` where known (the NPC record's type and level through ForeverDB's `F.NPC`, when it carries them);
    - then `Drops <item>: 72%` / `Sells <item> for <coins>` / `Gathered from <node>`;
    - then `Nearest: x, y (Zone)` when `NS.Waypoint:Pick` answers a spot;
    - then the muted hint `Click: waypoint · Shift-click: link`, or `Shift-click: link` with no spot.
    - A click calls `NS.Waypoint:To(src)` only when `Pick(src)` answers a spot; Shift links the reagent (`TN.LinkItem`).
    - A Crafted row has no location: its click does nothing and Shift links. (Opening that recipe on click was considered and left out as not in the spec.)
  - **Used in rows** use `NS.Tooltip.ShowItem(rowButton, madeID, extras)`. The extras are a need line, `Known · you can make N` or `Not learned`, then `Uses N <reagent>`, in `gtip.title`, then a muted hint `Click: open it in the tree · Shift-click: link`, on one line.
    - An enchant (no made item) gets the Ka0s line tooltip with the recipe's name and the same lines.
    - A click calls `NS.RecipeTree.PinRecipe(recipeID)`; Shift links the made item.
- **The row ↗ in R3.** `TN.ShowUsedIn(view, node)`:
  - a reagent node (or the mat view's root) → `view:Select(node.key)`, then `NS.TreeCard.SetTab(view, "usedIn")`;
  - the recipe root (its card has no tabs) → `NS.RecipeTree.ShowUsedIn(node.itemID)`, the mat view of its made item.
  - `TN.ShowUsedIn` becomes the mark's click. R4 also makes it Ctrl-click and the menu's first row.
- **The mat view (R3 produces it, R4 routes callers to it).** `RT.ShowUsedIn(item)` follows `RT.ShowItem`'s argument and refusal rules:
  - root `{ itemID = id, mat = true }`, pinned (`following = false`);
  - `NS.TreeModel:Build` answers a single root node (key `"m"..id`, depth -1, no children, `mat = true`), drawn as the tree's only header band;
  - the view selects it with `cardTab = "usedIn"`.
  - Clicking a recipe in its Used in list pins that recipe's full tree.
- **TreeNav after retirement (R4).** The history (`TN.NewHistory`, `C.NAV.HISTORY_MAX`, the Back and Forward keys) is removed: the Recipe Tree has no back/forward marks, and adding them would go past the spec. The owner may ask for them.
  - `TN.Target`, `TN.Open`, `TN.OpenOther` and `TN.Swap` are replaced by `TN.UsedInTarget(node) -> itemID|nil` and `TN.ShowUsedIn(view, node)`.
  - Ctrl-click calls `TN.ShowUsedIn`.
  - The hint key becomes `L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"]`.
  - The menu's first row is `{ value = "usedIn", label = L["Show where it's used"] }`, disabled with the tooltip `L["This row has no item"]` when the node has no item.
  - `view.nav` is retired. TreeRows' `nav == "mats"` branches, `TR.MatsColumns`, `TR.StatusText`, `TR.CanText` and `matsLines` go, and TreeView's `actOn = "selected"` path goes.
- **Verbs and launcher (R4).** No `/tc` verb and no launcher entry opens the Mats tree today (`modules/MatsTree.lua`'s header: "No slash verb opens it"; `core/LauncherSetup.lua` opens the Recipe Tree and the Mats bar page). So nothing is aliased and no verb is added. A suite case pins that no source file names `NS.MatsTree`.
- **Migration 2 → 3 (R4).** Per profile, drop `profile.tree.matsPoint` (the only stored key only the Mats tree read) and leave every other `tree.*` key. `NS.SCHEMA_VERSION = 3`. `tree.locked`'s label and description lose "tree windows" and become `L["Lock the Recipe tree"]` with a matching description.
- **Test mode (R3, R4).** R3 adds `NS.TestMode.ReagentLists()`, a static sample: three source rows in two bands and two Used in rows that act on nothing, with no hints. A static view's reagent card shows the header, the tabs and that sample. R4 deletes `TestMode.MatsRoot` and `TestMode.MatsStatus`.
- **R1 as built (the builder's calls where the plan left a choice):**
  - `bar.tri.up` is the triangle above the bar (it points down at it, `Compat.Triangle(tex, "DOWN")`) and `bar.tri.down` the one below (pointing up). Both are anchored to the bar at the needle's x, out by the needle's overhang ((NEEDLE_H − BAR_H) / 2 = 4 px).
  - New constants beside the plan's: `C.CARD.TRI_W = 9`, `TRI_H = 6`, `GLOW_W = 7`, `ICON_GAP = 10` (name right of the icon) and `YOU_ROW = 12` (the "You: N" row under the threshold row, now a constant). The threshold row sits 1 px under the needle's bottom end (−5), and the bar sits 5 px into its 50 px line, so neither triangle leaves the line.
  - The needle's glow is two ADD-blend halves either side of a 1 px `tc.barEdge` outline (`bar.needleEdge`), each a horizontal gradient from `tc.barNeedleGlow` next to the needle to clear `GLOW_W` (4) px out (`bar.needleGlow = { left, right }`, R1 review): the catalog has no soft glow art. CARD-8 (and CARD-9 in R5) judge it against ItemTree's.
  - The row mark's glow is the mark's own `external-link` art, `C.TREE.GLOW` (14 px: the header mark's 12 px art plus 1 px each side, R1 review) square, ADD blend, vertex-colored `tc.markGlow` (a square of the token if the art were missing), so it haloes the arrow rather than drawing a second, larger one or a box.
  - "Hot" tints the mark `text.link` (`SetTint("text.link")`, R1 review), the color the HeaderButton paints with the pointer on the mark itself (its `__hot`), so row hover, band hover and mark hover read alike and match the title-bar marks' hot state (spec decision 4). The plan's `SetTint(nil)` only reached `icon.tint`.
  - The mark's visibility is `node.itemID ~= nil` in the Recipe tree (no target table built per row per paint, R1 review) and `TN.Target(node, view.nav)` in the Mats tree. The Mats tree keeps its marks (always up now, too). Until R4, a Mats tree mark has no tooltip of its own and shows the row's tooltip, because "Show where it's used" would be wrong there (that mark opens the Recipe tree).
  - The enchant's icon comes from a new `Compat.SpellIcon(spellID)` (`C_Spell.GetSpellTexture`, pcall- and secret-guarded); the plan's Compat list did not name it.
  - The recipe header's title is `card.name` (the recipe's name, as the old title line read), not the root node's item name.
  - `TV.PaintLines` paints its first line with no gap above it, so the line list starts exactly at the inset (the recipe card's first line is the `Skill` head, which carries a 12 px gap).
  - The gloss's white base (`base:SetColorTexture(1, 1, 1, 1)`, tinted by the gradient; the shade and the needle glow share it since the R1 review) is a `Kit.skinValues` host row in `tests/run.lua` under the kit's "white base for tinting" category: the scanner does not read `Compat.SetGradient` as a tint. `CreateColor` joins `.luacheckrc`'s read_globals (guarded in Compat).
  - `L["Held %d · needed %d"]` is retired (the header's `%s · held %d · needed %d` replaces it).
  - The hub test ("docs: the hub links every design spec and plan") was already red at the branch's start, because the round 3 spec and plan had landed unlinked. R1 adds the one-sentence link in docs/ARCHITECTURE.md's overview so the gate is green. R5 still writes the overview's full round 3 text.
  - Existing cases rewritten for the new behavior beyond the one the plan named: "tree nav: the row under the pointer alone shows the other tree's mark" became "every live row with a target shows its mark", "the hover mark leaves the name its room" ends at rest rather than hidden, and the card cases that read the title or `Held N · needed N` from the line list (test_recipe_card_layout, test_recipe_card, test_tree_view) read the header.
  - Smoke CARD-7's opening sentence (the reagent card's header) was rewritten with CARD-2, CARD-8 and NAV-1.
- **R1 review fixes (`fix(review)`):**
  - Both lenses' findings were taken: the hot tint (`text.link`, not `icon.hot`: spec decision 4 names the title-bar marks' hot state, which is `text.link`; the mockup's white is the look board's stand-in), the gloss split into a top light (`bar.gloss[i]`) and a bottom shade (`bar.shade[i]`) so the band's middle stays clean, the needle outline and fading glow (lens 1 offered a lower glow alpha as the alternative; the gradient halves are taken, and `tc.barNeedleGlow` keeps its 0.7 since it now falls off), every gradient texture hidden when no gradient draws or a token is unresolved (both lenses' robustness findings), `Compat.Triangle` putting a half-moved quad back and drawing the art square, `bar.triArt` per triangle, the segment edges and needle on whole pixels with the textures snapped, the header block centered on the icon, the plain fallback mark keeping the row's tooltip, `tc.markGlow` following `glow.color`, the `S.BarGloss` deviation recorded (file header and docs/ARCHITECTURE.md's register), the dead `C.CARD.TITLE_H` and `LINE_FONT.title` dropped with `C.CARD.NEEDLE_W` and `OUTER` added, and the scroll clamp counting the first line without its gap.
  - `CB.Set` paints only for a new model (the card keeps one model per build; NS.SkinPaint repaints on a skin switch), so a wheel scroll no longer re-runs the gradients.
  - Skipped: the optional 1 px dark copy behind each triangle (lens 1 marked it optional; the needle's outline gives the contrast, and CARD-8 judges it).
- **R2 as built (the builder's calls where the plan left a choice):**
  - The window cases live in a new suite, `tests/test_tree_fold.lua` (run after `test_tree_chrome`), not in `tests/test_recipe_tree.lua`: that file was at 822 lines and the six cases would have pushed it past the layout band's 1000-line notice. Only the width case was rewritten in place ("docked and floating are 820 px wide, the tree pane is 330 and the right pane 490"). `View:SetDetailShown` is exercised there rather than in `tests/test_tree_view.lua`.
  - The pane's three textures are on the view's frame, anchored to the right pane's TOPLEFT and out into the PAD gap: the divider at −PAD (2 px, `C.TREE.DIVIDER_W`), the hairline at −PAD + 2 (1 px, `C.TREE.HAIRLINE_W`), and the fill from −PAD + 3 to the pane's BOTTOMRIGHT + PAD (the view's right edge, so the pane's own margin is on the fill). They show and hide with the right pane. `tc.paneBg` follows `input.bg`, the token `S.Inset` (the library's recessed area) fills with; the library has no other inset background token.
  - ~~The column header band still spans the whole window~~ (R2 review): unfolded, the column header spans the tree pane alone (`Chrome:SetHeaderSpan(PAD + treeWidth)`), and the pane's three textures rise `Chrome:HeaderRise()` (HEADER_H + the body's 2 px gap) above the body (`opts.paneRise`), so the split reaches the title bar as on the board; folded, the header spans the window again. The known-limitations entry is gone.
  - Folded, the tree pane is `width − 2·PAD` (the same rule the Mats tree's one-pane view used, now driven by the settable flag). Since the R2 review `place()` lays the view out in the body's width (`Chrome:BodyWidth(w)`, the frame less the 1 px title inset each side), so `FOLD_W` 342 gives a 328 px pane with PAD on both sides, in the suite and in game alike, and the unfolded right pane's arithmetic matches the drawn pane. `FOLD_W` stays 342 (the plan's interface).
  - `RT.Fold` refuses while stood down and on test mode's sample window (testShown: test mode stores nothing), and writes `char.treeFolded` through the seam. Since the R2 review the row carries `onChange = RT.ApplyFold`, which re-places the window on every write (the mark, the page's Defaults, `/tc set`), so the window and the setting never disagree; it re-anchors a floating window TOPLEFT (`keepTopLeft`, shared with `RT.Float`) only when the laid-out fold actually changes. The sample window is laid out unfolded (`shownFolded() = folded() and not testShown`), so the skin picker previews the card.
  - Without LibKa0s HeaderButtons (the chrome's fallback close alone) the fitted title is bounded by that close button (R2 review).
  - The row's label and description are `L["Fold the Recipe tree's details pane"]` and a matching description. The Recipe tree page's own Defaults button resets it with the page's rows (as it resets `tree.open`); a profile switch, copy or reset and Reset all settings never reach it.
  - `Chrome:SetTitleFit(narrow)`: narrow, the title gets two anchors (LEFT 8 px in, RIGHT 4 px left of `hb.right[#hb.right]`, the leftmost mark), LEFT justify and no word wrap; wide again, it is re-anchored CENTER and `S.TitleBar` with `place` runs again so the skin's own anchor and justify return. The fit is a `NS.SkinPaint` target (registered on first use), so after a skin switch's library re-anchor the narrow fit is put back.
  - `+ List` swaps in (with `SHOP_W_FOLDED`) only through `SetDetailShown`; the Mats tree's construction-time `noDetail` keeps `+ Shopping list`.
  - `FOLD_W` is computed after `C.TREE` in `core/Constants.lua` (`TREE_W + 2 * C.TREE.PAD`).
- **R3 as built (the builder's calls where the plan left a choice):**
  - New constants beside the plan's `C.CARD_LIST`: `TAB_W = 96` (each tab's width), `HEAD_H = 20` (the column header), `ROWS_MIN = 6` (a pane whose height reads 0 still lays this many), `INDENT = 16` (a source row under its band), `ICON = 16` (a Used in row's icon) and `PAD = 6`.
  - The tab's state lives on the view (`view.cardTab`, `view.cardFolds`, `view.cardScroll`). `View:Select` compares against the row the card shows (the selection, else the root), so clicking the root row while nothing is selected keeps the tab; `SetRoot` and `ShowNode` clear all three. One scroll is kept for both tabs: `SetTab` to another tab starts it at the top. `NS.TreeCard.Tab(view)` reads the selection (not the last paint), so it answers while the pane is folded.
  - Bands are header bands in `tc.headerBg` (the tree's band token, as the mockup's dark band), not washed by `S.ListRow` (it is called with `"normal"` on a band to clear a pooled row's wash). The stripe counts plain rows through the whole flattened list, so it does not jump on a scroll. The footer sits under a 1 px hairline in `tc.paneHairline` (the mockup's border-top); no new token.
  - Without the library (`NS.Skin.IsEnabled()` false) a tab shows its selection with its own 2 px underline in `tab.onLine`, ItemSearch's fallback.
  - A Crafted row reads its recipe's name in Source and `not learned` (muted) in Zone while unknown; its tooltip is its name and `not learned`; it has no location, so its click does nothing and Shift links.
  - The source tooltip's facts line is `subname · level · zone`: ForeverDB's NPC record (`F.NPC`) carries `subname`, `minLevel` and `maxLevel` and no creature type, so `subname` stands for the type (`NS.ReagentCard.CreatureFacts`), and the level reads `Level 15` or `Level 15-16` (an ASCII hyphen, glyph-safe). The "gives" line is `Drops <item>`, `Gathered from <node>`, `Skinning gives <item>` or `Contains <item>`, with `: <rate>` when a chance is known; a vendor reads `Sells <item> for <coins>` then its stock (`Unlimited stock`, `N in stock` or `limited stock`, the mockup's second line).
  - `Nearest: x, y (Zone)` shows only for a spot on this continent: Pick's `far` spot is not "nearest" (the Zone column still names it), but its click still sets the waypoint (the arrow shows no distance, as `NS.Waypoint:To` says).
  - `RC.ZoneOf` keeps `{ name, far }` per `kind:id` in the gathered lines' cache, so a source is picked once for both readers; the gathered line still drops a far zone.
  - The Used in tooltip's status line is `Known · you can make N` in `sem.good` (the mockup's green) or `Not learned` in `gtip.muted`; `Uses N <reagent>` is in `gtip.title`; the hint is one line (`wrap = false`). The key is `Uses %s %s` (a `?` per-craft amount is text).
  - ~~`RC.Reagent` keeps `unit` and `source`~~ (R3 review): `RC.Reagent` answers `{ itemID, name, have, need }` alone; the card shows no price, so none is read.
  - The mat view's root (`{ itemID, mat = true }`) reads `<kind> · held N` in the header (a new key: "needed 0" read wrong for a mat on its own), `Held: N` in the Have column (as the used-in root), and counts its users in the model (`usedCount`, `usedKnown`), so the Footer reads `Used in N recipes · K known` with no extra build. `RT.Root()` is new (the suites read the mat root); `RT.ShowUsedIn` and `RT.ShowItem` share one argument reader (`itemArg`). In test mode `RT.ShowUsedIn` shows the sample and selects nothing.
  - `TestMode.ReagentLists()` is Copper Ore's: a Kobold Tunneler under Drops and two Copper Veins under Gathering nodes, then Smelt Copper (known) and Rough Copper Bomb (not learned). Its rows carry no source record, so nothing in them can be waypointed even if the live check failed; a static view shows no footer hint and no tooltip hint.
  - The tooltip library is read at call time (`LibStub("LibKa0s-Tooltip-1.0", true)`), not captured at file load, so the suites can spy on `ShowLines`.
  - Existing cases rewritten for the new card: test_recipe_card's reagent-card case (header, a Sources waypoint row, the Used in counts), its skin-switch case (the Mats tree link half retired), test_recipe_card_layout's "the same section style" (now "the icon header, then the Sources and Used in tabs, with no line sections"), and test_tree_view's two source cases (the ordering case reads `TV.SourcesFor`, which still feeds the view's own source pane; the ForeverDB-missing case reads the Sources list). `L["Used in %d recipe(s), %d known"]` are retired; `Open in the Mats tree` stays for the menu until R4.
  - `TV.SourcesFor` stays (the view's default source pane, no longer reached by the Recipe tree's card); R4 can drop it with the Mats tree if nothing else reads it.
  - Smoke CARD-7 (the reagent card), NAV-1 (the mark's click) and TEST-1 (the sample reagent card) were rewritten; CARD-11, CARD-12 and NAV-7 land in R5. data-flow.md and ARCHITECTURE.md's overview name the card list and the mat view.
- **R3 review fixes (`fix(review)`):**
  - **The ↗ unfolds a folded pane (needs the owner's confirmation).** While the right pane was folded, a reagent's ↗ and the mat view only moved state (the selection, `cardTab`), so the click looked dead, and R4 routes every mats-bar slot click through `RT.ShowUsedIn`. `TN.ShowUsedIn` (on the Recipe tree's view) and `RT.ShowUsedIn` now unfold first through the fold's own seam, `RT.Fold(false)` (it writes `char.treeFolded`, refuses while stood down and keeps the left edge). Spec decision 5's "a click while collapsed does not reopen it" still holds for a plain row selection: the ↗ is an explicit request for the card. `RT.ShowUsedIn` unfolds after its show, so the sample's `testShown` is clear by then; test mode's sample is left as it is. The owner is asked to confirm this reading of decision 5.
  - The mat view root's item tooltip reads `Held: N` (`TR.ItemExtras` checks `node.mat` as well as `node.usedIn`), as its Have cell and header do.
  - `C.CARD_LIST.CHANCE_W` 64 → 88 and `ZONE_W` 120 → 100: a gold-silver-copper price in coin icons is about 80 px. The fixed columns keep their total width. Smoke CARD-7 now checks a gold-plus vendor price; CARD-11 (R5) should too.
  - A repaint shows a row's tooltip only while `b:IsMouseOver()` (compared `== true`, the kit's mock answers a frame); otherwise it clears a stale hover flag. Rows hidden by a paint are left (`leave`) when they carry `hover` or `tipOn`.
  - The Used in rows are built lazily. A card build reads `NS.ReagentCard.UsedInCount(itemID)` (new: `{ itemID, count, known }` from `ByReagent` and `IsKnown`, the count `UsedIn` makes), and `TreeCard`'s `paintList` swaps in `NS.ReagentCard.UsedIn` when the Used in tab paints a model with no `rows`, once per card build. A rebuild on Sources builds no used-in tree.
  - The Sources footer: the waypoint hint only while some row has a source record that is not Crafted (`Pick` is not asked per paint; it is asked on the click), `L["Shift-click a source to link"]` (new) over crafted rows alone, and nothing under a message alone.
  - The library-less tab underline paints in a new owner token `tc.tabLine` (`{ 1, 0.82, 0, 1 }`, follows `tab.onLine`), so the fallback facade, which resolves owner tokens alone, answers it.
  - `L["Recipes"]` is deleted (its only reader went in R3).
  - README Usage rewritten now (not deferred to R5): the reagent card's Sources and Used in tabs, and the Recipe tree's ↗ showing where a mat is used.
  - Nits taken: the Used in `Can` column in `text.heading` (the mockup's gold) and Status kept `C.CARD_LIST.STATUS_INSET` (10) px clear at its left, header and rows. Skipped: Shift-click on an enchant's Used in row stays a no-op (it makes no item to link, and linking the spell is not in the spec).
- **R4 as built (the builder's calls where the plan left a choice):**
  - `TN.MenuRows(node, view)`: the `from` argument is gone and `view` takes its place, because the first row (`usedIn`) acts on the view the row is in (`TN.ShowUsedIn(view, node)`). `TN.IsRecipeRow(node)` and `TN.Action(node)` lose `from` too (the Recipe tree's rules alone). `L["This row has no item"]` is new.
  - `TR.IsBand(_, node)` and `TR.IsItemRow(_, node)` keep their two-argument shape for the callers; the view no longer decides anything. `TreeView`'s `opts.noDetail` went with `nav` and `actOn` (only the Mats tree used it): a view starts with the right pane shown and `SetDetailShown` folds it. `TV.SourcesFor` stays (the view's default source pane, and `tests/test_tree_view.lua` reads it).
  - The retirement scan (`tests/test_surface_parity.lua`) reads the TOC, every core/modules/settings/defaults/locales file the TOC loads, and, where `io.popen` answers, every such file on disk. One documented exemption: `core/Database.lua` may name `matsPoint` (its 2 -> 3 step has to drop the key by name). Source comments that told the history say "v0.2.0's used-in window" instead of the old name.
  - Review Focus 5's route case ("mats bar: the mat view opens floating ... docked ... in combat ... stood down ...") lives in `tests/test_tree_nav.lua`, on tests/tree_env.lua's fake Professions window (the mats bar's fixture has none); it calls `NS.MatsBar.ClickItem` directly and walks the window's frame tree for a secure template. The slot-click case itself stays in `tests/test_matsbar.lua`, whose combat case now also checks every frame made for a secure template.
  - The "slash and launcher" case lives in `tests/test_launcher.lua` (it needs the launcher's menu helper and `NS.COMMANDS`). `docs/ARCHITECTURE.md` records the unchanged 25 verbs and the unchanged bus.
  - `L["›"]` stays (the reopen tab draws it); `‹`, `‹›`, `Back`, `Forward` and the other retired keys are deleted. The locale case "Mats tree names only the used-in tree" became "no key names a Mats tree".
  - Existing cases rewritten beyond the plan's list: test_tree_chrome's reagent tooltip case (its Mats tree half reads the mat view's root and the recipe root), test_tree_view's used-in root case (now the mat view's root), test_tooltip's fixture hint, test_recipe_tree's lock label, and the band-click case's Ctrl-click (now its Used in tab). The README's Usage text and the 0.2.0-era FAQ answer lose the Mats tree now (the same-commit ripple), so R5's README work is the "Where did the Mats tree go?" FAQ and the badge.
  - Smoke: MATS-1..5 and NAV-5 retired; NAV-1, NAV-2, NAV-3, NAV-4, TREE-22, TREE-24, BAR-8, BAR-12, BAR-16, CARD-3 and CARD-7 sentences rewritten; the MATS and NAV index rows and the v0.2.0 sign-off row updated. R5's round sign-off should list NAV-2, NAV-4, BAR-8, BAR-12, BAR-16, TREE-22 and TREE-24 as R4 rewrites.
  - A back and forward history for the Recipe tree is recorded in docs/known-limitations.md as pending the owner.
- **R4 review fixes (7dd7812):**
  - A mat view no longer holds the pin against the Professions list: `RECIPE_SELECTED` takes the tree back from a mat view (`follow` runs when `following or root.mat`, and sets `following = true`). This also applies to a mat view opened by the in-tree ↗; the plan's "pinned" rule for the mat view now means "until the next recipe picked in the list or `Recipe tree ›`". `ShowItem` and `PinRecipe` pins are unchanged. `hostShown` was left alone: the follow change alone covers the docked case.
  - In test mode `RT.ShowUsedIn` only shows the sample (the stood-down refusal still comes first).
  - `MB.ClickItem` closes the flyout only after `RT.ShowUsedIn` returns true.
  - The row hint for a node with no item (an enchant root) is `L["Right-click: menu"]` (new key).
  - The retirement scan matches on lowercased lines; TestMode.lua's comment says "docked tree board".
  - TreeView's default source pane and `TV.SourcesFor` are kept and documented as unused by the addon (the module-map row and the file header), rather than deleted, as the plan allowed.
  - Skipped: re-pointing MATS-1..5's retirement text away from CARD-12 and BAR-27. The plan's R4 section prescribes that wording, and R5 writes both rows. R5's "pending sign-off" docs case should also check that every ID a retired row names exists.
- **R5 as built (the builder's calls where the plan left a choice):**
  - The smoke IDs are the plan's: TREE-27, TREE-28, CARD-9..12, NAV-7 and BAR-27 were all free. CARD-9 ("the round 3 card beside ItemTree's", screenshot 37) covers the bar's build and the icon header's size and spacing against ItemTree, which CARD-8 (the bar's proportions, needle and triangles) does not.
  - TREE-24 (the ↗ "goes when the pointer leaves") and TREE-25 (the cart "between swap and dock") still described the pre-round-3 marks, so their sentences were rewritten. TREE-25 joins the round's list.
  - The round's sign-off row owes TREE-14, TREE-17, TREE-18, TREE-22..25, TREE-27, TREE-28, NAV-1..4, NAV-7, CARD-2, CARD-3, CARD-7..12, BAR-8, BAR-12, BAR-16, BAR-27 and TEST-1 (from the git diff of the smoke page since the branch base), grouped per milestone in its Why cell. `test_docs.lua`'s window redo case and the new round 3 case share one helper (`assertOwed`).
  - The "no live check sends the tester to the Mats tree" case also checks that every ID a retired row names exists (the R4 review's ask). CARD-12 says "v0.2.0's used-in window (MATS-1..5)" rather than naming the Mats tree.
  - A fourth docs case pins the README: the FAQ's "Where did the Mats tree go?", and Usage names the fold mark, Sources and Used in and no longer the Mats tree. The round 3 spec and plan joined `KNOWN_DESIGNS`, the hub case's floor list.
  - The README badge is 691/691 (`docs/test-cases.md`'s Total). The suite reads 689 passed / 3 skipped without the sibling `../LibKa0s` link and 691 / 1 with it.
  - **The sighted complexity pass found two functions above CCN 15 that the gate's bare `lizard` missed.** The automated-test runner's first run (at `34e3191`) measured `givesLines` (`modules/TreeCardList.lua`, R3) at 18 and the bar case in `tests/test_recipe_card_layout.lua` (R1) at 16. The bare `lizard` is blind past `#`, and `test_lizard_sighted` passed. `3f820d3` split both: `vendorLines`, and two assertion helpers, with no change in behavior. That first bundle was never committed and measured a tree this commit changed, so it was deleted along with its RESULTS.md row. The recorded run (`20261205-144629`, at `3f820d3`) reads max CCN 15 with 0 warnings. Future gate lines should quote `bash tests/_kit/run-automated-tests.sh --suite complexity` (automated-tests-§3), not the bare `lizard`.
  - The `../LibKa0s` link was absent, so R5 created it for the record and removed it afterwards.
- **R5 review fixes (3efc40d):**
  - CARD-12 had a Used in row's click moving with the next list pick; `RT.PinRecipe` pins it, so the row now says pinned until `Recipe tree ›`, and checks a linked or guild view (Status and Can are your own, no taint). BAR-27's wording stays: the mat view does give way to the next pick.
  - CARD-11 checks `Source needs ForeverDB` with ForeverDB disabled. It names only that case, because `noFdb` is set only when ForeverDB is absent, not while ForeverDB_Full is loading.
  - NAV-7: the two reviews disagreed on the hot color (gold in the default skin, or orange). `text.link` is `{1, 0.5, 0}` in Ka0s Default (`libs/LibKa0s/SkinDefs.lua:350`), so the row reads the skin's link color, orange on Ka0s Default, with a gold halo (`tc.markGlow`).
  - `test_docs`: smoke blocks now end at a blank line or table row, using their own splitter, because `lines()`'s gmatch yields empty matches between lines. A row counts as retired only when its first line opens `Retired in`, and a retired row's ranges are expanded with `expandIds`. A planted `Mats tree` in CARD-12 and a planted `CARD-9..99` in a retired row both turned the case red before the plant was reverted.
  - Global Constraints name the sighted complexity pass as the CCN gate. The workflow's gate text and the next plan template are outside this repo, so they are flagged in the hand-off rather than edited.
  - The repaint API growth (the `GetLocale` calls from Skin's font resolution and the `CreateColor` calls from the bar's gloss gradients) is tracked in docs/known-limitations.md, where the release gate will see it. The frozen record bundle's ANALYSIS.md is left as recorded, and the code change waits for a follow-up because it is R1/R3 code, not R5's docs scope.

- **Smoke IDs (R5):** TREE-27 (820 px and the separated pane), TREE-28 (the fold mark), CARD-9 (the bar against ItemTree's), CARD-10 (the icon header on both cards), CARD-11 (Sources tab), CARD-12 (Used in tab), NAV-7 (the ↗ states, tooltip and click), BAR-27 (a slot click opens the mat view). If an ID is taken by then, take the next free one and record it here.

---

## R1: Card polish — ItemTree skill bar, icon header, always-visible ↗ (spec 2, 3, 4)

**Files:**
- Modify:
  - `modules/TreeCardBar.lua`: outer edge, segment gaps, gloss, needle and triangles;
  - `modules/TreeCard.lua`: the fixed header, with `Card.HeadLines`;
  - `modules/TreeView.lua`: the `PaintLines` top inset;
  - `modules/TreeRows.lua`: mark rule, states, glow and tooltip;
  - `core/Compat.lua`: `SetGradient`, `Triangle`;
  - `core/SkinSetup.lua`: `tc.barOuter`, `tc.barGlossHi`, `tc.barGlossLo`, `tc.barNeedleGlow`, `tc.markGlow`;
  - `core/Constants.lua`: `C.CARD.BAR_H = 16`, `BAR_LINE_H = 50`, `NEEDLE_H = 24`, `HEAD_H = 52`, `ICON = 44`;
  - `locales/enUS.lua`: `Show where it's used`, `%s · held %d · needed %d`.
- Test: `tests/test_recipe_card_layout.lua`, `tests/test_tree_nav.lua`, `tests/test_skinsetup.lua`.

**Interfaces:**
- Consumes: `NS.RecipeCard.SkillBar(t, skill)` (unchanged model), `NS.Skin.IconBorder`, `NS.Widgets.HeaderButton` (`SetTint`, the spec `tip`).
- Produces:
  - `NS.Compat.SetGradient(tex, orientation, top, bottom)`, where `top` and `bottom` are `{ r, g, b, a }`;
  - `NS.Compat.Triangle(tex, dir) -> boolean`, `dir` `"UP"|"DOWN"`, false when it fell back to art;
  - `NS.TreeCard.Head(view) -> frame` with `.icon`, `.title` and `.sub` (an array of two font strings);
  - `NS.TreeCard.HeadLines(view) -> { title, sub1[, sub2] }`;
  - `NS.TreeView.PaintLines(view, lines, top)`;
  - `NS.TreeRows.MarkState(row) -> "rest"|"hot"|nil` (nil: no mark), for the suites;
  - the bar fields `bar.outer`, `bar.backing`, `bar.gloss[i]`, `bar.needle`, `bar.needleGlow`, `bar.tri` (`{ up, down }`).

- [x] Step 1, failing tests:
  - "recipe card: the skill bar has an outer edge in tc.barOuter, a dark border, a 1 px gap between segments, and a gloss over each segment from tc.barGlossHi to tc.barGlossLo": assert `bar.outer` points 2 px outside the bar, segment i+1's left = segment i's right + 1, `#bar.gloss == 4`, and each gloss's recorded gradient colours equal the two tokens.
  - "recipe card: the needle is 3 px wide, taller than the bar, with a triangle above and below and a glow": assert `bar.needle` width 3, height `C.CARD.NEEDLE_H` > `C.CARD.BAR_H`, `bar.tri.up` is anchored above the bar's top and `bar.tri.down` below its bottom, and `bar.needleGlow` is shown with blend mode `ADD`. The thresholds and `You: N` still sit under the bar.
  - "card header: a 44 px icon left of the name and the craft counts on the recipe card, and the need line on the reagent card": assert the head frame is `C.CARD.HEAD_H` high and its icon is 44×44 with the crafted item's texture. On the recipe card the title is the recipe name and `sub[1]` is `Craft now: N · after sub-crafts: +N`; on a reagent card it is `Gathered · held 0 · needed 1`. The first line-list button's top is at `-C.CARD.HEAD_H`, and the bar line spans the pane's full width (not beside the icon).
  - "card header: an enchant's recipe card shows the recipe's spell icon; a reagent with a note shows it as the second sub-line".
  - "tree rows: the ↗ mark shows on every live row with an item, dim at rest, and lights with a glow under the pointer on the row or on the mark": assert `TR.MarkState(row) == "rest"` and the recorded tint `icon.dim` on every plain row and band. Then after the row's `OnEnter` the state is `"hot"`, the tint is nil and `row.markGlow:IsShown()`. After `OnLeave` it is back to `"rest"`. An enchant root has `nil`, and a test-mode sample row has `nil`.
  - Review Focus 1: "tree rows: the mark's own tooltip reads Show where it's used, the row's item tooltip shows only off the mark, and leaving both leaves none". Walk the pointer row → mark → row → away. Assert the GameTooltip owner and first line at each step: the item name, then `Show where it's used`, then the item name, then hidden. Repeat with a repaint (`view:Paint()`) while on the mark, and the mark's tooltip stays.
  - "skin setup: the round 3 tokens follow their library tokens, and the gloss tokens follow none": `tc.barOuter`, `tc.barNeedleGlow` and `tc.markGlow` resolve under a second skin to that skin's followed value; `tc.barGlossHi` and `tc.barGlossLo` keep their defaults.
  - Update "tree rows: the go mark sits in its own 22 px column, shown on the hovered row only and always on a band, ..." to "tree rows: the go mark sits in its own 22 px column on every row with an item, and never overlaps the name". Delete its "only while hovered" assertion.
- [x] Step 2: run them red (`KA0S_KIT_CLIENT=forever lua tests/run.lua`; the new cases fail on the missing fields, tokens and state).
- [x] Step 3: implement the Interfaces above per the builder decisions. Keep `CB.Layout`'s tick placement (gray first, then the first, yellow, green) unchanged.
- [x] Step 4: run the gate green.
- [x] Step 5: docs ripple: module-map (TreeCardBar, TreeCard and TreeRows lines), `docs/test-cases.md`, the README badge, and the smoke rows these changes make wrong. CARD-2 and CARD-8 describe the old bar and header; NAV-1 says the mark shows only under the pointer. Rewrite those sentences.
- [x] Step 6: commit `feat(card): ItemTree skill bar, an icon header on both cards, and an always-visible ↗`.

## R2: Window — 820 px, separated right pane, collapse mark, ⇄ removed (spec 1, 5)

**Files:**
- Modify:
  - `core/Constants.lua`: `C.RECIPE_TREE.W = 820`, `FOLD_W`, `C.TREE.SHOP_W_FOLDED = 60`;
  - `modules/RecipeTree.lua`: extras without `swap`, with `fold`; `place` honours the fold; `RT.Fold`, `RT.IsFolded`; `paintMarks` drops swap;
  - `modules/TreeView.lua`: `View:SetDetailShown(on)`, the pane fill and divider;
  - `modules/TreeChrome.lua`: `Chrome:SetTitleFit(foldedRight)`, a left-anchored title bounded by the marks;
  - `settings/Schema.lua`: the `char` branch in `resolveRoot`;
  - `settings/Pages.lua`: the `char.treeFolded` row, `skipRender`;
  - `defaults/Profile.lua`: `char.treeFolded = false`;
  - `core/SkinSetup.lua`: `tc.paneBg`, `tc.paneDivider`, `tc.paneHairline`;
  - `locales/enUS.lua`: `Hide the details pane`, `Show the details pane`, `«`, `+ List`; delete `Open in the other tree` only if the Mats tree's own swap mark no longer uses it (it does until R4, so keep it).
- Test: `tests/test_recipe_tree.lua`, `tests/test_tree_chrome.lua`, `tests/test_schema.lua`, `tests/test_tree_view.lua`, `tests/test_tree_nav.lua` (the swap cases lose their Recipe Tree half).

**Interfaces:**
- Consumes: R1's `TV.PaintLines(view, lines, top)`.
- Produces:
  - `NS.RecipeTree.Fold(on: boolean|nil)`: nil toggles; it writes `char.treeFolded` through `NS.SetByPath` and re-places the window;
  - `NS.RecipeTree.IsFolded() -> boolean`;
  - `NS.RecipeTree.Width() -> 820 | 342`;
  - `View:SetDetailShown(on)` and `View:DetailShown() -> boolean`;
  - the title-bar extra key `fold`;
  - `view.paneBg`, `view.paneDivider` and `view.paneHairline` (textures, for the suites).

- [x] Step 1, failing tests:
  - "recipe tree: docked and floating are 820 px wide, the tree pane is 330 and the right pane 490": assert `RT.Width() == 820` in both placements, `view.treeWidth == 330`, and the src pane's width is 820 − 330 − 3·PAD within 1 px.
  - "recipe tree: the right pane sits on tc.paneBg behind a 2 px tc.paneDivider and a 1 px tc.paneHairline": assert the textures' tokens and their anchors on the src pane's left edge, and that a skin switch repaints all three.
  - "tree chrome: the title marks are shop, fold, dock, lock, settings, close; no swap mark": assert `hb.order` and `hb.extras.swap == nil`.
  - "recipe tree: the fold mark folds the right pane away to 342 px and back; a row selected while folded does not unfold it": click fold, then assert `RT.Width() == 342`, `RT.IsFolded()`, `view:DetailShown() == false`, the src pane hidden, and `NS.GetSetting("char.treeFolded") == true`. Select a reagent row, and it is still folded with the card not painted (a spy on `NS.TreeCard.Paint` records 0 calls). Click again, and it is 820 with the card painted for the selected row. The mark's art is `chevron-left` while open and `chevron-right` while folded.
  - Review Focus 2: "recipe tree: folding a floating window keeps its left edge; docked, the left edge stays on the host": a floating window at CENTER folds, and its `GetLeft()` is unchanged within 1 px. Docked, the TOPLEFT anchor to the host's TOPRIGHT + `DockX()` is unchanged.
  - Review Focus 2: "recipe tree: the fold survives a reload and a profile switch, copy or reset leaves it alone": set the fold, then rebuild the addon from the same saved variables, and it opens folded. Switch, copy and reset the profile, and `char.treeFolded` is still true.
  - Review Focus 2: "tree chrome: folded at 342 px the title never overlaps the marks": assert the title's right edge ≤ the leftmost mark's left − 4, the title is left-anchored at 8 px, it reads `TradeCraft - Recipe Tree` (truncated by width, not reworded), and the shopping button reads `+ List`. Unfolded, the title is centered again and the button reads `+ Shopping list`.
  - "schema: char.treeFolded is a char-scope bool row with a default, drawn by no control": assert the row exists with `skipRender`, `NS.SetByPath("char.treeFolded", true)` writes `NS.db.char.treeFolded`, and `NS.db.profile.char` stays nil.
  - Update "tree nav: swap from the Recipe Tree's selected reagent opens the Mats Tree on it; ..." to keep only the Mats tree's half.
- [x] Step 2: run them red.
- [x] Step 3: implement per the builder decisions. `place()` uses `RT.IsFolded() and WIN.FOLD_W or WIN.W` in both placements and calls `view:SetDetailShown(not folded)` and `chrome:SetTitleFit(folded)`. Drop the swap mark's `SetMarkEnabled` from `paintMarks`.
- [x] Step 4: run the gate green.
- [x] Step 5: docs ripple:
  - `docs/schema.md`: `char.treeFolded`, and the char branch;
  - `docs/settings-panel.md`: the row is undrawn;
  - module-map, `docs/known-limitations.md`: 820 px docked and unclamped replaces the 720 entry; the chevron fold art is pending the owner;
  - `docs/test-cases.md`, the README badge;
  - smoke TREE-17 (the marks), TREE-23 (one width, now 820) and NAV-5 (the Recipe Tree's half of the swap retired) rewritten.
- [x] Step 6: commit `feat(tree): 820 px with a separated right pane, a fold mark remembered per character, and no swap mark`.

## R3: Reagent card tabs — Sources and Used in (spec 6, the click half of spec 4)

**Files:**
- Create:
  - `modules/ReagentCard.lua`: `NS.ReagentCard`, the model;
  - `modules/TreeCardList.lua`: `NS.TreeCardList`, the painter;
  - `tests/test_reagent_card.lua`.
- Modify:
  - `TradeCraft.toc`: the two files after `modules\RecipeCard.lua`, before `modules\TreeCard.lua`;
  - `tests/run.lua`: the suite after `test_recipe_card_layout`;
  - `modules/TreeCard.lua`: the reagent card is header, tabs and list; the old Sources, Price and Recipes lines and the "Open in the Mats tree" link go; `Card.SetTab`;
  - `modules/TreeView.lua`: `rate` moves out; `View:Select` clears `cardTab`, `cardFolds` and the list scroll on a new key;
  - `modules/RecipeCard.lua`: `RC.ZoneOf(src)` over the existing zone cache; `RC.Reagent` drops `sources`, `usedIn` and `known`;
  - `modules/TreeNav.lua`: `TN.ShowUsedIn`;
  - `modules/TreeRows.lua`: the mark's click calls `TN.ShowUsedIn`;
  - `modules/TreeModel.lua`: the `mat` root;
  - `modules/RecipeTree.lua`: `RT.ShowUsedIn`;
  - `modules/TestMode.lua`: `ReagentLists`;
  - `core/Constants.lua`: `C.CARD_LIST`;
  - `locales/enUS.lua`: Sources, Used in, Drops, Vendors, Gathering nodes, Crafted, Other, Source, Zone, Chance, Recipe, Uses, Status, Can, the two footer hints, the tooltip lines and hints.
- Test: `tests/test_reagent_card.lua`, `tests/test_tree_nav.lua`, `tests/test_recipe_card_layout.lua` (the "reagent card: the same section style" case rewritten for the header and tabs), `tests/test_tree_model.lua`, `tests/test_test_mode.lua`.

**Interfaces:**
- Consumes:
  - R1's `NS.TreeCard.Head(view)`;
  - R2's `View:DetailShown()`;
  - `NS.Classify:Sources(itemID)`, `NS.Classify:RankVendors(src)`, `NS.RecipeFacts:MakersOf(itemID)`;
  - `NS.TreeModel:Build(root, qty)`, `NS.Waypoint:Pick(src)` / `:To(src)`;
  - `NS.Tooltip.ShowItem(owner, itemID, extras, group)`, `NS.TreeNav.LinkItem(itemID)`, `NS.RecipeTree.PinRecipe(recipeID)`.
- Produces:
  - `NS.ReagentCard.Sources(node) -> { bands = { { kind, title, rows = { { name, kind, src, chance, price, zone, level, type, recipeID, known } } } }, count, status }`, where `kind` is one of `"drop"|"vendor"|"node"|"crafted"|"other"` and `status` is `nil|"noFdb"|"none"`;
  - `NS.ReagentCard.UsedIn(itemID) -> { rows = { { recipeID, name, icon, uses, known, can, madeID } }, count, known }`;
  - `NS.ReagentCard.Rate(chance) -> string|nil`;
  - `NS.RecipeCard.ZoneOf(src) -> string|nil`;
  - `NS.TreeCardList.Create(view, pane) -> list`, `TreeCardList.Paint(view, list, model, tab)`, `TreeCardList.Rows(list) -> { { text, cells = { ... }, band = bool } }` (visible rows, for the suites), `TreeCardList.Tabs(list) -> { sources = button, usedIn = button }`;
  - `NS.TreeCard.SetTab(view, tab)`, `NS.TreeCard.Tab(view) -> "sources"|"usedIn"|nil` (nil on the recipe card);
  - `NS.TreeNav.ShowUsedIn(view, node) -> boolean`;
  - `NS.RecipeTree.ShowUsedIn(item: number|string) -> boolean`;
  - TreeModel root `{ itemID = id, mat = true }`;
  - `NS.TestMode.ReagentLists() -> { sources = <Sources shape>, usedIn = <UsedIn shape> }`.

- [x] Step 1, failing tests (`tests/test_reagent_card.lua` unless named):
  - "reagent card model: sources fold into Drops, Vendors, Gathering nodes, Crafted and Other, only the kinds present, in that order, drops by chance highest first": fixture with 3 drops (30%, 72%, 5%), 1 vendor (price 38), 1 object, and 1 maker. Assert the band kinds `{ "drop", "vendor", "node", "crafted" }`, the drop chances in order `0.72, 0.30, 0.05`, and the vendor row's `price == 38` with `chance == nil`.
  - "reagent card: the card is the icon header, then Sources and Used in tabs with their counts; Sources is the default on each new reagent": select reagent A, and the tab is `"sources"` with labels `Sources` / `24` and `Used in` / `5`. Click Used in, then select reagent B, and the tab is `"sources"` again. Selecting the recipe row gives `NS.TreeCard.Tab(view) == nil` and the list hidden.
  - "reagent card: Sources rows show Source, Zone and Chance under a SortHeaderBar header, 24 px high, striped, with a folding band per kind and its count": assert the header labels, `S.SortHeaderBar` called on the header (spy), row height 24, `S.ListRow` stripe on even plain rows only, the band text `Drops` with count `3`, and a click on the band hiding its rows and a second click showing them. A vendor row's Chance cell is the coin text, and a row with no chance has a blank cell.
  - "reagent card: Used in rows show Recipe, Uses, Status and Can in the Mats tree's order, Known in sem.good and Not learned in text.muted": assert the row order equals `NS.TreeModel:Build({ itemID = id, usedIn = true }).children`'s, the Status tokens, and Can `-` for an unlearned recipe. The footer reads `Used in 5 recipes · 2 known · click one to open it`.
  - "reagent card: a source row's tooltip names the source, its type, level and zone, the chance or price, the nearest spot, then the hint; a click sets a waypoint where a spot is known and Shift-click links": assert the `Tip.ShowLines` title and lines (spy). The click calls `NS.Waypoint:To` once with that row's `src`. A row whose `Pick` answers nil makes no call. Shift-click inserts the reagent's link and sets no waypoint.
  - "reagent card: a Used in row's tooltip is the crafted item's game tooltip with the need line and a hint; a click opens that recipe in the tree, pinned; Shift-click links": assert `NS.Tooltip.ShowItem`'s itemID is `madeID` and its extras' lines. The click leaves `RT.Current() == recipeID` with `RT.IsFollowing() == false`.
  - Review Focus 3: "reagent card: 200 drops scroll inside the pane, the wheel stops at both ends, and only painted rows look up a zone": a spy on `NS.RecipeCard.ZoneOf` counts calls ≤ the rows on screen. Wheel down past the end, and the offset is the max. Wheel up past the start, and it is 0.
  - Review Focus 3: "reagent card: a reagent with no sources reads one line in the list and its tab reads Sources 0; before ForeverDB loads it reads Source needs ForeverDB".
  - Review Focus 4: "reagent card: a rebuild keeps the tab and the scroll for the same reagent; folding and unfolding the pane keeps the tab": on Used in, scrolled 3 rows, fire `BAGS_CHANGED` and `KNOWN_CHANGED`, and the tab is still Used in with offset 3. `RT.Fold(true)` then `RT.Fold(false)` gives Used in again.
  - `tests/test_tree_nav.lua`: "tree rows: a reagent's ↗ selects it and opens its Used in tab; on the already-selected reagent it switches to Used in; the recipe root's ↗ opens the mat view of its made item": assert `view:Selected()` and `NS.TreeCard.Tab(view) == "usedIn"`. For the root, `RT.Root()` equals `{ itemID = made, mat = true }`, with the view showing one band and the card on Used in.
  - `tests/test_tree_model.lua`: "tree model: a mat root is one band with no children, keyed m<id>".
  - `tests/test_test_mode.lua`: "test mode: the reagent card shows the header, both tabs and the sample lists; a row's click and Shift-click do nothing".
- [x] Step 2: run them red.
- [x] Step 3: implement the model, then the painter, then wire `TreeCard` (`build` dispatches to the list for a non-recipe node; `Card.Paint` paints the head, then the line list with `top = C.CARD.HEAD_H` for the recipe card or the list for a reagent), then `TN.ShowUsedIn`, `RT.ShowUsedIn` and the `mat` root. No function above CCN 15: split the tooltip-line builders per kind.
- [x] Step 4: run the gate green.
- [x] Step 5: docs ripple:
  - module-map: two new files, the TOC order;
  - `docs/data-flow.md`: the card's model and painter, and the mat view;
  - `docs/test-cases.md`, the README badge;
  - smoke rows CARD-2..7 sentences on the reagent card's Sources, Price and Recipes sections, rewritten;
  - TEST-1's reagent card line.
- [x] Step 6: commit `feat(card): Sources and Used in list tabs on the reagent card; the row ↗ shows where it's used`.

## R4: Retire the Mats tree (spec 7)

**Files:**
- Delete: `modules/MatsTree.lua`, `tests/test_mats_tree.lua`.
- Modify:
  - `TradeCraft.toc`: the line and its comment go;
  - `tests/run.lua`: drop `test_mats_tree`;
  - `core/TradeCraft.lua`: the four `NS.MatsTree` calls;
  - `settings/Pages.lua`: its `ApplySettings` call; the lock row's copy;
  - `modules/Diagnostics.lua`: the `MT` facts;
  - `modules/MatsBar.lua`: `ClickItem` calls `NS.RecipeTree.ShowUsedIn(itemID)`; the header;
  - `modules/MatsBarSlot.lua`: the hint key;
  - `modules/TreeNav.lua`: history, Target, Open, OpenOther and Swap removed; `UsedInTarget`; the menu row; Ctrl-click;
  - `modules/TreeRows.lua`: the `nav` branches, `MatsColumns`, `StatusText`, `CanText` and `matsLines` go; the hint key;
  - `modules/TreeView.lua`: `nav`, `actOn = "selected"` and the Mats tree header prose go;
  - `modules/TestMode.lua`: `MatsRoot` and `MatsStatus` go;
  - `modules/RecipeTree.lua`: the Mats tree prose;
  - `core/Constants.lua`: `C.MATS_TREE`, `C.NAV.HISTORY_MAX`, `C.MATS_COLS` and the layers comment's Mats tree row go;
  - `core/Database.lua`: step 2 → 3;
  - `defaults/Profile.lua`: the `matsPoint` comment;
  - `locales/enUS.lua`:
    - delete: `Mats Tree`, `Open in the Mats tree`, `Open in the Recipe tree`, `Open in the other tree`, `Nothing to open in the other tree`, `Test mode: the Mats tree shows a sample mat, not your recipes.`, `Click a mat on the mats bar to see the recipes that use it.`, `Click: Mats tree · Shift-click: link · Alt-click: hide · Right-click: menu`, `Back`, `Forward`, `‹`, `›`, `‹›`, `Click: select it`, `Ctrl-click: the other tree · Shift-click: link · Right-click: menu`, `Lock the tree windows` and its description;
    - add: `Click: where it's used · Shift-click: link · Alt-click: hide · Right-click: menu`, `Ctrl-click: where it's used · Shift-click: link · Right-click: menu`, `Lock the Recipe tree` and its description.
- Test: `tests/test_matsbar.lua`, `tests/test_tree_nav.lua`, `tests/test_database.lua`, `tests/test_slash.lua`, `tests/test_launcher.lua`, `tests/test_keybinds.lua`, `tests/test_surface_parity.lua`, `tests/test_locale.lua`, `tests/test_recipe_card.lua`, `tests/test_tree_chrome.lua`, `tests/test_tree_view.lua`, `tests/test_matsbar_items.lua` (each loses its Mats tree references).

**Interfaces:**
- Consumes: R3's `NS.RecipeTree.ShowUsedIn(item)` and `NS.TreeNav.ShowUsedIn(view, node)`.
- Produces:
  - `NS.TreeNav.UsedInTarget(node) -> number|nil` (the node's itemID);
  - `TN.MenuRows(node)`, whose first row has `value = "usedIn"`; the `from` argument is gone;
  - `NS.SCHEMA_VERSION == 3`.
  - No `NS.MatsTree` remains.

- [x] Step 1, failing tests:
  - `tests/test_matsbar.lua`: "mats bar: a slot click opens the Recipe Tree's mat view, the mat as the only band and the card on Used in; Shift-click still links and Alt-click still hides": assert `RT.IsShown()`, `RT.Root()` `{ itemID = id, mat = true }`, one row and a band, and `NS.TreeCard.Tab(view) == "usedIn"`. The slot's hint line is the new key.
  - Review Focus 5: "mats bar: the mat view opens floating with the Professions window closed and docked with it open; in combat it opens with nothing protected; stood down it refuses with one line": assert `RT.Placement()` in both host states, the combat flag on with the window shown and no secure template in its frame tree, and stood down `RT.IsShown() == false` with exactly one chat line.
  - Review Focus 5: `tests/test_database.lua`: "migration: a stored tree.matsPoint is dropped, every other tree key survives, and the runner stamps 3": a profile with `tree = { matsPoint = {...}, point = {...}, dock = false, locked = true }` keeps `point`, `dock` and `locked`, has `matsPoint == nil`, and `global.schemaVersion == 3`. A second run changes nothing.
  - `tests/test_tree_nav.lua`: "tree nav: Ctrl-click and the menu's first row show where a row's item is used; a node with no item has it disabled". Rewrite the menu case's labels to `Show where it's used` · `Show in Professions` · `Link to chat` · `+ Shopping list` · `Track`. Delete the history, swap and other-tree target cases, and keep "test mode acts on nothing" against the new routes.
  - "retirement: no source file, TOC line, constant or locale key names the Mats tree": scan `TradeCraft.toc`, `core/`, `modules/`, `settings/`, `defaults/` and `locales/` for `MatsTree`, `MATS_TREE`, `matsPoint`, `Mats tree` and `Mats Tree`, with 0 hits (in `tests/test_surface_parity.lua`).
  - `tests/test_slash.lua` / `tests/test_launcher.lua`: "slash and launcher: no verb or launcher entry was the Mats tree's; /tc help lists none": pins the builder decision.
- [x] Step 2: run them red.
- [x] Step 3: implement. Delete first, then follow the gate's failures to every caller. Then the migration and the locale sweep.
- [x] Step 4: run the gate green (lizard and size bands included).
- [x] Step 5: docs ripple:
  - module-map: MatsTree gone;
  - `docs/ARCHITECTURE.md`: the windows, the bus and the verbs (unchanged count, recorded);
  - `docs/schema.md`: `matsPoint` gone, the 2 → 3 step, `SCHEMA_VERSION` 3;
  - `docs/data-flow.md`, `docs/scope.md`, `docs/profiles.md`, `docs/performance.md`, `docs/taint.md` where they name the Mats tree;
  - `docs/test-cases.md`, the README badge;
  - smoke: MATS-1..5 marked retired ("Retired in round 3 R4: the Mats tree window is gone; CARD-12 and BAR-27 cover its job"); NAV-2, NAV-4 and NAV-5 rewritten or retired; BAR rows naming the slot click rewritten; the index row for MATS updated.
- [x] Step 6: commit `feat(tree): retire the Mats tree; the mats bar, Ctrl-click and the row menu show where it's used in the Recipe Tree`.

## R5: Docs sync, smoke rows, automated-test record (no bump)

**Files:**
- Modify: `docs/smoke-tests.md`, `README.md` (Usage, FAQ, badge), `docs/ARCHITECTURE.md` (overview links this spec and plan), `docs/known-limitations.md`, `docs/module-map.md`, `tests/test_docs.lua`.
- Create: `docs/automated-tests/<YYYYMMDD-HHMMSS>/` (the record bundle).

- [x] Step 1, failing tests (`tests/test_docs.lua`):
  - "docs: the pending sign-off owes every smoke check round 3 added or rewrote": a row whose Origin names `Recipe Tree round 3` lists TREE-27, TREE-28, CARD-9..12, NAV-7, BAR-27 and every row R1..R4 rewrote. Red until the row exists.
  - "docs: no live smoke check sends the tester to the Mats tree": every check that names the Mats tree is marked retired. Red until R4's sweep is complete.
  - The existing hub case goes red until `docs/ARCHITECTURE.md` links this spec and plan.
- [x] Step 2: run them red.
- [x] Step 3: add the smoke rows (IDs per the builder decisions):
  - **TREE-27**: 820 px docked and floating; the separated pane in two skins.
  - **TREE-28**: the fold mark folds and unfolds; the title fits; `/reload` and a second character.
  - **CARD-9**: the bar beside ItemTree's (screenshot 37's look).
  - **CARD-10**: the icon header on a recipe, an enchant and a reagent.
  - **CARD-11**: Sources bands, columns, scrolling, tooltips, waypoint and link.
  - **CARD-12**: Used in rows, tooltips, a click opens the recipe pinned.
  - **NAV-7**: the ↗ at rest and hot, its tooltip, its click.
  - **BAR-27**: a slot click opens the mat view.

  Update the index ranges, then the round's pending sign-off row. README: Usage names the tabs and the fold mark, and drops the Mats tree; the FAQ gets "Where did the Mats tree go?"; the badge is updated. known-limitations: the 820 px docked overflow, the chevron fold art and `transfer` left declared are pending the owner. ARCHITECTURE: the overview names the card list and the mat view and links the round 3 spec and plan.
- [x] Step 4: run the gate green.
- [x] Step 5: the automated-test record. Follow the dev-copilot `wow-automated-tests` playbook (non-release run, `forever` profile, on a clean tree):
  - `test -e "/mnt/d/Profile/Users/Tushar/Documents/GIT/#Worktrees/LibKa0s" || { ln -s ../LibKa0s "/mnt/d/Profile/Users/Tushar/Documents/GIT/#Worktrees/LibKa0s"; MADE_LINK=1; }`;
  - run the battery and write the bundle, RESULTS.md and ANALYSIS.md;
  - `[ "$MADE_LINK" = 1 ] && rm "/mnt/d/Profile/Users/Tushar/Documents/GIT/#Worktrees/LibKa0s"` (remove the link only if this step created it).
- [x] Step 6: commit the docs `docs: round 3 smoke rows, sign-off and doc sync`, then the bundle `test(record): automated-test record for Recipe Tree round 3`, then mark every ledger row in `docs(plan): round 3 ledger`.

## Open questions and risks

- **`SetVertexOffset` on WoW Forever:** if the client lacks it, the needle's triangles fall back to the chevron art. `/tc probe` gains no row: the fallback is visible in CARD-9, and the tester records which one drew in docs/forever-quirks.md.
- **ForeverDB NPC level and type:** if `F.NPC` records carry neither, the source tooltip's second line is the zone alone. The spec says "where known".
- **820 px docked:** wider than before and unclamped, so a narrow screen cuts more. The fold mark is the mitigation. TREE-27 asks the tester to note the cut.
