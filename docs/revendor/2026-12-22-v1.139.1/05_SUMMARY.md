# Summary: LibKa0s v1.139.0 -> v1.139.1

- **Tag:** v1.139.0 -> v1.139.1 (local tag, commit `b3686ebf`), base from the CLAUDE.md provenance line;
  kit revision 81 unchanged. One file moved: WidgetsSearchBox 1 -> 2. No cross-major skew, no span
  bundle, no base correction.
- **Declarations:** `LibKa0s icons:` (23 names) and `LibKa0s forever: yes.` kept. The prune kept the 23 declared icons (25 files), removed the 5817 undeclared icon files and the 362 sound files the copy brought back (no sounds line), and kept the Forever data files (forever yes), as at v1.139.0; nothing tracked moved but `WidgetsSearchBox.lua`. No README credit change, no dead stub mirror.
- **Delivered free (class A):** the search box's re-fire loop is gone (FU-LK-SBLOOP). TradeCraft draws no library search box, so the fix changes nothing on its screens; the copy keeps it on the tag the collection carries.
- **Blockers:** none (3g).
- **Adopted / declined:** none; no issue filed.
- **Gate:** Forever only (the roster's Clients): `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 951 passed, 0 failed, 1 skipped (952); `ka0s-bounded luacheck .` 0 warnings / 0 errors in 137 files; `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/perf.lua` exit 0 (37 budget checks, 0 over); the 1500-line cap holds (largest `modules/RecipeList.lua`, 1315).
