# 02 — Deviations: Ka0s TradeCraft v0.2.0 RC (2026-12-04, standard v2.126.0)

Prefix `TC-`, carried from `docs/audits/2026-12-04/`. Each row is graded by **impact**, not by rule strength (AUDIT.md step 5). Where the rule is a MUST, the row names it even when the grade is Low.

## Tally

- **Headline (roots only):** **4**. High 0, Medium 0, Low 4, Info 0.
- **Total including dependents:** **5**. The one dependent is TC-14a (Low).
- **MUST failures:** **4 roots** (TC-04, TC-13, TC-14, TC-15), and **5 including dependents** (TC-14a is a MUST too).
- **Recorded deviations (register rows):** three rows: frame-layering-§1 docked strata, the GameTooltip placement record, and the library-stack-§7 `__tip` write. None of them was needed to clear a finding below. TC-13 is about one of those rows.
- **Release-blocking:** **none on player impact.** No High and no Medium finding, and every v0.1.0 finding a player could reach is closed. TC-04 is a release-process item to do **before the tag**: re-run the release record at the final HEAD, so the manifest the gate reads names the tree being tagged.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-04 | automated-tests-§6, automated-tests-§3 (*The release gate*) | Low | MUST | **Recurs** (it was closed for v0.1.0 by `20261204-104810` / `20261204-120620`). The v0.2.0 release record `20261204-203759` is labeled `"release": "0.2.0"` and was committed in the bump commit `688364b`, but it measured `9181b09`, the commit **before** the bump. Two later commits changed what ships: `0792145` changed the README and docs, and `500702d` changed `core/Constants.lua` (`C.ICONS_PENDING = {}`), added three icon TGAs and edited `CLAUDE.md`'s icon line and three tests. HEAD `500702d` is 5 commits past the record. No release run has measured the tree that would be tagged. This audit's re-runs at HEAD give the same lint, tests and complexity figures, so the record's numbers still hold, but its sha does not name HEAD, and `perf` was not re-run. | As the last step before the tag, after TC-13 to TC-15 land: produce a fresh four-suite release record at the final HEAD (`/dev-copilot:wow-automated-tests`, or the bump command's record step) with `git.sha` = HEAD, a clean tree, all four suites passing, 0 CCN warnings, `blindFiles` 0 and `crashedFiles` 0. Carry the `## Preview and simulation data` answer forward once the owner confirms it. Never edit `20261204-203759/`. |
| TC-13 | documentation-§3 (*`## Documented deviations`*, row shape) | Low | MUST | One register row's **Rule** cell names no rule of the standard: `\| Taint (the plan's Global Constraints: no field is ever written onto a Blizzard frame) \| …` (`docs/ARCHITECTURE.md:334`). documentation-§3 requires Rule to be a `filename-§N` reference, "not a paraphrase". The constraint is the plan's own. No standard rule forbids a library writing its private record onto GameTooltip (events-frames-taint-§10 / #131 is about calling a Blizzard handler that writes Blizzard state). So the row either records a departure from nothing, or cites the wrong rule. | Move the content to `## Taint Notes` (part of TC-14's `taint.md` spill), where it already appears as prose at `:173-181`, and delete the row. If the owner reads it as a real standard deviation, rewrite the Rule cell as the exact `filename-§N` it departs from. |
| TC-14 | documentation-§3 (spill rule: "A mandated section that exceeds roughly 60 lines MUST spill") | Low | MUST | v0.2.0 grew two hub sections past the threshold without spilling them: **Taint Notes** is 71 lines (`docs/ARCHITECTURE.md:129-199`; 37 at the v0.1.0 audit) and **Known Limitations** is 77 lines (`:200-276`; 55 at the v0.1.0 audit). Each one's canonical Tier 2 doc (`taint.md`, `known-limitations.md`) does not exist. | Move both bodies to `docs/taint.md` and `docs/known-limitations.md`, leave a pointer paragraph under each hub heading, and flip the two map rows (TC-14a) to *Present*. |
| TC-15 | frame-layering-§3 (*Level bands*), frame-layering-§5 (*One layers table*) | Low | MUST | One frame level is a bare literal, not a named band: the mats bar slot's text overlay, `overlay:SetFrameLevel((tonumber(b:GetFrameLevel()) or 0) + 2)` (`modules/MatsBarSlot.lua:237`, added in v0.2.0's M7). frame-layering-§3 spells every level `base:GetFrameLevel() + LAYERS.LEVEL.<NAME>`, and §5 declares the offsets once in `core/Constants.lua`. The value equals `LAYERS.LEVEL.CONTENT` (`core/Constants.lua:55`) but does not read it, so a re-tuned band would leave this overlay behind. It is the only literal level among the `SetFrameLevel` calls in `core/ modules/ settings/`. It is relative, so there is no absolute-level failure and nothing a user can see today. | `+ LAYERS.LEVEL.CONTENT` (or a named rung such as `SLOT_TEXT`, added to `LEVEL` in `core/Constants.lua` between CONTENT and OVERLAY, if "above the edge holder at +1" is the meaning). Add a static test, or extend an existing one, so no `SetFrameLevel(… + <digit>)` appears outside the table. |

