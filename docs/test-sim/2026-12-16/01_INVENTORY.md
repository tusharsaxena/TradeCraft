# Test and sim mode re-look, 2026-12-16: the inventory

`/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.31.2), Phase 1, run before the next release. The
release carries everything on `master` since the tag `2.0.0-release` (`git log 2.0.0-release..HEAD`,
read at `46b2629` on `feat/2026-12-16-pre-release`). The **focus area** is what that range adds that
the 2026-12-14 re-look (`docs/test-sim/2026-12-14/`) did not already cover:

- **FF-2** (`5382085`): the window fade (LibKa0s#98). General > Window, and every own window and
  display shown and hidden through the library's fader.
- **FF-3** (`ddac99e`): the folded `TEST` word is the library fold's own marker (`spec.marker`,
  WidgetsHeader 6). It replaces the 2026-12-14 re-look's hand-built TS-1 word.
- **R8-TC1** (`efd7caf`): a gathered reagent's auction price reads `AH <coins>` on the reagent
  badge, on the item tooltip's Gathered line and on the recipe card's Cost rows, through one helper,
  `NS.Prices.SourceText`.
- **R8-TC2** (`c869560`): the Recipe tree's reagent card header reads the source with its price
  (line 1), then `held N · needed N` in the Have column's colors (line 2), and rises under the title
  bar.
- **R8-TC3** (`9b6c123`): *Show waypoints with* (`waypoint.provider`: TomTom, TradeCraft's arrow or
  chat; schema 5) and the `Waypoint set: …` chat line. Test mode's sample arrow shows only under the
  arrow provider.
- **R9-TC1** (`30877c8`): *Add to shopping list* and *Add to tracker* on the recipe row's right-click
  menu.
- **R9-TC2** (`2d9aa56`): the buttons are renamed *Add to shopping list* and *Add to tracker ×N*, and
  the folded tree's face reads *Add to list*.
- **R9-TC3** (`aab0af6`): the recipe rows step aside for EllesmereUI's profession restyle.
- **R9-TC4** (`0f01efb`): the TradeCraft or EllesmereUI chooser (`modules/ProfessionChooser.lua`,
  `modules/ProfessionChoice.lua`), with two live four-row previews.

The rest of the range was covered by the 2026-12-14 re-look, whose five rows are all done
(`docs/test-sim/2026-12-14/04_PLAN.md`'s ledger): TC-5 (badges in coins), TC-37 to TC-39 (the
recipe rows' hover and name color), MIN-TC and TC-M6REV (the minimize fold), and RV-TC (test mode
never draws the player's name, TEST-5). Those rows are carried, not re-derived. The inventory and the
standards check still cover the whole addon.

**Standard fetched:** `standards/STANDARDS.md` **v2.134.0 (2026-12-16)**. The sibling
`../WowAddonStandards` is clean at `4d318fe`, which equals `git ls-remote origin master`, so its
section files stand in for raw GitHub (the command's Step 0). They are read from the same commit:
preview-mode, options-ui, launcher, slash-commands, skinning, standalone-windows, frame-layering,
compat, clients, client-quirks, forever-quirks, events-frames-taint, localization, savedvariables,
library-stack, testing, automated-tests, documentation and anti-patterns.

**Client:** `roster_clients.py TradeCraft` prints `forever`. The matrix therefore has a Forever column
only (clients).

**Sim API:** not read. TradeCraft ships no simulator. `docs/scope.md:45` says "Test mode is the
preview; there is no Sim mode", and `git grep` finds no `LibKa0s-Sim-1.0` or `toggleSim` outside
`libs/`.

**Earlier answers read:** the newest release answer is `docs/automated-tests/20261210-234344/ANALYSIS.md`,
`## Preview and simulation data`, which reads **Refreshed**. The last deep re-look is
`docs/test-sim/2026-12-14/`. Its deferred rows are TS-6 (the tree and tooltip vendor price drawn as
plain text) and TS-7 (2026-12-09's TS-14). `docs/ARCHITECTURE.md`'s `## Documented deviations` has
no row on test mode, the fade or the chooser.

## 1.1 What the addon draws (focus rows)

### The AH mark (R8-TC1), `modules/Prices.lua:76-109`

`SourceText(kind, sub, itemID, opts)` words every surface. With `opts.sample` (test mode) it prices
gathered and vendor reagents from `NS.TestMode.BadgePrice` and reads neither Auctionator nor
ForeverDB.

- **Reagent badge:** gathered with a scan, `Gathered · <sub> · AH <coins>`; with no scan, no AH and no
  placeholder; a vendor badge never carries AH (`ReagentBadges.lua:233-249`). In test mode each badge
  leads with `TEST · ` and carries the sample price.
- **Item tooltip, line 1:** a gathered item the card can place reads `Gathered · <where> · AH <coins>`
  (`withAH`, `Tooltip.lua:74-77`, `firstLine` `:135-141`). In test mode the block is
  `NS.TestMode.TooltipLines` (`TestMode.lua:336`). Its gathered sample, Copper Ore, builds its own
  first line (`firstLine`, `:319-330`) **with no AH**.
- **Recipe card Cost rows:** the source word reads `AH` for an auction price, with a tooltip line
  naming Auctionator (`TreeCard.lua:123-125`, `:181`). Test mode's card (`CARD`, `TestMode.lua`)
  carries a Bronze Bar row with `source = "auction"`.

### The reagent card header (R8-TC2), `modules/TreeCard.lua:250-283`

- Line 1: `SourceText` in its kind's token. A crafted or unknown node shows its row note instead.
- Line 2: `held N · needed N`, each number in `tc.pipFull` or `tc.pipPartial`. A mat or Used in view
  shows `held N` alone.
- The header rises by the view's `paneRise`.
- In test mode (`view.static`), `reagentHead(…, true)` reads the sample node and prices with
  `{ sample = true }` (`:281`). The sample tree's Weak Flux is a vendor node with `price = 2`
  (`TestMode.lua:111`). Its row note reads `Vendor · 2c` (`dress`), and the Footer reads
  `To buy: 3 (6c)`. **The header reads `Vendor · 2s 50c`**, because `SourceText`'s sample branch
  takes `BadgePrice("vendor")` (250) and never the node's own price.

### Waypoints (R8-TC3), `core/WaypointSetup.lua`

- `W.Resolve` (`:67`) and `W.Provider` (`:85`) choose who shows a waypoint.
- `W:To` hands the waypoint to TomTom, to our arrow or to a chat line, and every set prints
  `Waypoint set: <title> (<zone>, x, y), shown by <provider>.`
- **Test mode:** `W:ShowSample` (`:230-233`) draws the library's sample only while the resolved
  provider is the arrow. With the default *TomTom* and no TomTom loaded, the provider resolves to the
  arrow, so the sample shows. With *Chat only*, or with TomTom loaded under *TomTom*, test mode shows
  no waypoint at all, by design.
- The reagent lists in test mode carry no source record (`TestMode.lua`, the LISTS comment), so
  nothing can be waypointed and no set line is printed in test mode.

### The fade (FF-2), `core/WidgetsSetup.lua`

Test mode's show of each surface goes through the fader: the Recipe tree (`RT.Show{quiet}`), the
shopping list (`SW.Show`), the tracker (`TR.Refresh`) and the mats bar (`paint`). When test mode
ends, the shopping list, the tracker and the bar fade out. The test-opened Recipe tree's quiet hide
lands at once (`NS.HideNow`, `RecipeTree.lua:475`), which is FF-2's recorded decision. The waypoint
arrow is the library's frame. The *Ready to craft* toast is the library's Toast and is not routed.

### The fold marker (FF-3), `modules/TreeChrome.lua:582-616`

The shopping list's and the floating Recipe tree's `W.Fold` carry `spec.marker`
(`mode = test while NS.IsTestMode()`, the word `L["TEST"]`). The tracker (`BuildHud`) passes none and
keeps its HUD strip folded.

### The renamed buttons (R9-TC2)

- The tree's action bar reads *Add to tracker ×N* (`view.qty`) and *Add to shopping list*
  (`TreeView.lua:483-540`). It is disabled in test mode, because `rootAction` answers nil for a
  static view.
- The folded face is *Add to list* (`:743-748`).
- The badges' button reads *Add to shopping list* (`ReagentBadges.lua:318`).
- The empty shopping list's sentence (`ShoppingWindow.lua:505`).

### The recipe row menu (R9-TC1), `modules/RecipeList.lua:1148-1190`

This adds entries to the game's own menu on the game's own list, for a learned recipe only.

### The EllesmereUI step-aside and the chooser (R9-TC3, R9-TC4)

- **The rows** step aside (no profit, the pip at `EUI_PIP_RIGHT`) or go bare under EllesmereUI. These
  are the client's own list rows.
- **The chooser** (`ProfessionChooser.lua`): a DIALOG window with a title band (`TreeChrome.BuildHud`,
  `:187`), an intro line, two cards and a footer line. Each card draws a **live four-row preview of
  sample recipes** (`SAMPLES`, `:36-45`) under an `Elixirs` header. TradeCraft's card paints them with
  the recipe list's own painter, and their profits (4520, 1830, -240 and 980 copper) are INVENTED.
  EllesmereUI's card imitates its row layout. The window carries **no marker** saying that the rows
  are samples.
- The chooser is shown with a bare `frame:Show()` and hidden with `frame:Hide()` (`:229`, `:241`),
  not through the fader. This is a side finding (`03_FIX_LIST.md`).
- It opens only with EllesmereUI's restyle available, on an unanswered profile, out of combat.

### States walked

- **Amount:** the tooltip sample's three items; the header for each sample node kind (gathered,
  vendor, crafted); the chooser's four rows.
