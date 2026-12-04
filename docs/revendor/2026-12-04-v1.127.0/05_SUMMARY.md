# Summary: LibKa0s v1.125.0 -> v1.127.0

- **Moved:** from v1.125.0 + 46b24638 (the base, read from the CLAUDE.md provenance line; the bytes were commit
  46b24638's) to the tag v1.127.0 (annotated, on `3f9fccde`; master merge `30c8aeb4`; pushed). Two minors moved
  against the vendored bytes: Feed 4 -> 5 and WidgetsHeader 3 -> 4 (both from v1.126.0). `DebugLogDiagnostics.lua`
  changed one comment. No file was added or removed. The kit stays at revision 70.
- **Copied:** both payloads, whole, from `git archive v1.127.0 LibKa0s testkit tools`. Before the prune, the content
  diff and the byte diff were empty for both payloads. The tag's `tools/prune-icons.lua` then cut `media/icons/` back
  to the declaration (kept 16 files of 5,842, the same 16 as before) and removed the 362 sound files, because the addon
  has no `LibKa0s sounds:` line. After the prune, the only differences from the extract are the undeclared icons and
  `media/sounds/callout`.
- **Provenance:** `CLAUDE.md:47` now reads `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.127.0 (MIT).`,
  with the pre-release wording gone. The `LibKa0s icons:` line is kept unchanged (14 names, Open Iconic). No README
  credit changed. The pre-release notes in `DEPENDENCIES.md`, `docs/ARCHITECTURE.md` (Known limitations),
  `docs/module-map.md` and `docs/testing.md` now name v1.127.0 or are gone.
- **`tests/test_vendor_sync.lua`:** back to the kit default, `VendorSync.register(_G.TC_TEST, {})`.
- **What reached the addon for free (class A):** the release of ForeverDB 5 and Recipes 1.1.1 as tagged bytes.
- **Blockers:** none (3g, 3j). **Span bundle:** none (no store before this bundle). **Base correction:** none.
- **Adopted:** nothing. **Declined:** nothing. No adoption this run; candidates deferred (WidgetsHeader `SetTint`,
  Feed as a module), unreached, and no issue filed.
- **Gate:** `ka0s-bounded luacheck .` 0 warnings / 0 errors in 90 files.
  `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua` 450 passed, 0 failed, 1 skipped (451 total), including
  the three `test_vendor_sync` cases. `ka0s-bounded python3 -m pytest -q tools/seeds` 11 passed. `docs/test-cases.md`
  matches `lua tests/run.lua --list`, and the README badge (450/450) stands.
