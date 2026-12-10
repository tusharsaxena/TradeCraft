# Summary: LibKa0s v1.130.1 -> v1.131.0

- **Tag moved** v1.130.1 -> v1.131.0 (local tag, commit `503b26c7`), the base taken from the `CLAUDE.md` provenance
  line (agreeing with the last payload commit `3e59097`). Kit revision 74 -> 74. Four files moved a minor:
  TooltipBlock 2 -> 3, OptionsSkinPicker 12 -> 13, OptionsSkinPickerQueue 2 -> 3, Perf 17 -> 18. No file added or
  removed; no cross-major skew.
- **Span bundle:** none owed (v1.125.0 is the scaffold's first adoption). **Base correction:** none (Step 0 `ok`).
- **Reached the addon for free (class A):** the `(no bucket fired)` report line (PF-LK-01); the tooltip bucket observed
  at top level, where `core/PerfSetup.lua` declares it (PF-LK-02); the skin picker close default (PF-LK-04), which for
  TradeCraft confirms existing behavior: its get answers `DefaultSkin()`, so a new profile's close leaves WoW Forever
  worn on this Forever-only addon. Pinned by a new host test in `tests/test_skinsetup.lua`.
- **Contract blocker (3g):** none.
- **Icons:** `LibKa0s icons:` kept (21 Open Iconic names). The prune kept 23 icon files and removed 5,819, and removed
  all 362 sound files (no `LibKa0s sounds:` line). No provenance split.
- **README credits:** unchanged (Open Iconic only). README test badge 815 -> 816. **Dead stub mirrors:** none.
- **Refresh file:** none.
- **Adopted:** nothing beyond class A. **Declined:** `perfParent` (not applicable); unconsumed majors (settled). No
  GitHub issue filed (the run makes no GitHub writes).
- **Skipped or unreached:** none.
- **Gates** (`~/.claude/dev-copilot/bin/ka0s-bounded luacheck .`, then
  `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua`, Forever-pinned):
  - after the copy and prune, before the host test: 0/0 in 127 files; 815 passed, 0 failed, 1 skipped.
  - with the host test: 816 passed, 0 failed, 1 skipped (`test_vendor_sync` green against v1.131.0).
  - No tool was skipped.
- **Owed in-client:** on a fresh profile, close the first-run skin picker without choosing; WoW Forever stays worn.
  The next perf capture's tooltip bucket reads as observed at top level.
