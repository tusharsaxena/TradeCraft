# Summary: LibKa0s v1.129.0 -> v1.130.0

- **Tag moved** v1.129.0 -> v1.130.0, the base taken from the `CLAUDE.md` provenance line (agreeing with the last
  payload commit `c628d44`). Kit revision 72 -> 73. Eleven files moved a minor: Callout 8, WaypointArrow 4,
  Options 41, OptionsWidgets 48, OptionsFlow 4, OptionsHeader 2, OptionsCompose 22, OptionsComposeMaster 2, Sim 8,
  SimPanel 13, SimPanelRender 6 (table in `01_DELTA.md`). No file added or removed; no cross-major skew.
- **Span bundle:** none owed (v1.125.0 is the scaffold's first adoption, as the v1.129.0 bundle ruled). **Base
  correction:** none (Step 0 `ok`).
- **Reached the addon for free (class A):** OptionsFlow 4's stray-row report (no stray row in the schema);
  OptionsComposeMaster 2's `default = false` on the Test mode row; kit 73's prose skip of `docs/test-sim/`,
  `docs/settings-rework/`, `docs/seed-research/`; kit 73's `Kit.expose` secret members.
- **Contract blocker (3g):** Options 41's new `O.RefuseInCombat` turned the Options stub's surface-parity case red
  (v1.129.0 document: no such member; v1.130.0 `version-41...-docs.md:40-46`). Resolved in the re-vendor commit
  `6f464a8` by listing it as never reached; `b2a49fd` (G-26) then made it reached and put it in the stub.
- **Icons:** `LibKa0s icons:` kept (21 Open Iconic names). The prune kept 23 icon files and removed 5,819 (the rest
  of Open Iconic, Phosphor and Game-icons), and removed all 362 sound files (no `LibKa0s sounds:` line). No
  provenance split.
- **README credits:** unchanged (Open Iconic only, still the only set shipped). **Dead stub mirrors:** none.
- **Refresh file:** none.
- **Adopted:**
  - G-26, Mats bar Defaults confirms first through `O.RefuseInCombat`: `b2a49fd`.
  - G-11, the Test mode row's `row.default` patch dropped: `cf60e27`.
  - G-23, the `docs/test-sim/` prose waiver deleted, the Documentation map in documentation-§3's order: `da54d6e`.
  - G-20, the waypoint arrow's `sampleStrip` replaces the host strip: `904cd13`.
  - G-22, the runner stops threading the kit's secret members: `2d8add4`.
- **Declined** (recorded in `03_DECISIONS.md`; no GitHub issue, this run makes no GitHub writes, and none is worth
  a side-findings row): `needs` (no composed group), `O.PageHeader{ layout }` (no page band),
  `O.Section{ parent }` (no hand-built heading in an editor), all *never*, not applicable; Callout and Sim, settled
  whole-module declines.
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`, then
  `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`; the suite is Forever-pinned):
  - re-vendor `6f464a8`: 0/0 in 128 files; 812 passed, 0 failed, 1 skipped (kit 73 adds one prose self-test).
  - bundle `fdddf4a`: 0/0; 812 passed.
  - G-26 `b2a49fd`: 0/0; 813 passed (one new case).
  - G-11 `cf60e27`: 0/0; 814 passed (one new case).
  - G-23 `da54d6e`: 0/0 in 127 files; 811 passed (three kit prose cases register only while a repository narrows
    the gate).
  - G-20 `904cd13`: 0/0; 812 passed (one new case).
  - G-22 `2d8add4`: 0/0; 812 passed.
  - The README badge and `docs/test-cases.md` were regenerated at each move. No tool was skipped.
- **Owed in-client:** smoke BAR-29 (the Mats bar Defaults popup) and TEST-3 (the arrow's single band, now the
  library's); each page opened once after the re-vendor, as the OptionsFlow 4 report asks.