## Dependents

| ID | Derived from | Section | Grade | Rule | Description |
|---|---|---|---|---|---|
| TC-14a | TC-14 | documentation-§3 (*Documentation map*, Tier 2 trigger rows) | Low | MUST | The map's Conditional table answers both triggers *Not applicable* with a reason that is now false: `` `known-limitations.md` \| Not applicable \| Known Limitations is under 60 lines `` (`:303`) and `` `taint.md` \| Not applicable \| Taint Notes is under 60 lines `` (`:304`). It closes with TC-14's spill. It does not graduate: it is the same single cause and the same grade, and no user can reach it separately. |

## Closed since the v0.1.0 audit (evidence in 03)

| ID | Closed by | How |
|---|---|---|
| TC-01 | `24995fb` | `.pkgmeta` ignores `tools` (`.pkgmeta`, the `- tools` line) |
| TC-02 | `8d4757b` | Category order is `ReorderList` (`settings/Pages.lua:149`), `MB.MoveCategoryTo` |
| TC-03, TC-03a | `7d8529e`, later M7 | Body placement grouped on the display (`modules/Tooltip.lua:428-432`, `modules/TreeRows.lua:288`, `modules/ShoppingWindow.lua:152`). Smoke row BAR-13 (`docs/smoke-tests.md:230-232`) |
| TC-04a | `688364b` | Release `ANALYSIS.md` carries `## Preview and simulation data` (`:64`) with the answer *Refreshed* |
| TC-05 | `24995fb` | `docs/performance.md` `## Data addons` (`:83-92`) |
| TC-06 | `1843016`, v0.2.0 M2/M4 | Recipe tree and Mats tree carry a lock mark (`tests/test_tree_chrome.lua:63`, `tests/test_mats_tree.lua:65`) |
| TC-07 | `e334071`, `364c1d6` | Library `Footer` (`core/WidgetsSetup.lua:35`). No host footer height remains |
| TC-08 | `0064012` | Glyph guard (`tests/test_locale.lua:154-163`) |
| TC-09 | `24995fb` | "Skin tab" (`README.md:36`). No "Appearance tab" left in the README or `docs/*.md` |
| TC-10, TC-11 | `24995fb` | `DEPENDENCIES.md:53` cites the import block and the 3.7 floor, matching `tools/seeds/matcats.py:42` |
| TC-12 | `24995fb` | Hub says 25 verbs (`docs/ARCHITECTURE.md:109`, `:295`) and `NS.COMMANDS` has 25 |

## Checked and not filed (Info)

- **Release-record preview answer not asked of the owner.** `ANALYSIS.md:66` records *Refreshed* "by this run's own re-look; not asked of the owner", pending the owner's confirmation before merge. preview-mode only requires the section and one answer, so this is not a finding. The owner should confirm it, and TC-04's re-run carries it forward.
- **In-game smoke pending.** `docs/smoke-tests.md` → `## Pending sign-off` lists every v0.1.0 and v0.2.0 row, including the WoW Forever API assumptions (`OpenRecipe`, `SetItemByID`, `GET_ITEM_INFO_RECEIVED`, Auctionator). The record is honest, and the owner runs it before the merge.
- **`tests/test_matsbar.lua` at 1103 lines** (layout-§1 band). It is dispositioned in `RESULTS.md`'s band table with a split trigger (1300). This is its first release run carrying the disposition, so anti-pattern #53 does not apply.
- **`tests/test_disabled.lua` step 11** brings up the docked Recipe tree, the bar, the shopping window and the tracker, but not the Mats tree or an open flyout. Both stand down in their own suites (`tests/test_mats_tree.lua:191`, `tests/test_matsbar.lua:995`), and the ten mandated steps do not require every window open at baseline. A SHOULD-strength suggestion: open both in step 11 so the flyout's `GLOBAL_MOUSE_DOWN` is in `R_on`.
- **Register rows frame-layering-§1 (docked strata) and library-stack-§7 (`btn.__tip`).** Both are well formed, cite a real `filename-§N`, and have a re-check trigger. Accepted.
- **`modules/MatsBarSlot.lua:36` `Interface\\Buttons\\WHITE8X8`** is a solid fill whose colors and border style come from the skin (`bar.bg`, `bar.border`, `S.BarBorder`). This is not a skinning bypass.
- **Glyphs `‹` `›`** (`locales/enUS.lua:397-398`) are inside the kit guard's generated safe set (`tests/_kit/glyphs.lua:125`, `0x2039-0x203A`). `›` is in localization-§7's printed list. `‹` is not printed there yet, but the section names the guard as the authority.
- **README 0.1.0 history row** says "The Mats tree" for what v0.2.0 renamed the Recipe tree. Version History records what that version called it, so this is left as written.
- **`lock` / `unlock` verbs** are a MAY, and present. Not filed.
