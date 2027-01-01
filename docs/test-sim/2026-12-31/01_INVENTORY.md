# Test and sim mode re-look, 2026-12-31: inventory

Run by `/dev-copilot:wow-test-sim-mode-data release orchestrated` (dev-copilot 3.1.1) as the `sim` step of
`/dev-copilot:wow-pre-release`, on branch `feat/2026-12-30-pre-release`.

**Focus.** The last deep re-look is `docs/test-sim/2026-12-30/` (frozen; TS-1 and TS-2 landed at `b7f7dc4`, TS-3 went to
the owner and landed at `169ed17`). This file records what moved since `b7f7dc4`; everything older is as that bundle and
the four before it list it.

| Commit(s) | Change | Surface |
|---|---|---|
| `169ed17` | Vendor prices in coin icons; the shopping list's Price column 80 to 92 px, Item 12 px narrower | the tooltip, the Recipe tree, the shopping list |
| `44f0800` D-1 | Recipe tree scale, Shopping list scale, Tracker scale | three windows |
| `d542b6c` D-2 | Tracker opacity; Hide in combat | the tracker |
| `786bd8c` D-3 | Toast duration; the toast dragged to its place in test mode | the toast |
| `47823a2` D-4 | Show profit per craft; Color names by difficulty | the recipe list |
| `4458bfc` D-5 | Show source badges | the reagent badges |
| `d5013aa` D-6 | A switch for each of the item tooltip's two lines | the item tooltip |
| `dfc1147`, `a508637` | The Counts and names tab, new wording | the settings pages (no sample) |
| `db7508d` TC-30, `c3acfca` TC-32 | The chooser fades; the header's tooltips open above their icons | the chooser, the mats bar's header |
| `7fbd5e8` TC-28 | No EllesmereUI write while disabled | none drawn |
| `bb64fda` SB-TC-02 | New category name is a save box | the settings pages (no sample) |
| `2058da4` | Three trade goods join the category seed | the mats bar's data |
| `03adc49` to `c489570` | The debug log | none drawn |
| re-vendors | LibKa0s v1.151.0 and v1.151.1 | no preview surface adopted |

- **Standard:** v2.153.1 (2026-12-30), read from the sibling `WowAddonStandards` checkout, clean and at
  `git ls-remote origin master` (`2a41941`). `preview-mode` has not changed since the last bundle.
- **Sim major:** not consumed. `docs/scope.md`: no simulator; preview-mode, *The in-game simulator*, is a MAY.
- **Provenance:** `CLAUDE.md` names LibKa0s v1.151.1, above every binding tag preview-mode names.
- **Clients:** `forever` (`roster_clients.py TradeCraft`). One client column.
- **Deviations read:** `docs/ARCHITECTURE.md`, `## Documented deviations`; none covers a test-mode sample.

## 1.1 What the addon draws (the rows that changed)

| Row | Feature or state | Source |
|---|---|---|
| P1 | The shopping list's Price column at three coins, 12g 34s 56c | `modules/ShoppingWindow.lua` (`paintRow`), `core/Constants.lua` (`COL_PRICE`) |
| P2 | A shopping row *not sold here*, grayed, beside sold ones | `paintRow` |
| P3 | A vendor's price in coins: the tree's note and Footer, the tooltip | `Format.Coins` |
| P4 | The three window scales, 0.5 to 2 | `modules/TreeChrome.lua` (`ApplyScale`, `PlaceAt`) |
| P5 | Tracker opacity, 0.1 to 1 | `modules/Tracker.lua` (`opacity`) |
| P6 | The tracker hidden for a fight | `combatHides`, `OnTrackerCombat` |
| P7 | The toast's place, dragged | `modules/TrackerToast.lua` (`draggable`, `setPosition`) |
| P8 | The toast's duration, its countdown | `duration` |
| P9 | A recipe row with no profit, or with the game's own name color | `modules/RecipeList.lua` (`readParts`) |
| P10 | No source badges | `modules/ReagentBadges.lua` (`paint`) |
| P11 | The item tooltip with one line, the other, or none | `modules/Tooltip.lua` (`TT.Lines`), `TMODE.TooltipLines` |
| P12 | The chooser's fade | `modules/ProfessionChooser.lua` |
| P13 | A header icon's tooltip above it | `modules/MatsBarHeader.lua` |

**Event-driven features new since the last bundle:** P6, the two combat edges. There is no simulator to give it a step.

## 1.2 Inventory of test and sim data (groups A to H)

Unchanged since `docs/test-sim/2026-12-30/01_INVENTORY.md` except:

- **A. Test mode.** `TMODE.TooltipLines` takes the two line switches. The tree sample's note, Footer line and tooltip lines
  write coins. The toast preview is sticky (`Toast:Preview`), so it stays up to be dragged. `TMODE.ShopRows` was **one**
  row, Weak Flux at 6c (P1, P2: TS-1).
- **B. Unlock preview.** None. **C. Simulator.** None. **D. One-shot previews.** The chooser's rows, unchanged.
- **E. Sample people.** None.
- **F. Suites.** `tests/test_test_mode.lua`, `tests/test_shopping_window.lua` (the sample window),
  `tests/test_tracker_toast.lua` (the drag), `tests/test_window_scale.lua`, `tests/test_tracker.lua` (P5, P6),
  `tests/test_tooltip.lua` (P11), `tests/test_reagent_badges.lua` (P10).
- **G. Smoke rows.** TEST-12 and TEST-13 are unsigned; so are the settings review's (TREE-38, SHOP-20, TRACK-14 to
  TRACK-17, ROWS-24, BADGES-11, TOOLTIP-8), SHOP-19, FADE-11 and BAR-55.
- **H. Docs.** `docs/data-flow.md` `## Test mode`, `docs/module-map.md` (`TestMode.lua`), `docs/testing.md`, the
  README's test mode paragraph.

## 1.4 The client split and currency

Forever only; `## Interface: 16001`. No sample changed its game content before TS-1. TS-1's items are in the category seed
generated from 1.60.1.71619 (`defaults/MatCategories_Forever.lua`: 14341 Rune Thread, 2320 Coarse Thread), and its recipes
in the vendored Forever recipe table (18405 Runecloth Bag takes one Rune Thread, 2158 Fine Leather Boots two Coarse
Thread); a suite case holds the pairing.

## 1.5 Secret values and combat

Forever has no secret values. Test mode ends when combat starts and refuses during it, unchanged, so P6 can never show in
it; the suite drives both edges and TRACK-16 checks it in game.

## 1.7 The baseline

At `c390d89`, through `ka0s-bounded`:

- `KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs 4`: **1155 passed, 0 failed, 1 skipped** (1156).
- `luacheck .`: **0 warnings / 0 errors** in 150 files.
- `python3 tools/seeds/test_matcats.py`: OK (11 tests).
