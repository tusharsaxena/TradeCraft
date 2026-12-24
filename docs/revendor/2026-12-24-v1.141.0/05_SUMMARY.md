# Summary: LibKa0s v1.140.1 -> v1.141.0

- **Tag:** v1.140.1 -> v1.141.0 (pushed tag, `10822a12`), base from the CLAUDE.md provenance line; kit
  revision 81 unchanged. Minors: ForeverDB 10 -> 11, ForeverDBSpots new at 1. No cross-major skew. No
  span bundle (v1.125.0 is the scaffold base, as ruled before). No base correction (Step 0 ok).
- **Declarations:** `LibKa0s icons:` (23 names) and `LibKa0s forever: yes.` kept; TOC already lists
  `LibKa0sForever.xml` after `LibKa0s.xml`. The prune removed the 362 sound files (no sounds line) and
  the undeclared icons the copy brought back. No README credit change, no dead stub mirror, no Forever
  file pruned.
- **Delivered free (class A):** `WorldToMap`/`Spots` now load from `ForeverDBSpots.lua`, unchanged.
- **Blocker (3g):** CHANGELOG v1.141.0 *What a consumer owes* and the ForeverDB docs' *Moving to
  version 11.4.3.1*: the host's ForeverDB stub must carry `IsToy`. Fixed in the re-vendor commit
  (`core/ForeverDBSetup.lua`, `IsToy` -> false); `tests/test_surface_parity.lua` holds it.
- **Adopted:** nothing.
- **Declined (to be filed by the lead):** `ForeverDB.IsToy` as a feature, never / severity low.
- **Unreached:** none.
- **Gate (re-vendor commit):** Forever only (roster Clients): `KA0S_KIT_CLIENT=forever ka0s-bounded lua
  tests/run.lua` 1017 passed, 0 failed, 1 skipped (1018); `--jobs auto` the same (16 shards);
  `ka0s-bounded luacheck .` 0 warnings / 0 errors in 140 files; `python3 tools/seeds/test_matcats.py`
  OK; `lua tests/perf.lua` exit 0. `docs/test-cases.md` regenerated with no change (1017) and the
  README badge (1017/1017) in step.
