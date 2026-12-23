# Summary: LibKa0s v1.140.0 -> v1.140.1

- **Tag:** v1.140.0 -> v1.140.1 (local tag, commit `7f201247`), base from the CLAUDE.md provenance line;
  kit revision 81 unchanged. One file moved: Stepper 2 -> 3. No cross-major skew, no span bundle, no
  base correction.
- **Declarations:** `LibKa0s icons:` (23 names) and `LibKa0s forever: yes.` kept. The prune removed the
  sound files and undeclared icons the copy brought back, as at v1.140.0. No README credit change, no
  dead stub mirror.
- **Delivered free (class A):** the load-time notice is the end line alone, `Indexing done: ...`.
- **Blockers:** none (3g). No suite pinned Stepper 2.
- **Docs:** the Announce setting's tooltip now says it prints one line when indexing is done;
  `docs/settings-panel.md` and smoke row PERF-10 follow (Result left blank for the owner).
- **Adopted:** nothing; deferred: none needed. No issue filed.
- **Gate (re-vendor commit):** Forever only (the roster's Clients): `KA0S_KIT_CLIENT=forever ka0s-bounded
  lua tests/run.lua` 959 passed, 0 failed, 1 skipped (960); `ka0s-bounded luacheck .` 0 warnings /
  0 errors in 139 files; `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/perf.lua` exit 0.
  `docs/test-cases.md` and the README badge (959/959) unchanged and in step.
