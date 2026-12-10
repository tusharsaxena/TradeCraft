# Candidates: LibKa0s v1.130.1 -> v1.131.0

Sources: `git -C ../LibKa0s log --oneline v1.130.1..v1.131.0` (seven commits, `01_DELTA.md`), the `CHANGELOG.md` block
*v1.131.0 — 2026-12-10* (lines 13-43 at the tag), and the API documents of the three majors that moved.

## Class A: reached the addon on the re-vendor alone

- **PF-LK-01, Perf 18** (`CHANGELOG.md` *An empty bucket table says so*; `docs/api/Perf/version-18.1.1.14-docs.md:25`):
  a capture where no TradeCraft bucket fired now reports `(no bucket fired)` under the table header instead of a bare
  header. Delivered with the copy.
- **PF-LK-02, TooltipBlock 3** (`CHANGELOG.md` *The tooltip block's bracket states where it ran*;
  `docs/api/TooltipBlock/version-3-docs.md:29-46`): TradeCraft's `tooltip` bucket (the finding A3 of its
  `docs/perf-analysis/20261210-122656/`) is now observed at top level, which is where it is declared
  (`core/PerfSetup.lua:72`). Delivered with the copy; no `perfParent` is owed because the fill runs inside none of
  TradeCraft's buckets.
- **PF-LK-04, OptionsSkinPicker 13 / OptionsSkinPickerQueue 3** (`CHANGELOG.md` *A skin picker closed with no choice
  leaves the client's default skin*): for TradeCraft, whose get already answers `DefaultSkin()` (`01_DELTA.md`, 3g),
  the close already left WoW Forever worn on this Forever-only addon; minor 13 confirms rather than changes it. Pinned
  by a new host test (`tests/test_skinsetup.lua`, *a new profile's picker closed with no choice leaves WoW Forever
  worn (PF-RV-TC)*).

## Class B: host change required

- **`perfParent` on the tooltip block** (`docs/api/TooltipBlock/version-3-docs.md:39`): a host whose block runs inside
  one of its own buckets passes it. TradeCraft's does not, so passing one would be wrong. Recorded as declined (not
  applicable), not offered.

## Class C: whole-module adoption

No major is new in this range. The unconsumed majors are unchanged since v1.130.1, so the earlier bundles' settled
declines stand (`2026-12-09-v1.130.0/03_DECISIONS.md`). Not re-offered.

**Candidates: none beyond the run's own delta.**
