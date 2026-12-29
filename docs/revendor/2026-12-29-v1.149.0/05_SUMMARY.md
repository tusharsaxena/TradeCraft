# Summary: LibKa0s v1.148.0 -> v1.149.0

- **Base:** v1.148.0, from the provenance line. Per-file minors are in `01_DELTA.md`. Test kit 83, unchanged.
- **For free:** same-named nodes and chests carry one chance over all their opens (LibKa0s#177).
- **Blockers:** none.
- **Declarations:** icons and forever lines kept.
- **Adopted:** the scale tooltip names four windows and Master scale (LibKa0s#179); `GatherNode` is asked with the
  object id, so ForeverDB's kind and skill come first (LibKa0s#176).
- **Declined:** nothing.
- **Owed in game:** FADE-10 and CARD-22, not run yet.
- **Gate:** `lua tests/run.lua --jobs 3` 1034 passed, 0 failed, 1 skipped on WoW Forever, the one client. `luacheck` 0/0. The
  category seed: 11 passed. Offline perf: no ceiling moved.
