# 05 — Execution plan: Ka0s TradeCraft (2026-12-04)

The hand-off to the remediation pass (plan M9 Step 3, "Fix the deviations it reports"). Each step ends on the green gate: `KA0S_KIT_CLIENT=forever lua tests/run.lua` 0 failed, `luacheck .` 0/0 and `lizard -C 15 -w core modules settings defaults locales` clean, all through `ka0s-bounded`. After any scripted rewrite, convert files back to CRLF. One commit per step.

Tally carried from 02: **12 roots** (3 Medium, 9 Low) and **14 with dependents**. MUST failures: 7 roots, 9 with dependents.

## Sprint 1: player-facing (Medium)

- [ ] **S1.1 (TC-01):** add `- tools` to `.pkgmeta` `ignore:`. Re-run the packaging check; only `.git` should print.
- [ ] **S1.2 (TC-02):** test first (pin today's move result), then replace the up/down list with `ReorderList` (`settings/Pages.lua`), with the controller canceled at render start. Update `docs/schema.md:72` and `docs/settings-panel.md`, and add a smoke row for dragging a category.
- [ ] **S1.3 (TC-03, TC-03a):** switch `modules/MatsBar.lua` `showTip` to the body placement grouped on the bar, with a spy case on the kind. Add a BAR smoke row for tooltip placement.

## Sprint 2: window chrome (Low, MUST)

- [ ] **S2.1 (TC-06):** owner decision. Recommended: a register row waiving the lock on the Mats tree window (02's wording). Otherwise add a lock extra and its state.
- [ ] **S2.2 (TC-07):** move the Mats tree footer and the shopping window's bottom band onto `W.Footer`, add `Footer` to the Widgets stub, update the tests, and add smoke rows for both footers in the Ka0s Default and WoW Forever skins.

## Sprint 3: docs and suite hygiene (Low)

- [ ] **S3.1 (TC-05):** add `## Data addons` to `docs/performance.md`: sizes on disk, first-use load, memory unmeasured.
- [ ] **S3.2 (TC-09):** change "Appearance tab" to "Skin tab" in `README.md:36`, `docs/module-map.md:58`, `docs/settings-panel.md:30` and `docs/ARCHITECTURE.md:255`.
- [ ] **S3.3 (TC-10, TC-11):** in `DEPENDENCIES.md:49`, drop the line citation and align the Python floor with `tools/seeds/matcats.py:42`.
- [ ] **S3.4 (TC-12):** change the hub's verb count to 25 (`docs/ARCHITECTURE.md:85`, `:215`).
- [ ] **S3.5 (TC-08):** add a glyph-guard case over the display strings, and list it in `tests/run.lua` if it is a new suite.

## Sprint 4: release record (last)

- [ ] **S4.1 (TC-04, TC-04a):** once S1 to S3 have landed, run `/dev-copilot:wow-automated-tests` at a clean HEAD as the 0.1.0 release run (plan M9 Step 2). Check that the new `ANALYSIS.md` carries `## Preview and simulation data` with an answer and the reviewed files, that the manifest's `git.sha` equals HEAD, `blindFiles` = 0, `crashedFiles` = 0, and that complexity warnings are 0.

## Out of this plan

- The re-vendor from the LibKa0s tag (M10) changes the provenance line and re-runs the vendor gate. It is not an audit item.
- In-game smoke (owner) confirms TC-02, TC-03 and TC-07 on screen.
