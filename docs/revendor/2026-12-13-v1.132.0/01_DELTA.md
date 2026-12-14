Delta: LibKa0s v1.131.1 -> v1.132.0

The payload is the LibKa0s tag `v1.132.0` (annotated tag `438b3a2b`, commit `0c70eaf4`). It is a **local** tag cut on
the library's run branch `feat/2026-12-13-issue-batch` and not yet on origin
(`git -C ../LibKa0s ls-remote --tags origin v1.132.0` prints nothing); it is pushed only at the run's finalize, with the
owner's go-ahead. It was taken with `git -C ../LibKa0s archive v1.132.0 LibKa0s testkit tools | tar -x -C <scratch>/new`,
never from the working tree. This is TradeCraft's re-vendor in the 2026-12-13 issue batch (item RV-TC,
Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/`, branch `feat/2026-12-13-issue-batch`). No owner is present: the
run's brief decides the adoption (LibKa0s#138 where test or sim draws the player, and this repo's LibKa0s#135 rows) and
records every other candidate here instead of filing an issue. The provenance line names v1.131.1, so this is a new
re-vendor, not a refresh. Written before the copy.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-10-v1.131.0`, states base v1.130.1 on line 1. The commit that vendored v1.131.0
is `63999ca`, and the provenance line at `63999ca^` names v1.130.1:

```
TradeCraft  2026-12-10-v1.131.0  base v1.130.1  vendored-before v1.130.1@63999ca  ok
```

No correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 50: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.131.1 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `34b8935` (RV-1311), whose `CLAUDE.md` names v1.131.1. The
  two walks agree.
- `git -C ../LibKa0s archive v1.131.1 LibKa0s testkit` extracted and compared: `diff -rq` against `libs/LibKa0s` prints
  only the undeclared icons and sounds under `media/` (`Only in <scratch>/old/LibKa0s/media…`); against `tests/_kit` it
  prints nothing. The payload is v1.131.1's.

The base is **v1.131.1**. `git -C ../LibKa0s log --oneline v1.131.1..v1.132.0`:

```
0c70eaf4 LK-TAG: v1.132.0's release record (bundle 20261213-225640, ANALYSIS, RESULTS row, release-notes line)
9371f3da LK-TAG: v1.132.0
af5e44a2 LK-REV: a frame pick always hands the keyboard on; the real-name recorder reaches metatable methods
05ef2fc2 LK-EUI: an EllesmereUI-painted checkbox keeps its inset and hover (SkinEUI minor 5)
534096c5 LK-TABS: a muted tab, a grayed label for a switched-off section (OptionsTabs minor 19)
8a432870 LK-FP: a frame picker peeled from Aura Master (WidgetsFramePick minor 1)
```

plus LK-138 (`173ca1e1`), LK-137 (`a5e713a3`), LK-136 (`b517dfd6`) and LK-135 (`3f6c5604`) below them.
`git -C ../LibKa0s diff --stat v1.131.1 v1.132.0 -- LibKa0s testkit` ends `11 files changed, 1047 insertions(+), 29
deletions(-)`: `LibKa0s.xml`, `OptionsComposeMaster.lua`, `OptionsTabs.lua`, `Perf.lua`, `Sim.lua`, `SkinEUI.lua`, the
new `WidgetsFramePick.lua`, `WidgetsHeader.lua`, and in the kit `README.md`, `framework.lua` and the new
`real_name.lua`. No payload file is removed, no major is new, no `NEEDS_*` floor rises.

## Actual version (3b) and per-file minors (3c)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives the v1.131.1 minors; the
line and the bytes agree. 3c's loop over the tag's `LibKa0s.xml`, printing only the files whose constant moved:

| File | old (v1.131.1) | new (v1.132.0) |
|---|---|---|
| `SkinEUI.lua` | `EUI_MINOR = 4` | 5 |
| `WidgetsHeader.lua` | `HEADER_MINOR = 4` | 5 |
| `WidgetsFramePick.lua` | (new) | `FRAMEPICK_MINOR = 1` |
| `OptionsTabs.lua` | `TABS_MINOR = 18` | 19 |
| `OptionsComposeMaster.lua` | `MASTER_MINOR = 2` | 3 |
| `Perf.lua` | `LibKa0s-Perf-1.0`, 18 | 19 |
| `Sim.lua` | `LibKa0s-Sim-1.0`, 8 | 9 |

Every other file keeps its v1.131.1 constant. No file is behind after the whole-folder copy: no cross-major skew.

## Diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s`, media aside: the seven files above (`LibKa0s.xml`
  among them) and `Only in <scratch>/new/LibKa0s: WidgetsFramePick.lua`.
- `diff -rq --strip-trailing-cr <scratch>/new/testkit tests/_kit`: `README.md`, `framework.lua`, and
  `Only in <scratch>/new/testkit: real_name.lua`.
