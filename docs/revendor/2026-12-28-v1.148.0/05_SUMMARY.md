# Summary: LibKa0s v1.145.0 -> v1.148.0

- **Base:** v1.145.0, from the provenance line. Per-file minors are in `01_DELTA.md`. Test kit 82 -> 83.
- **For free:** composed rows say their default at the hover; the recipe and vendor indexes are shared with other addons.
- **Blockers:** none. The ForeverDB and Recipes stubs gained seven members.
- **Declarations:** icons and forever lines kept (`forever: yes`, so `LibKa0sForever.xml` stays on the TOC). The sound
  files are pruned. No TOC line and no README credit changed.
- **Adopted:** Tool window scale (`general.toolScale`), in the re-vendor's own commit.
- **Later items:** TC-144 (source rows, mining veins, chance text and the stub answers). Nothing declined, so no issue was
  filed.
- **Owed in game:** FADE-8 and FADE-9, not run yet.
- **Gate:** `lua tests/run.lua` 1022 passed, 0 failed, 1 skipped (WoW Forever only); the same with `--jobs`. `luacheck`
  0/0. Complexity: none over CCN 15.
- **Offline perf:** `recipeIndexWarm`'s call ceiling 6 to 7: the index moved onto the library's shared store, one more
  client call a build.
