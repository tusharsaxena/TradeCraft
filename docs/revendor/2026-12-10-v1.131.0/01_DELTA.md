Delta: LibKa0s v1.130.1 -> v1.131.0

The payload is the LibKa0s tag `v1.131.0` (on commit `503b26c7`), a **local** tag cut on the library's run branch
`feat/2026-12-10-perf-findings` and not yet on origin; it is pushed only at the run's finalize, with the owner's
go-ahead. Taken with `git -C ../LibKa0s archive v1.131.0 LibKa0s testkit tools | tar -x -C <scratch>/new`, never the
working tree, and never fetched. This is TradeCraft's re-vendor in the 2026-12-10 perf findings remediation (item
PF-RV-TC, Ka0sAddonsCommonTasks `docs/2026-12-10-PERF_FINDINGS_REMEDIATION/`). No owner is present; the run's brief
stands in for the interview (see `03_DECISIONS.md`). Written before the commit; the delta reads below were taken
before the copy.

## Step 0 (this addon)

Run for TradeCraft alone (the run is fenced to this repo):

```
TradeCraft  2026-12-10-v1.130.1  base v1.130.0  vendored-before v1.130.0@3e59097  ok
```

No correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 50: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.1 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `3e59097`, whose `CLAUDE.md` names v1.130.1. The two agree.
- `git -C ../LibKa0s archive v1.130.1 LibKa0s testkit` extracted and compared: `diff -rq` against `libs/LibKa0s`
  prints only the undeclared icons and sounds under `media/` (`Only in <scratch>/old/LibKa0s/media…`); against
  `tests/_kit` it prints nothing. The payload is v1.130.1's.

The base is **v1.130.1**. `git -C ../LibKa0s log --oneline v1.130.1..v1.131.0`:

```
1eb4f011 PF-LK-03: v1.131.0's release record (bundle 20261210-150428, ANALYSIS, RESULTS row, release-notes line)
034cfdcb PF-LK-03: v1.131.0
7b1687f1 PF-LK-02: review fix, say plainly that the perfParent default is a claim a host must correct
889da520 PF-LK-04: review fix, a skin picker closed in combat settles the default only after combat
75db4188 PF-LK-04: a skin picker closed with no choice leaves the client's default skin
075790de PF-LK-02: TooltipBlock Guard passes perf.Note a parent so placement is observed
247cee3e PF-LK-01: Perf report says (no bucket fired) for an empty bucket table
```

`git -C ../LibKa0s diff --stat v1.130.1 v1.131.0 -- LibKa0s testkit tools` ends
`4 files changed, 113 insertions(+), 38 deletions(-)`: `OptionsSkinPicker.lua`, `OptionsSkinPickerQueue.lua`,
`Perf.lua`, `TooltipBlock.lua`. Nothing under `testkit/` or `tools/` changes.

## Actual version (3b) and per-file minors (3c)

3c's loop over the tag's `LibKa0s.xml`, printing only the files whose constant moved:

| File | old (v1.130.1) | new (v1.131.0) |
|---|---|---|
| `TooltipBlock.lua` | `LibKa0s-TooltipBlock-1.0`, 2 | 3 |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 12` | 13 |
| `OptionsSkinPickerQueue.lua` | `QUEUE_MINOR = 2` | 3 |
| `Perf.lua` | `LibKa0s-Perf-1.0`, 17 | 18 |

Every other file keeps its v1.130.1 constant. The vendored minors before the copy agreed with the v1.130.1 line, so no
claim/fact disagreement. No file added or removed; no cross-major skew.

## Diffs (3d)

After the copy and before the prune, all four diffs (`diff -r --strip-trailing-cr` and `diff -r`, each payload)
printed nothing. After the prune, the only differences are `Only in <scratch>/new/LibKa0s/media/…` lines for the icons
and sounds the addon does not declare.

## Consumption (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v /libs/ | grep -v /tests/`: of
the moved majors, TradeCraft looks up `LibKa0s-TooltipBlock-1.0` (`modules/Tooltip.lua:54`) and
`LibKa0s-Options-1.0` (`settings/OptionsSetup.lua:16`, which carries the skin picker), and builds its perf harness on
`LibKa0s-Perf-1.0` (`core/PerfSetup.lua`). All three moved majors are consumed.

## Kit revision (3f)

`grep -n 'Kit.VERSION'`: revision 74 in both the tag and the addon. The kit does not move. The pairing rule
(LibKa0s >= v1.9.0 travels with kit >= 11) holds by construction: both payloads are copied whole together.

## Contract delta (3g)

Read for the three consumed majors that moved, against `docs/api/` at the tag:

- **TooltipBlock 3** (`docs/api/TooltipBlock/version-3-docs.md:29-46`, `:155`): `block:Guard` now calls
  `perf.Note(perfKey, ms, perfParent)`; `perfParent` defaults to `false` (observed at top level), and any value other
  than a string or `false` raises at `NewBlock`. TradeCraft's block (`modules/Tooltip.lua:56-57`) passes no
  `perfParent`, so it takes `false`; its `tooltip` bucket is declared with no parent (`core/PerfSetup.lua:72`) and the
  fill runs from the tooltip's own post call, not inside another bracket. Not a blocker; nothing to pass.
- **Perf 18** (`docs/api/Perf/version-18.1.1.14-docs.md:25`, `:332`): `FormatReport` prints `(no bucket fired)` under
  an empty bucket table. No TradeCraft suite pins an empty capture's report line count (the suite is green, below).
  Not a blocker.
- **OptionsSkinPicker 13 / OptionsSkinPickerQueue 3**
  (`docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.13.3.1.2.5.2-docs.md:24-31`): every player close
  settles a store whose `spec.get` answers no skin on `Skin:DefaultSkin()`. TradeCraft's `spec.get` is
  `NS.SkinChoice` (`core/SkinSetup.lua:215-217`), which answers `stored(SKIN_PATH) or NS.DEFAULT_SKIN`, and
  `NS.DEFAULT_SKIN` is `Skin:DefaultSkin()` (`core/SkinSetup.lua:20`). Its get therefore never answers no skin, and the
  document says of that case "A host whose `get` already answers `DefaultSkin()` for an empty store sees no change"
  (`:31`). Not a blocker.

`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing: TradeCraft
hands no members to an `__Attach*` seam. **Blockers: none.**

## Span bundle (3h)

The listing prints `v1.125.0 v1.127.0 v1.129.0 v1.130.0 v1.130.1` as vendored; the store records all but
`v1.125.0`, which is the scaffold's first adoption (`3095787`), the base on line 1 of
`2026-12-04-v1.127.0/01_DELTA.md`, as the v1.129.0, v1.130.0 and v1.130.1 bundles ruled. No span bundle is written.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 51, the next non-blank line under the provenance line (21 Open Iconic
names). Kept: v1.131.0 adds no library-drawn icon (the four moved files draw nothing new). Hand lists have drifted
before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke
is the backstop for a name the host forgot to declare.

## Whole-folder icon tests (3j)

`tests/test_recipe_tree.lua:593-600` opens only declared art names; the prune cannot turn it red. No blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip`): Widgets does not move in
v1.131.0 (still minor 32), so still no public tip setter. The row stands; its "re-checked" note rolls to v1.131.0.
