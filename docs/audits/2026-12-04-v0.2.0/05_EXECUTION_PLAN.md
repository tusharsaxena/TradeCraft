# 05 — Execution plan: Ka0s TradeCraft v0.2.0 RC (2026-12-04)

The hand-off to the remediation pass, before the v0.2.0 merge and tag. Each step ends on the green gate: `KA0S_KIT_CLIENT=forever lua tests/run.lua` with 0 failed and `luacheck .` at 0/0, both through `ka0s-bounded`. Keep CRLF on edited files. One commit per step.

Tally carried from 02: **4 roots** (High 0, Medium 0, Low 4, Info 0) and **5 with dependents**. MUST failures: 4 roots, 5 with dependents. **Nothing blocks the release on player impact.** S3 is the pre-tag step.

## Sprint 1: code (Low, MUST)

- [ ] **S1.1 (TC-15):** in `modules/MatsBarSlot.lua:237`, change `+ 2` to `+ LAYERS.LEVEL.CONTENT` (or a named rung added to `core/Constants.lua:55`). Add a static no-literal-level case with a planted falsification line. Gate green.

## Sprint 2: hub docs (Low, MUST)

- [ ] **S2.1 (TC-14, TC-14a, TC-13):** create `docs/taint.md` (with the GameTooltip `__ka0sTip` note from the deleted register row) and `docs/known-limitations.md`. Leave a pointer under each hub heading, delete the register row at `docs/ARCHITECTURE.md:334`, and flip the two Conditional map rows to *Present* with the measured line counts. Re-run the map coverage diff: no orphans, no dangling rows.

## Sprint 3: release record (last, before the tag)

- [ ] **S3.1 (TC-04):** with `../LibKa0s` present and the tree clean at the final HEAD, produce the four-suite release record for 0.2.0. Check the manifest: `git.sha` = HEAD, all four suites pass, 0 CCN warnings, `blindFiles` 0, `crashedFiles` 0. Check that `ANALYSIS.md` carries `## Preview and simulation data` with the owner-confirmed answer. Commit the record. Leave `20261204-203759/` untouched.
- [ ] **S3.2 (owner):** run the in-game smoke rows in `docs/smoke-tests.md` → `## Pending sign-off` on WoW Forever, then tag `v0.2.0` on the S3.1 HEAD.

## Out of this plan (Info in 02)

- Optionally extend `tests/test_disabled.lua` step 11 to open the Mats tree and a flyout before the disable (a SHOULD-strength suggestion; not a finding).
- `tests/test_matsbar.lua` split before 1300 lines, per its band disposition.
