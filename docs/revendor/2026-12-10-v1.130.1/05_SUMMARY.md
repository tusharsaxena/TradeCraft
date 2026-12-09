# Summary: LibKa0s v1.130.0 -> v1.130.1

- **Tag moved** v1.130.0 -> v1.130.1, the base taken from the `CLAUDE.md` provenance line (agreeing with the last
  payload commit `6f464a8`). Kit revision 73 -> 74. **No file moved a minor**: all 113 Lua files in the tag's
  `LibKa0s.xml` carry their v1.130.0 constants (`01_DELTA.md`, 3c). No file added or removed; no cross-major skew.
- **Span bundle:** none owed (v1.125.0 is the scaffold's first adoption, as the v1.129.0 and v1.130.0 bundles ruled).
  **Base correction:** none (Step 0 `ok`).
- **Reached the addon for free (class A):** kit 74's perf-row predicate in `tests/_kit/run-automated-tests.sh`. For
  TradeCraft it is byte-identical in effect: its perf table is five columns.
- **Contract blocker (3g):** none.
- **Icons:** `LibKa0s icons:` kept (21 Open Iconic names). The prune kept 23 icon files and removed 5,819 (the rest of
  Open Iconic, Phosphor and Game-icons), and removed all 362 sound files (no `LibKa0s sounds:` line). After the prune
  the payload under `libs/LibKa0s/` is byte-identical to what it was before the copy. No provenance split.
- **README credits:** unchanged (Open Iconic only). **Dead stub mirrors:** none.
- **Refresh file:** none.
- **Adopted:** nothing. No new library surface in range.
- **Declined:** nothing; no issue owed.
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`, then
  `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`; the suite is Forever-pinned by
  `tests/client_pin.lua`, and a bare run gives the same figures):
  - re-vendor `3e59097`: 0/0 in 127 files; 812 passed, 0 failed, 1 skipped (count unchanged, `test_vendor_sync`
    green against v1.130.1).
  - bundle commit: 0/0; 812 passed.
  - No tool was skipped.
- **Owed in-client:** nothing new; no payload file the client loads changed.
