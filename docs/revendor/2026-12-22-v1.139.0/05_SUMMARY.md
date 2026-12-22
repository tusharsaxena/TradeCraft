# Summary: LibKa0s v1.138.0 -> v1.139.0

- **Moved:** v1.138.0 -> v1.139.0 (local tag, commit `d4f23162`). The base comes from the CLAUDE.md provenance line.
  Kit revision 81 -> 81. Eight files moved a minor and `ExportChat.lua` is new; the table is in `01_DELTA.md`.
- **Span bundle:** none owed (v1.125.0 is the scaffold's tag, the v1.127.0 bundle's base). **Base correction:** none (Step 0 `ok`).
- **Delivered on the copy (A):** FU-LK-TIPFONT (tooltip role fonts survive EllesmereUI's `OnShow` re-font), FU-LK-VB,
  the ReorderPool review fixes.
- **Contract blocker, fixed in the re-vendor commit:** the degraded Options stub gained `KeepOwn` and `KeepDefer`
  (`Kit.assertSurfaceParity` was red after the copy).
- **Forever opt-in:** `LibKa0s forever: yes.` kept; the TOC's `LibKa0sForever.xml` line kept.
- **Icons:** the `LibKa0s icons:` line is unchanged (23 Open Iconic names). The prune removed the 362 Callout sound-pack
  files and the undeclared icons; no provenance split.
- **README credits:** unchanged (Open Iconic only). **Dead stub mirrors:** none.
- **Adopted:** none. **Declined:** none. **Deferred, out of scope:** FU-LK-POOL, FU-LK-KEEP, FU-LK-163. No GitHub issue filed.
- **Gate after the re-vendor:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 951 passed, 0 failed, 1 skipped (952);
  before the stub fix 950 passed, 1 failed (the Options parity case). `ka0s-bounded luacheck .` 0 warnings / 0 errors in
  137 files. `lua tests/perf.lua` exit 0 (37 checks, 0 over). `python3 tools/seeds/test_matcats.py` OK. Largest own file
  1315 lines. `docs/test-cases.md` regenerated unchanged (951), README test badge unchanged.
