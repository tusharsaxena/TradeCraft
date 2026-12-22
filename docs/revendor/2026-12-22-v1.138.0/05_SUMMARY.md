# Summary: LibKa0s v1.137.0 -> v1.138.0

- **Moved:** v1.137.0 -> v1.138.0 (local tag, commit `7ad5fbc1`). The base comes from the CLAUDE.md provenance line.
  Kit revision 78 -> 81. 29 files moved a minor and six Lua files are new, plus `LibKa0sForever.xml`; the table is in `01_DELTA.md`.
- **Span bundle:** none owed. **Base correction:** none (Step 0 `ok`).
- **Delivered on the copy (A):** #140 header title bounds, #143 font roles and mask recording, #154 stepped diagnostics,
  #160 kept tab bodies and the stepped first visit.
- **Contract blockers, fixed in the re-vendor commit:** the runners now read `Loader.libKa0sFiles()` (both aggregates).
  Degraded stubs gained: Options `KeepProbe`; ForeverDB `IndexReady`, `ItemSourceCounts`, `WithdrawLoad`; Recipes
  `IndexStep`, `IndexReady`, `StartIndexing`. Three byte ceilings were re-pinned after a bisect to ForeverDBLoad 2 and
  ForeverDB 10 (`shopAddFirst` 1700, `treeDetailsFold` 47900, `trackerRecheck11` 125400).
- **Forever opt-in:** `LibKa0s forever: yes.` written under the icons line. The Forever files are kept, and the TOC lists
  `libs\LibKa0s\LibKa0sForever.xml` right after `LibKa0s.xml`.
- **Icons:** the `LibKa0s icons:` line is unchanged (23 Open Iconic names). The prune removed the undeclared icons and
  the 362 Callout sound-pack files. No provenance split.
- **README credits:** unchanged (Open Iconic only). **Dead stub mirrors:** none.
- **Adopted in this run (later items, IR-R-TradeCraft):** icon crop, #141, #142, #155, #158, #161.
- **Declined:** none. **Deferred, out of scope:** #156, #157, #159, #162. No GitHub issue filed.
- **Gate after the re-vendor:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 934 passed, 0 failed, 1 skipped (935), and
  the same sharded (`--jobs auto`, 16 shards). `ka0s-bounded luacheck .` 0 warnings / 0 errors in 136 files.
  `python3 tools/seeds/test_matcats.py` OK. `lua tests/perf.lua` exit 0 (36 checks, 0 over).
