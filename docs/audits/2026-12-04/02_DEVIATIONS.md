# 02 — Deviations: Ka0s TradeCraft (2026-12-04, standard v2.126.0)

Prefix `TC-`. Grades are by **impact** (AUDIT.md step 5), not by rule strength. Where a rule is a MUST, the entry says so even when the grade is Low.

## Tally

- **Headline (roots only):** **12**, of which High 0, Medium 3 and Low 9.
- **Total including dependents:** **14**. Dependents: TC-03a (Low) and TC-04a (Low).
- **MUST failures:** **7 roots** (TC-01, TC-02, TC-03, TC-04, TC-05, TC-06, TC-07), and **9 including dependents** (TC-03a and TC-04a are MUSTs as well). The rest are SHOULDs or doc-accuracy gaps.
- **Recorded deviations (register rows):** none. The register is empty and no ratified row was needed to clear anything below.

## Roots

| ID | Section violated | Grade | Rule | Description | Fix direction |
|---|---|---|---|---|---|
| TC-01 | packaging | **Medium** | MUST | `tools/` exists (`tools/seeds/matcats.py`, `test_matcats.py`, `matcats_rulings.json`), but `.pkgmeta`'s `ignore:` has no `- tools` line, so the packaged AddOn would ship the Python generator, its tests and its rulings to players. | Add `  - tools   # the seed generator (layout-§1); dev-only` to `.pkgmeta`. |
| TC-02 | options-ui-§18, anti-pattern #75 | **Medium** | MUST | The Mats bar page's category order (`bar.order`, a stored array) is set with paired **Move up / Move down** buttons (`settings/Pages.lua:92-112`). The code comment says the library has no reorder row (`:133-134`), but `LibKa0s-Widgets-1.0`'s `ReorderList` ships in the vendored payload (`libs/LibKa0s/WidgetsReorder.lua`). | Draw the order through `ReorderList`. Keep `NS.MatsBar.MoveCategory`, or replace it with a whole-order write through the seam. Update `docs/schema.md:72` and `docs/settings-panel.md`. |
| TC-03 | standalone-windows (*Tooltip placement*), anti-pattern #119 | **Medium** | MUST | Mats bar item-slot tooltips (a HUD display's **body** element) are placed with the **chrome** rule, attached above the hovered slot (`modules/MatsBar.lua:193`, `:199` `Tip.ShowLines(self, …, "chrome", …)`). They cover the neighboring slots the player compares, where the body rule places them beside the whole display. | Pass the body kind with the bar frame as the group (`PlaceBeside`'s group = the whole display). Flyout slots get the same fix. |
| TC-04 | automated-tests-§4 / §3 (release record) | Low | MUST | The only automated-test bundle (`20261204-043257`) is labeled `"release": "0.1.0"` but measured `3095787`, the M1 scaffold, which is **46 commits** behind HEAD `0aca65a`. Its figures (161 cases, 655 funcs) describe a tree that is gone (today: 435 cases, 1925 funcs). It is anti-pattern #51 if read as the 0.1.0 release record. | Run `/dev-copilot:wow-automated-tests` (plan M9 Step 2) at a clean HEAD as the 0.1.0 release run. The frozen bundle stays as it is. |
| TC-05 | clients-§11 | Low | MUST | `docs/performance.md` says when ForeverDB and ForeverDB_Full load (`:92-95`) but records neither's **size on disk**, nor that the memory each adds is **unmeasured** until a capture. clients-§11 makes the record cover Full as well as the base addon. | Add a *Data addons* paragraph: ForeverDB is about 12 MB on disk and ForeverDB_Full is many times that (measure from the install), both loaded on first use and never at login, with their memory unmeasured (open-evolutions). |
| TC-06 | standalone-windows (*Which marks a window owes*), anti-pattern #120 | Low | MUST | The Mats tree window is the roster's *Show window* primary window, but its header carries only settings · close (`modules/TreeWindow.lua:67-75`, `HeaderButtons` with no lock extra). A primary window owes a lock mark, and there is no `## Documented deviations` row waiving it. | Either add a catalog `lock`/`unlock` extra wired to a window-lock seam, or (more likely: the window has no lock state) file a register row naming this bullet, the window, the missing lock, the reason, the owner's ruling date and a re-check trigger. The audit files the **missing row**. |
| TC-07 | standalone-windows (*The footer*), anti-pattern #118 | Low | MUST | Two windows draw a bottom band with a status line by hand instead of `LibKa0s-Widgets-1.0`'s `Footer` (vendored tag is past `v1.103.0`): the Mats tree's roll-up footer (`modules/TreeView.lua:375-397`, `F.rollup`, at the host's `TREE.FOOT_H`) and the shopping window's total and buttons (`modules/ShoppingWindow.lua:266-273`). *Plausible:* each band could be read as an action row, but both carry a status line, so the footer rule binds. | Build both with `W.Footer` (status line plus action slot), read `FOOTER.HEIGHT` for the body's bottom inset, and drop the host heights. |
| TC-08 | localization-§7 | Low | SHOULD | The suite builds display strings with `·`, `×`, `•` and `—` (all inside the safe set today, so there is no MUST finding), but no suite calls the kit's glyph guard (`Kit.assertDisplayGlyphs` / `assertGlyphSafe` / `scanDisplayGlyphs`; `grep -rln -i glyph tests/*.lua` is empty). A future stray would go unnoticed. | Add a case that runs `Kit.scanGlyphSource` / `assertDisplayGlyphs` over the tooltip, footer, bar and badge strings the suites already build. |
| TC-09 | documentation-§1 (README accuracy), skinning-§3 | Low | — | The library labels the skin tab **`Skin`** (its key stays `Appearance`), but the player-facing README says "the Appearance tab of the General settings page" (`README.md:36`), and `docs/module-map.md:58`, `docs/settings-panel.md:30` and `docs/ARCHITECTURE.md:255` repeat "Appearance". | Say "the Skin tab" in all four places (the key `Appearance` may be mentioned once as the key). |
| TC-10 | documentation-§6 | Low | SHOULD | A live doc carries a present-tense in-repo `path:line` citation: `DEPENDENCIES.md:49` → `tools/seeds/matcats.py:45-58`. One hit (see 03 for the sweep and its scope). | Cite the symbol instead (`matcats.py`'s import block) or pin it `TradeCraft@<sha>:tools/seeds/matcats.py:45-58`. |
| TC-11 | documentation-§7 | Low | — | The toolchain contract disagrees with the tool: `DEPENDENCIES.md:49` says python3 **3.7 or later**, while `tools/seeds/matcats.py:42` says **Python 3.8+**. | Settle on one floor (3.8 if any 3.8 API is used, otherwise make the docstring say 3.7) and state it in both places. |
| TC-12 | documentation-§6 (inventories), documentation-§3 | Low | — | The hub says "24 verbs" (`docs/ARCHITECTURE.md:85`) and its Tier 2 row says "24 as measured on 2026-12-04" (`:215`), but `NS.COMMANDS` holds **25** (`settings/Slash.lua:32-69`; `docs/slash-dispatch.md` lists all 25). | Re-derive the count (25), or drop the number from `:85` and keep only the dated one in the trigger row. |

## Dependents

| ID | Derived from | Section | Grade | Description |
|---|---|---|---|---|
| TC-03a | TC-03 | standalone-windows (*Tooltip placement*: "the `docs/smoke-tests.md` line the section requires; its absence is a finding") | Low | `docs/smoke-tests.md` has no row checking where a mats bar slot or flyout tooltip opens (BAR-1..12 cover hover content only; TREE-4 covers title-bar marks). It closes with TC-03's fix: add a BAR row "point at a slot → tooltip opens beside the bar, not over the next slot". |
| TC-04a | TC-04 | preview-mode (*Kept current at every release*) | Low | The newest release-labeled bundle's `ANALYSIS.md` has no `## Preview and simulation data` section (headings: Headline, Suites, What moved, Complexity watch list, Actions). The addon has a test mode, so the section and one of the four answers are owed. It closes with TC-04's re-run, whose `ANALYSIS.md` must carry the section. |

## Checked and not filed (Info)

- **LibKa0s pre-release vendor (`v1.125.0 + 46b24638`).** By design until M10, and the payload diffs clean against `46b24638`. The provenance line's suffix is temporary and goes away at the re-vendor from the tag.
- **`midnight-quirks.md`, `message-bus.md`, `known-limitations.md`, `taint.md` marked Not applicable.** Each trigger was re-measured and none has fired.
- **`## Screenshots` placeholder.** Allowed while the addon is unpublished. It becomes a MUST before the first CurseForge publish (documentation-§1 item 4, plan M9 Step 1).
- **Tracker and shopping window classification** (hub note under Documented deviations): the tracker is a HUD display and the shopping window a companion. Both readings fit the standard, so no row is needed.
- **`lock` / `unlock` verbs** exist and write `locked` through the seam. This is a MAY with no finding.
- **Tooltip placement on the recipe-list chip and reagent badges.** Both are the addon's own controls on Blizzard's Professions frame, not on a window or HUD display of the addon's, and use the chrome rule. They are outside *What it binds* and not filed.
- **Sound subset.** No `LibKa0s sounds:` line means none, and none ship, which is compliant.
