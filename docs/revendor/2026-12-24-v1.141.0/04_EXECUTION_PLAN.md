# Execution plan

Nothing adopted, so no candidate commits. The one code change is the 3g blocker, carried in the
re-vendor commit (`PRR-LK: re-vendor LibKa0s v1.141.0`):

- `core/ForeverDBSetup.lua`: the library-absent stand-in gains `IsToy = function() return false end`,
  the Degradation answer (version-11.4.3.1-docs.md:1110, :1131). Proven by
  `tests/test_surface_parity.lua:79` (the stub carries the library's whole surface), which goes red
  without it.
- Gate: `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` (plain and `--jobs auto`),
  `ka0s-bounded luacheck .`, `python3 tools/seeds/test_matcats.py`, `lua tests/perf.lua`;
  `docs/test-cases.md` regenerated with `--list` and the README badge checked.
