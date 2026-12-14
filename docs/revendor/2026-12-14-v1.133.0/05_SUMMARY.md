# Summary: LibKa0s v1.132.0 -> v1.133.0

- **Tag:** v1.132.0 -> v1.133.0 (a local tag on commit `07813e50`, pushed at the run's finalize). The base is the
  CLAUDE.md provenance line (3a), agreeing with the last payload commit `bcc0841`. Minors moved: DebugLogWindow 5 -> 6;
  kit revision 75 unchanged. No skew after the whole-folder copy.
- **Step 0 and span:** `ok`; no span bundle owed.
- **Delivered on the copy (class A):** the debug console's minimize mark and fold (LK-139, D9).
- **Contract blockers (3g):** none. Nothing to re-pin: no suite here pins the console's offsets, order, width or minor.
- **Icons:** `expand` and `minimise` added to the `LibKa0s icons:` line (23 icons kept under `media/icons`, two of them
  new; the prune removed the rest of the catalog and all 362 sound files); no provenance split. README credits
  unchanged (both Open Iconic). `tests/prose_waivers.lua` new, waiving `minimis` in `CLAUDE.md` only.
- **Refresh files:** none.
- **Adopted here:** nothing beyond the copy; the rollout's MIN-TC commits follow on the same branch.
- **Gates:** after the copy, luacheck 0/0 in 128 files; 831 passed, 0 failed, 1 skipped (Forever profile); test_matcats
  OK. No file outside `libs/`, `tests/_kit/` and the frozen stores is over the 1500-line cap.
