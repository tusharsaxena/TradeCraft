# Summary: LibKa0s v1.135.0 -> v1.137.0

- **Moved:** v1.135.0 -> v1.137.0 (local tag, commit `3a37d229`), base from the CLAUDE.md provenance line; v1.136.0
  never vendored here, covered by the range. Kit revision 76 -> 78. 23 files moved a minor, seven files and one major
  (`LibKa0s-Stepper-1.0`) new; table in `01_DELTA.md`.
- **Span bundle:** none owed (v1.125.0 is the scaffold's base, settled). **Base correction:** none (Step 0 `ok`).
- **Delivered on the copy (A):** the `vendorInfo` limit from `vlim` (a stacked vendor without `vlim` now counts
  unlimited in `unlimitedVendor`), Skin 20's shown-only repaint, the stepped font preload and picker warm, the
  ForeverDB diagnostics load line.
- **Contract blockers, fixed in the re-vendor commit:** DebugLog stub + `CancelReport` and five timing members;
  Options stub + `ForgetTabs`, `ViewSwitch`; ForeverDB stub + 23 members (Degradation section,
  `docs/api/ForeverDB/version-8.2.1-docs.md:835`); `test_foreverdb_loads` wired in `tests/run.lua`;
  `tests/test_classify.lua` re-pinned to `vlim`'s stock (2, was the purchase stack 5); `tests/test_disabled.lua`
  bring-up fires `PLAYER_ENTERING_WORLD` on the library's ForeverDB load frame and idle frame.
- **Icons:** `LibKa0s icons:` kept unchanged (23 Open Iconic names); the prune removed the 362 undeclared Callout
  sound-pack files (no `LibKa0s sounds:` line means none) and no icon beyond the undeclared ones. No provenance split.
- **README credits:** unchanged (Open Iconic only, as before). **Dead stub mirrors:** none.
- **Adopted in this run (later items):** `PL-R-TradeCraft` (search box clear mark + debounce, ForeverDB scheduler,
  Stepper, LoadingState, OpenTimer/long frames/timing section, budget scenarios, VirtualList / kept tabs / idle
  preload where the audit lists them), `PL-TC-146`.
- **Declined:** none. **Deferred, out of scope for this run:** class C whole-module adoptions, the ForeverDB creature
  lookups. No GitHub issue filed.
- **Gate after the re-vendor:** `KA0S_KIT_CLIENT=forever lua tests/run.lua` 915 passed, 0 failed, 1 skipped (916),
  same sharded (`--jobs auto`, 16 shards); `ka0s-bounded luacheck .` 0 warnings / 0 errors in 135 files;
  `python3 tools/seeds/test_matcats.py` OK; `lua tests/perf.lua` exit 0.
