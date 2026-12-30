# CLAUDE.md — Ka0s TradeCraft

**Ka0s WoW addon.** Adheres to the **Ka0s WoW Addon Standard** —
https://github.com/tusharsaxena/WowAddonStandards

## Standards compliance (read first)

This repo is built to the **Ka0s WoW Addon Standard** (URL above). All development here — features,
refactors, doc changes — MUST conform to it. The standard is the source of truth for layout, TOC
shape, the Ace substrate, schema-driven settings, slash/prefix conventions, locales, Compat,
tests/lint, and doc structure.

**If a change would deviate from the standard, STOP and flag the deviation explicitly.** Do not
silently deviate and do not silently "fix" to match. Surface it and let the user decide which of
two things it is:

1. **An accepted deviation** — this addon intentionally differs; record it as a row in
   `docs/ARCHITECTURE.md` -> `## Documented deviations`, shaped
   `| Rule | What differs | Why | Decided | Re-check trigger |`, where Rule is the `filename-§N`
   reference. That register is the single home: a deviation not in it is not ratified.
2. **A change to the standard itself** — the standard's definition should evolve; the update
   belongs upstream in the WowAddonStandards repo, after which this addon conforms to the new rule.

When in doubt, treat standard conformance as a hard requirement and ask.

Start here, then read the docs:

- **`docs/ARCHITECTURE.md`** — module map, settings schema, message bus, slash surface, event
  wiring, documented deviations, with pointers to `docs/taint.md` (taint notes) and
  `docs/known-limitations.md`. What this addon actually is.
- **`docs/testing.md`** — how to verify: the headless harness, lint, and the green commit gate.
- Topic detail in `docs/` as needed (`scope.md`, `module-map.md`, `schema.md`, `settings-panel.md`,
  `data-flow.md`, `common-tasks.md`, `debug.md`, `forever-quirks.md`, `forever-probes.md`,
  `smoke-tests.md`, …),
  registered in `docs/ARCHITECTURE.md` -> `## Documentation map`.
- **`DEPENDENCIES.md`** — the toolchain contract: what to install to build, run, test or release.
- The design spec and the implementation plan: `docs/superpowers/specs/` and `docs/superpowers/plans/`.

**WoW Forever only** (roster Clients `Forever`, clients-§9): TradeCraft augments WoW Forever's
Professions window and reads LibKa0s-ForeverDB-1.0 and LibKa0s-Recipes-1.0, whose data exists only
on WoW Forever. The suite runs under the Forever kit profile only, pinned in-repo by
`tests/client_pin.lua`, so a bare run is Forever too. Green gate before every commit:
`KA0S_KIT_CLIENT=forever lua tests/run.lua` (0 failed; clients-§6), the same run sharded with
`--jobs auto` (every suite stands on its own; `docs/testing.md`),
`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (0/0) and `python3 tools/seeds/test_matcats.py`
(the category seed's gate; `docs/testing.md`). The kit bounds the suite on load;
`luacheck` loads no kit, so it runs through the bounded runner (testing-§15). Never edit `libs/` or
`tests/_kit/` (vendored; re-vendor instead). Never auto-stage/commit/push and never bump the version
without an explicit instruction.

Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.151.0 (MIT).
LibKa0s icons: add, cart, chevron-down, chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, dash, expand, external-link, info, lock, minimise, move, people, person, reset, settings, task, transfer, unlock, volume-high.
LibKa0s forever: yes.