- **Values:** a three-coin AH price (1g 23s 45c); a two-copper vendor price beside the badges'
  2s 50c; a negative sample profit (-240) on the chooser.
- **Mode:** test mode on and off with each provider; test mode's show and hide through the fade,
  with the duration at 0 and at its default; folded and expanded in test mode; the chooser shown
  with and without test mode on.
- **Client:** Forever only.
- **Combat:** test mode ends at `PLAYER_REGEN_DISABLED`. The chooser waits for the fight's end.

### Event-driven features in the focus

- A waypoint set and its chat line (`W:To`): live only.
- The TomTom handoff and its fallback: live only.
- The row menu's add: live only, on the client's list.
- The chooser's first-open question and the reload offer.
- The fade on every show and hide.

None has a scenario, because there is no simulator. The reasons are in `02_COVERAGE.md`.

## 1.2 The inventory of test and sim data

The command's two greps were run over tracked files outside `libs/`, `tests/_kit/` and `docs/`. The
2026-12-09 and 2026-12-14 inventories stand, and only what is new or bears on the focus is listed
here.

- **A. Test mode.**
  - **The switch:** one switch, `NS.ToggleTestMode` (`core/TradeCraft.lua:78-160`). It is reached
    from `/tc test`, the Master-controls row (`settings/General.lua:90-91`), the launcher
    (`core/LauncherSetup.lua:58`) and the skin picker (`core/SkinSetup.lua:248-251`). Combat start,
    *Reset all settings* and the stand-down end it.
  - **The data sets:** all in `modules/TestMode.lua`: `BAR`, `TREE` (`treeSample`), `CARD`, `LISTS`,
    `TRACKER`, `SHOP`, `BADGE_PRICE` and `TOOLTIP`. All are static literals and all are
    deterministic. None is stored.
  - **Since 2.0.0-release**, `BADGE_PRICE` also prices the reagent header (R8-TC2) and the badge's AH
    text (R8-TC1), through `SourceText`'s `sample`. `TOOLTIP`'s gathered entry was not touched by
    R8-TC1.
  - `/tc test` takes no state word.
