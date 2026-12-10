# Execution plan: LibKa0s v1.130.1 -> v1.131.0

Nothing adopted beyond class A (`03_DECISIONS.md`). One commit, `PF-RV-TC: re-vendor LibKa0s v1.131.0`, carries:

1. both payloads whole from the tag, then the prune (`tools/prune-icons.lua` at the tag);
2. the provenance roll in `CLAUDE.md` and the docs that name the vendored tag (`DEPENDENCIES.md`,
   `docs/module-map.md`, `docs/testing.md`, the `docs/ARCHITECTURE.md` deviation row's re-check note);
3. the host test pinning PF-LK-04 for this addon (`tests/test_skinsetup.lua`), with `docs/test-cases.md` and the README
   test badge moved 815 -> 816;
4. this bundle.

Gate: `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and
`~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` (0 failed; the suite is Forever-pinned by
`tests/client_pin.lua`), plus the 1500-line cap.
