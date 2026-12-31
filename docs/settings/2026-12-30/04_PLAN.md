Status: building
Lenses: coverage, layout, words

# 04 Plan: Ka0s TradeCraft settings (2026-12-30)

## Rulings

The owner answered every decision "yes, as recommended" on 2026-12-31. The answers are kept in
`docs/pre-release-checklist/attempt.json`, under the ids below.

| Decision | Question id | Ruling | Date |
|---|---|---|---|
| D-1 | `SETTINGS:gap:modules/TreeChrome.lua:window-scale` | build, as recommended | 2026-12-31 |
| D-2 | `SETTINGS:gap:modules/Tracker.lua:opacity-and-combat` | build, as recommended | 2026-12-31 |
| D-3 | `SETTINGS:gap:modules/TrackerToast.lua:duration-and-place` | build, as recommended | 2026-12-31 |
| D-4 | `SETTINGS:gap:modules/RecipeList.lua:row-parts` | build, as recommended | 2026-12-31 |
| D-5 | `SETTINGS:gap:modules/ReagentBadges.lua:badges` | build, as recommended | 2026-12-31 |
| D-6 | `SETTINGS:gap:modules/Tooltip.lua:lines` | build, as recommended | 2026-12-31 |
| D-7 | `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` | fixed, as recommended | 2026-12-31 |
| D-8 | `SETTINGS:move:bar/Look` | move, as recommended | 2026-12-31 |
| D-9 | `SETTINGS:words:all/page-names` | fix, as recommended | 2026-12-31 |
| D-10 | `SETTINGS:words:all/defaults` | fix, as recommended | 2026-12-31 |
| D-11 | `SETTINGS:words:general/Master controls` | fix, as recommended | 2026-12-31 |
| D-12 | `SETTINGS:words:tree/Recipe tree` | fix, as recommended | 2026-12-31 |
| D-13 | `SETTINGS:words:bar/Layout` | fix, as recommended | 2026-12-31 |
| D-14 | `SETTINGS:words:bar/Look` | fix, as recommended | 2026-12-31 |

## Final layout

Worked out from the rulings, before any code. Every decision was ruled as recommended, so the target panel of
`03_PROPOSAL.md` stands whole and no condition or fallback applies. No stored path moves.

| Page > tab | Section | Rows before | Rows after |
|---|---|---|---|
| Recipe List > Recipe list | Recipe rows | 4, unheaded | 6 (Show profit per craft and Color names by difficulty, after Show mats pips) |
| Recipe List > Recipe list | Reagents | none | 1 (Show source badges) |
| Recipe Tree > Recipe tree | Window | 4 | 5 (Recipe tree scale, last) |
| Recipe Tree > Recipe tree | What it shows, Sources | 2 and 2 | 2 and 2 |
| Mats Bar > Look | Backdrop and border, Flyout, Slots | 10, 10 and 17 | 10, 10 and 11, with a note for Flyout under the grid |
| Mats Bar > Counts and names (new, after Look) | none, at the top | none | 2 (Show counts, Gray a 0 held only elsewhere) |
| Mats Bar > Counts and names | Bags count, Account total | 13 and 12, on Look | 12 and 12 |
| Mats Bar > Counts and names | Category names | 5, in Slots | 5 |
| Tooltips > General | none | 2 | 4 (Show where it comes from and Show recipes that use it, before Hold Shift for detail) |
| Shopping and Tracker > Shopping and tracker | Shopping list | 1 | 2 (Shopping list scale) |
| Shopping and Tracker > Shopping and tracker | Tracker | 2 | 6 (Say when a tracked craft is ready, Toast duration (seconds), Lock the tracker, Hide in combat, Tracker scale, Tracker opacity) |

Every tab not named keeps its rows, its sections and their order. No section passes 12 rows and no tab 6 sections
(options-ui-§34).

## Claude's calls

Settled here because each follows a written rule and no player would choose differently:

- The default line is stamped with `defaultAfter`, so the library works it out and it follows a changed default.
- The new number and name rows on the Counts and names tab keep their stored paths.
- Tracker opacity stops at 10%.
- No scale is offered for the toast, since its duration and place cover what a player would reach for.
- The wording decisions, D-9 to D-14, land in one commit: they share the locale file, the Needs line and one suite. The
  ledger still closes them one by one.

## Ledger

In build order. One item is one commit, each with the gate green. *Commit* gives the start of the commit's subject.

| Item | Decision | Findings | Ruling | Files | Test | Smoke row | Status | Commit |
|---|---|---|---|---|---|---|---|---|
| SET-07 | D-8 | SL-1, SL-2, SL-3 | move | `settings/PageMatsBar.lua` | `test_matsbar` | BAR-56, BAR-18 | done | `SETTINGS:move:bar/Look` |
| SET-01 | D-1 | SC-1 | build | `modules/TreeChrome.lua`, `RecipeTree.lua`, `ShoppingWindow.lua`, `Tracker.lua`, `settings/Pages.lua` | `test_window_scale` | TREE-38, SHOP-20, TRACK-14 | done | `SETTINGS:gap:modules/TreeChrome.lua:window-scale` |
| SET-02 | D-2 | SC-2 | build | `modules/Tracker.lua`, `settings/Pages.lua` | `test_tracker` | TRACK-15, TRACK-16 | done | `SETTINGS:gap:modules/Tracker.lua:opacity-and-combat` |
| SET-03 | D-3 | SC-3 | build | `modules/TrackerToast.lua`, `settings/Pages.lua` | `test_tracker_toast` | TRACK-17, TEST-13 | done | `SETTINGS:gap:modules/TrackerToast.lua:duration-and-place` |
| SET-04 | D-4 | SC-4 | build | `modules/RecipeList.lua`, `settings/Pages.lua` | `test_recipe_list` | ROWS-24 | done | `SETTINGS:gap:modules/RecipeList.lua:row-parts` |
| SET-05 | D-5 | SC-5 | build | `modules/ReagentBadges.lua`, `settings/Pages.lua` | `test_reagent_badges` | BADGES-11 | done | `SETTINGS:gap:modules/ReagentBadges.lua:badges` |
| SET-06 | D-6 | SC-6 | build | `modules/Tooltip.lua`, `settings/Pages.lua` | `test_tooltip` | TOOLTIP-8 | done | `SETTINGS:gap:modules/Tooltip.lua:lines` |
| SET-11 | D-7 | SC-7 | fixed | `docs/settings-panel.md` | none, documentation only | none | done | `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` |
| SET-10 | D-9 | SR-1 | fix | `settings/`, `modules/MatsBar.lua`, `modules/MatsBarItems.lua`, the locale file | `test_settings_words` | PANEL-6 | done | `SETTINGS:words:all` |
| SET-09 | D-10 | SR-2 | fix | `settings/` | `test_settings_words` | PANEL-6 | done | `SETTINGS:words:all` |
| SET-10 | D-11 | SR-3 | fix | `settings/General.lua` | `test_settings_words` | PANEL-6 | done | `SETTINGS:words:all` |
| SET-08 | D-12 | SR-4 | fix | `settings/Pages.lua` | `test_settings_words` | PANEL-6 | done | `SETTINGS:words:all` |
| SET-08 | D-13 | SR-5 | fix | `settings/PageMatsBar.lua` | `test_settings_words` | PANEL-6 | done | `SETTINGS:words:all` |
| SET-08 | D-14 | SR-6 | fix | `settings/PageMatsBar.lua` | `test_settings_words` | PANEL-6 | done | `SETTINGS:words:all` |