- **B. Unlock preview.** None.
- **C. Simulator.** None (`docs/scope.md:45`).
- **D. One-shot previews.**
  - The *Ready to craft* toast's preview (`modules/Tracker.lua:52-54`).
  - The skin picker's preview, which runs test mode.
  - **New:** the chooser's two card previews (`ProfessionChooser.lua:73-140`), drawn every time the
    chooser shows. They are built from `SAMPLES`, a literal in addon code, and are outside
    `TestMode.lua`.
- **E. Sample people.** None. The chooser's samples are recipes, not people. The NPC
  `Tharynn Bouden` is game content.
- **F. Suites.**
  - `tests/test_test_mode.lua:277-290` pins the reagent header's gathered line in test mode (AH and
    the sample price) and its held and needed line. No case reads a **vendor** node's header in test
    mode, and none reads the gathered **tooltip** sample's AH.
  - `tests/test_tooltip.lua` carries R8-TC1's live AH cases.
  - `tests/test_waypoint.lua:313` and `:353` run the arrow's sample under the default provider with no
    TomTom. **No case pins the sample's absence under *Chat only*, or under *TomTom* with TomTom
    loaded.**
  - `tests/test_fade.lua` has ten cases (`:62-248`). **None toggles test mode.**
  - `tests/test_minimize.lua` pins FF-3's fold marker.
  - `tests/test_profession_choice.lua:286` pins the chooser's two cards and four-row previews.
    **Nothing pins a marker on them.**
  - `tests/test_recipe_list.lua` carries R9-TC1's four menu cases and R9-TC3's three step-aside cases.
