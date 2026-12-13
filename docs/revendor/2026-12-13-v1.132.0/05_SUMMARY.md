# Summary: LibKa0s v1.131.1 -> v1.132.0

- **Tag:** v1.131.1 -> v1.132.0 (a local tag on commit `0c70eaf4`, pushed at the run's finalize). The base is the
  CLAUDE.md provenance line (3a), agreeing with the last payload commit `34b8935`. Minors moved: OptionsTabs 18 -> 19,
  OptionsComposeMaster 2 -> 3, WidgetsHeader 4 -> 5, WidgetsFramePick new at 1, SkinEUI 4 -> 5, Sim 8 -> 9,
  Perf 18 -> 19; kit revision 74 -> 75 (`real_name.lua` new). No skew after the whole-folder copy.
- **Step 0 and span:** this addon `ok`. v1.131.1 was vendored (`34b8935`) with no bundle, so the span bundle
  `docs/revendor/2026-12-13-v1.131.1-v1.131.1/` (one tag) is written beside this one.
- **Delivered on the copy (class A):** Perf 19's `client:` line and the Forever `who:` identity in every capture (smoke
  DIAG-4); OptionsComposeMaster 3 and SkinEUI 5 are inert here.
- **Contract blockers (3g):** none. Nothing to re-pin: the suites read `LibKa0s.xml`, and no suite pins a minor, the kit
  revision, the Lock frame sentence or a Perf context line.
- **Icons:** the `LibKa0s icons:` line kept (21 Open Iconic names); no provenance split. The prune kept 23 icon files and
  removed 5,819 from the copy, and removed all 362 sound files (no `LibKa0s sounds:` line); the committed tree under
  `libs/LibKa0s/media` is unchanged. The prune ran once before the post-copy diffs were taken; the diffs after it show
  only `Only in <scratch>/new/LibKa0s/media…` lines, and nothing else differs in content or bytes, so the whole tag
  landed. README credits unchanged; no README provenance line; no dead stub mirror.
- **Refresh files:** none.
- **Adopted:** B1, kit 75's real-name guard over test mode (`4347dc6`). Nothing in test mode draws the player (no
  `UnitName`, `UnitFullName`, `GetRealmName`, `GetNormalizedRealmName`, `CharacterKey` or `RealmKey` read anywhere in
  the addon's own code, and the canned set has no player row), so there is no label to swap for `Sim.SampleYouAs`; the
  guarded case keeps it that way (checked red against a planted `UnitName("player")`; smoke TEST-5).
- **LibKa0s#135 rows:** S-2 done (`e19079a`: Use class color beside both Mats bar swatches through `NS.FollowColor`;
  smoke BAR-30); G-31-follow-up and SD-1 done (the commit after it: three tabs renamed, three citations corrected, four
  dead exports deleted; smoke PANEL-3). See `03_DECISIONS.md`.
- **Declined:** B3, the minimize mark and `W.Fold` (not now: no window here has a minimized state); C1, LibKa0s-Sim-1.0
  (settled). No issue filed: the run makes no GitHub writes.
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`;
  `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`; `python3 tools/seeds/test_matcats.py`):
  after the copy, luacheck 0/0 in 127 files and 823 passed, 0 failed, 1 skipped; after the real-name case, 824 passed;
  after S-2, 826 passed; after G-31-follow-up and SD-1, 826 passed, 0 failed, 1 skipped, the count `docs/test-cases.md`
  states. test_matcats OK at each. No file outside `libs/`, `tests/_kit/` and the frozen stores is over the 1500-line
  cap.
