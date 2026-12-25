# Summary: LibKa0s v1.141.0 -> v1.142.0

- **Tag:** v1.141.0 -> v1.142.0 (pushed tag, `fbbd6953`), base from the CLAUDE.md provenance line; kit
  revision 81 unchanged and byte-identical. Minors: Callout 8 -> 9, CalloutSettings 7 -> 8, Feed 5 -> 6,
  FeedModel 9 -> 10, FeedInput 3 -> 4, Toast 5 -> 6, WaypointArrow 5 -> 6, WaypointArrowSettings 3 -> 4.
  No cross-major skew. No span bundle. Step 0 ok.
- **Declarations:** `LibKa0s icons:` (23 names) and `LibKa0s forever: yes.` kept; TOC unchanged. The
  prune removed the 362 sound files (no sounds line) and the undeclared icons the copy brought back. No
  README credit change, no dead stub mirror, no Forever file pruned.
- **Blockers:** none.
- **Adopted:** nothing (payload-only round).
- **Deferred to the next settings coverage pass:** WaypointArrow `alpha` (Arrow opacity row), Toast
  `alpha`/`SetAlpha`, Toast `channel`. No issue filed.
- **Gate:** Forever only (roster Clients): `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 1017
  passed, 0 failed, 1 skipped (1018); `--jobs auto` the same (16 shards); `ka0s-bounded luacheck .` 0
  warnings / 0 errors in 140 files; `python3 tools/seeds/test_matcats.py` OK; `lua tests/perf.lua` exit 0.
  Test count unchanged (1017), so the README badge and `docs/test-cases.md` need no change.