- **G. Smoke rows.**
  - TEST-1 to TEST-7 (`docs/smoke-tests.md:1020-1098`) are all marked passed. Three of them are now
    stale:
    - **TEST-3** still names "the arrow row" (retired by R8-TC3) and "With the arrow row off".
    - **TEST-7** expects `TEST · Gathered · <kind> ·` and 1g 23s 45c with no `AH`.
    - **TEST-1**'s Copper Ore tooltip line would change if TS-3 lands.
  - CARD-18 to CARD-20, BADGES-8, TOOLTIP-5, WAY-4 to WAY-6, TREE-35, ROWS-20 to ROWS-23, CHOOSE-1 to
    CHOOSE-8, PANEL-4 and FADE-1 to FADE-6 are the live rows for the focus. None of them runs test
    mode.
- **H. Docs.**
  - `README.md:115`, the test mode paragraph. It promises "a waypoint" unconditionally, and says
    nothing of AH or of the header.
  - `docs/data-flow.md:540-563`, the `## Test mode` paragraph. It shows the arrow's sample
    unconditionally, and its badge text has no AH.
  - `docs/module-map.md:42`, the `TestMode.lua` row.
  - `docs/testing.md`'s rows.
  - The smoke index rows TEST-1..7 and FADE-1..6.

## 1.4 The client split

Forever only, with no Retail column.

- **Currency.** The chooser's four sample items (13452, 9206, 13445 and 13453) are each the made item
  of a recipe in the vendored `libs/LibKa0s/RecipesForever.lua` (LibKa0s v1.135.0), so they exist on
  the client the TOC names. TS-2 and TS-3 add no id, because they reprice existing samples.
- **Invented ids.** The chooser hands real ids to `Compat.ItemName` and `ItemIcon`. No invented id
  reaches the client (preview-mode, the invented-id bullet).

## 1.5 Secret values and combat

- WoW Forever has no secret values (forever-quirks), so no column is needed.
- Test mode ends at `PLAYER_REGEN_DISABLED` and refuses in combat. When combat starts, every fade-out
  under way finishes at once (standalone-windows, *Fading in and out*). The fader's combat path is the
  library's, and `test_fade.lua` holds no combat case of TradeCraft's own. No routed TradeCraft frame
  is protected, so C4 does not bite.
- The chooser waits for `PLAYER_REGEN_ENABLED` (`test_profession_choice.lua:144`, CHOOSE-5).

## 1.7 The baseline

Run on `feat/2026-12-16-pre-release` at `46b2629`, with the output in the scratchpad:

- `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua`: **893 passed, 0 failed, 1 skipped**
  (894).
- `ka0s-bounded luacheck .`: **0 warnings / 0 errors** in 133 files.
- `python3 tools/seeds/test_matcats.py`: OK.

The gate is green, so Phase 2 does not wait on it.
