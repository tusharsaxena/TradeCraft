# Execution plan

Nothing adopted, so no candidate commits. One commit (`PRR2-LK: re-vendor LibKa0s v1.142.0`): both
payloads copied whole from the tag, the declared prunes run with the tag's `tools/prune-icons.lua`, the
CLAUDE.md provenance line rolled, this bundle. No blocker fix, no TOC change, no README credit change.

Gate: `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` (plain and `--jobs auto`),
`ka0s-bounded luacheck .`, `python3 tools/seeds/test_matcats.py`, `ka0s-bounded lua tests/perf.lua`.
