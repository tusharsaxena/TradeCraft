# Test and sim mode re-look, 2026-12-30: inventory

Run by `/dev-copilot:wow-test-sim-mode-data release orchestrated` (dev-copilot 3.1.0) as the `sim` step of
`/dev-copilot:wow-pre-release`, on branch `feat/2026-12-30-pre-release`.

**Focus.** The last deep re-look is `docs/test-sim/2026-12-26/` (frozen; TS-1 to TS-3 landed, TS-4 and TS-5 deferred).
The last release answer is `docs/automated-tests/20261226-113229/ANALYSIS.md` (*Refreshed*, citing it). This file
records what moved since the release commit `c4787cd` (2.2.0); everything older is as those bundles and the three
before them list it.

| Commit(s) | Change | Surface |
|---|---|---|
| `b8f60ba` MH-01, `158ce47` MH-02 | A header over the mats bar: `Mats` and a Character / Account switch, drawn as two icons | the mats bar |
| `b803bac` TB-01, `2629173` TB-02 | Taught by: who teaches a recipe not learned yet, or where its pattern comes from; `Not learned` in the card's sub-line. The sample card gained three trainers | the recipe card |
| `bec2f23` REV-FIX | A flyout opening up clears the header; a pattern's vendors, drops and quests tidied | the flyout, the recipe card |
| `9558494` TC-144 | Source rows, mining veins and the chance text from LibKa0s; objects sharing a name are one row | the reagent card, the tooltip, the badges |
| `aa78b7a`, `79c7044` | General > Window: Tool window scale | the library's own windows |
| re-vendors | LibKa0s v1.143.0 to v1.150.0 | no preview surface adopted |

- **Standard:** v2.153.1 (2026-12-30), read from the sibling `WowAddonStandards` checkout, clean and at
  `git ls-remote origin master` (`2a41941`). `preview-mode` changed since the last bundle's v2.142.0 only in *Kept
  current at every release*: who runs this re-look and when (v2.150.0, v2.151.0). No display rule moved.
- **Sim major:** not consumed. `docs/scope.md`: no simulator; preview-mode, *The in-game simulator*, is a MAY.
- **Provenance:** `CLAUDE.md` names LibKa0s v1.150.0, above every binding tag preview-mode names.
- **Clients:** `forever` (`roster_clients.py TradeCraft`). One client column.
- **Deviations read:** `docs/ARCHITECTURE.md`, `## Documented deviations`; none covers a test-mode sample.

## 1.1 What the addon draws (the rows that changed)

| Row | Feature or state | Source |
|---|---|---|
| N1 | The header strip over the slots, in both layouts | `modules/MatsBarHeader.lua`, `modules/MatsBar.lua` (`lay`) |
| N2 | The switch: Account lit, Character lit, a pick changing the counts | `MH.State`, `MH.Pick` |
| N3 | A bar too narrow for `Mats`: the two icons alone | `modules/MatsBarHeader.lua` (`fit`) |
| N4 | Show header off | `MH.Height` |
| N5 | Account disabled with no data addon, its tooltip naming the two addons | `tipBody`, `light` |
| N6 | An empty bar held up for its switch | `MH.Holds` |
| N7 | A flyout opening up from the top row clears the header | `modules/MatsBarBar.lua` (`headerGap`) |
| N8 | Taught by, a trainer: name, zone, `+N more`, the tooltip, `Not learned` in the sub-line | `modules/TreeCard.lua` (`taughtLines`, `taughtTip`, `recipeHead`) |
| N9 | Taught by, a pattern: its best vendor, drop or quest | same |
| N10 | Taught by, none recorded, and before ForeverDB loads | `taughtNote` |
| N11 | A learned recipe's card: no Taught by, no `Not learned` | `RecipeTaught.Get` answering nil |
| N12 | Used in: `Known` with a count, or `Not learned` with `-` | `modules/TreeCardList.lua` (`usedCells`, `usedLines`) |
| N13 | A zone change naming the nearest teacher from there | `OnTaughtZoneChanged` |
| N14 | A source row's chance in the library's words | `core/Format.lua` (`Percent`) |
| N15 | Objects sharing a name merged into one row; a node's skill by the object's id | `modules/Classify.lua` (`addRows`), `modules/RecipeCard.lua` (`detail`) |
| N16 | Tool window scale | `settings/General.lua` |

**Event-driven features new since 2.2.0:** the switch relighting as a data addon comes or goes (N5), Taught by going
when the recipe is learned (N11) and following the zone (N13). There is no simulator to give any of them a step.

## 1.2 Inventory of test and sim data (groups A to H)

Unchanged since `docs/test-sim/2026-12-26/01_INVENTORY.md` except:

- **A. Test mode.** The switch and its handler are unchanged. In `modules/TestMode.lua`, all static constants:
  - `TRAINERS` and `taughtSample()`: three of the game's engineering trainers, with their zones by uiMapID and the
    skill 105. No row carries a source, so a click sets no waypoint.
  - `LISTS`: the reagent cards' Used in rows. Two of them (Bronze Bar 2841, Weak Flux 2880) name the sample recipe
    itself, Bronze Tube 3938, with `known = true` and a count of 0. The recipe card has said `Not learned` for that
    same recipe since TB-02 (N12, TS-1).
  - The header has no sample of its own: it draws over the sample bar, and in test mode `MH.State` follows
    `bar.account` alone, with no data addon needed.
- **B. Unlock preview.** None (test mode is explicit). **C. Simulator.** None. **D. One-shot previews.** Unchanged.
- **E. Sample people.** None. The three trainers are game content, not sample characters.
- **F. Suites.** `tests/test_test_mode.lua` (the sample card's trainers, read from no live source),
  `tests/test_matsbar_header.lua` (test mode's switch flips the sample with no data addon),
  `tests/test_recipe_card_taught.lua` (N8 to N13 on live fixtures).
- **G. Smoke rows.** TEST-11 (the header and Taught by in test mode), BAR-48 to BAR-53, CARD-23 to CARD-27, all signed
  off 2026-12-30.
- **H. Docs.** `docs/data-flow.md` `## Test mode`, `docs/module-map.md` (`TestMode.lua`), `docs/testing.md`, the
  README's test mode paragraph.

## 1.4 The client split and currency

Forever only; `## Interface: 16001`. The sample's new game content was checked against ForeverDB as installed in the
Forever client (2026-12-30): recipe 3938 needs Engineering 105 and lists the creatures 5518 (Lilliam Sparkspindle),
5174 (Springspindle Fizzlegear) and 8736 (Buzzek Bracketswing) among its trainers. The six trade goods new in
1.60.1.71619 (`docs/seed-research/2026-12-30-forever-matcats/`) are in no sample and change none.

## 1.5 Secret values and combat

Forever has no secret values. Test mode ends when combat starts and refuses during it, unchanged. The switch in combat
with a flyout open is a suite case and BAR-53.

## 1.7 The baseline

At `fd02e89`, through `ka0s-bounded`:

- `KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs auto`: **1085 passed, 0 failed, 1 skipped** (1086).
- `luacheck .`: **0 warnings / 0 errors** in 145 files.
- `python3 tools/seeds/test_matcats.py`: OK (11 tests).