- `Only in <scratch>/new/LibKa0s/media/…`: the undeclared icons and the sound pack, the declaration working. No
  `Only in libs/LibKa0s` line: nothing was removed upstream.

## Consumption (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v /libs/ | grep -v /tests/`: Bus,
Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes, Schema, Skin, Slash,
Toast, Tooltip, TooltipBlock, WaypointArrow, Widgets (unchanged). Of the moved majors, Options (OptionsTabs,
OptionsComposeMaster), Widgets (WidgetsHeader, WidgetsFramePick), Skin (SkinEUI) and Perf are consumed; Sim is not.

## Kit revision (3f)

`grep -n 'Kit.VERSION' <scratch>/new/testkit/framework.lua tests/_kit/framework.lua`: 75 against 74. The pairing rule
(LibKa0s >= v1.9.0 travels with kit >= 11) holds by construction: both payloads are copied whole in one commit.

## Re-pins owed (the batch's "Every addon" list)

- Library files loaded by name: `tests/run.lua:16` and `tests/loader.lua:18` read the list from
  `libs/LibKa0s/LibKa0s.xml` (`Loader.xmlFiles`), so `WidgetsFramePick.lua` joins after `WidgetsDragPlace.lua` with no
  edit.
- `grep -rn 'KIT_VERSION\|TABS_MINOR\|MASTER_MINOR\|HEADER_MINOR\|EUI_MINOR\|FRAMEPICK\|lockIsPreview\|who:\|client:\|WidgetsDragPlace\|FormatReport\|SampleYou' tests --include='*.lua' | grep -v '/_kit/'`
  prints nothing: no suite pins a minor, the kit revision, the Lock frame sentence or a Perf context line.
- No suite stubs the Widgets or Sim library table by name (`tests/test_surface_parity.lua` reads the host's surfaces,
  not the library tables').

Nothing to re-pin.

## Contract delta (3g)

- **OptionsComposeMaster 3** (`docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.8.13.3.1.2.5.2-docs.md`):
  the `lockIsPreview` Lock frame sentence gains "or your own content". TradeCraft passes no `lockIsPreview`
  (`grep -rn lockIsPreview` outside `libs/` prints nothing). Nothing owed.
- **OptionsTabs 19** (`muted`), **WidgetsHeader 5** (`spec.minimize`, `W.Fold`), **WidgetsFramePick 1**: opt-in
  additions; no existing member changes what it does. WidgetsHeader 5 still reads a mark's `__tip` on each hover
  (`LibKa0s/WidgetsHeader.lua:212` at the tag), which the library-stack-§7 deviation row depends on.
- **SkinEUI 5**: forwards `borderInset` and `hover` to EllesmereUI's checkbox; TradeCraft passes no `borderInset`.
- **Perf 19** (`docs/api/Perf/version-19.1.1.14-docs.md`): the record's `context` gains `client`, and the report a
  `client:` line; on WoW Forever `character` and `realm` read Compat's `CharacterKey()` and `RealmKey()`. Additive within
  schema 2; no suite here pins the context lines. Delivered on the copy.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

**Blockers: none.**

## Span bundle (3h)

The listing (`docs/revendor` horizon 2026-12-04) prints vendored `v1.125.0 v1.127.0 v1.129.0 v1.130.0 v1.130.1
v1.131.0 v1.131.1`. The store records all but `v1.125.0` and `v1.131.1`. `v1.125.0` is the scaffold's first adoption
(`3095787`), the base on line 1 of `2026-12-04-v1.127.0/01_DELTA.md`, as every later bundle ruled. `v1.131.1` was
vendored by the 2026-12-12 hotfix sweep (`34b8935`), which wrote no bundle here, so one span bundle is written beside
this one: `docs/revendor/2026-12-13-v1.131.1-v1.131.1/`.

## Icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` gives line 51, the next non-blank line under the provenance line (21 Open
  Iconic names). Kept, decided by the run: nothing adopted draws a new catalog name (no minimize mark, no frame picker
  here), and v1.132.0's library-drawn surfaces that TradeCraft wires draw nothing new.
- (b) The provenance sentence ends its line; no split is owed.
- Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the
  owner's in-client smoke is the backstop for a name the host forgot to declare.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_recipe_tree.lua:593-600`
opens only declared art names; the prune cannot turn it red. No blocker.

## Dead stub mirrors, README provenance, lint scope

- `grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.
- `grep -n -i 'bundles \[LibKa0s' README.md` prints nothing.
- `.luacheckrc:6` excludes `libs/`, `docs/audits/`, `docs/reviews/`, `docs/revendor/`, `_dev/` and `tests/_kit/`. The
  adoption commits' files (`settings/`, `modules/`, `core/`, `defaults/`, `tests/`) are inside the checked set.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip`): WidgetsHeader moves to minor
5, which adds the minimize mark and `W.Fold` but still publishes no tooltip setter on a header mark (its own minimize
mark writes `self.__tip` too). The row stands; its re-check note rolls to v1.132.0.
