Delta: LibKa0s v1.125.0 -> v1.127.0

The payload is the LibKa0s tag `v1.127.0` (annotated, on `3f9fccde`, the release-record commit; master merge
`30c8aeb4`; pushed, `git -C ../LibKa0s ls-remote --tags origin v1.127.0` prints `refs/tags/v1.127.0`), taken with
`git -C "#Worktrees/LibKa0s-tradecraft" archive v1.127.0 LibKa0s testkit tools` (the worktree shares the main
checkout's object store and tags). This is the plan's M10 Step 2. TradeCraft is the first release of this addon,
so this is its first re-vendor bundle. Written before the copy.

## Step 0 (this addon)

`docs/revendor/` does not exist yet: no store, so nothing to check and no correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 47:
  `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.125.0 + 46b24638 (pre-release, re-vendor from tag before v0.1.0) (MIT).`
  The addon was built against a pre-release commit, so the line names a tag and a commit. The named tag is
  v1.125.0, which is the base on line 1. The bytes are the commit's, not the tag's.
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` gives `3095787` (the scaffold), and its CLAUDE.md names the
  same line. No later roll.
- `diff -rq` of `git archive 46b24638 LibKa0s testkit` against `libs/LibKa0s` and `tests/_kit` prints only the
  undeclared icons and `media/sounds` (no `LibKa0s sounds:` line, so no pack ships). The kit matches exactly. The
  payload is 46b24638's. The real content delta is therefore `46b24638..v1.127.0`, and `v1.125.0..v1.127.0` is the
  range the provenance line implies.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives 46b24638's minors:
ForeverDB 5, Recipes 1 (with RecipesForever and GatherNodes), DebugLogDiagnostics 16, Feed 4, WidgetsHeader 3. The
line and the bytes agree once the line's commit is read.

## What arrived

`git -C ../LibKa0s log --oneline 46b24638..v1.127.0` (the content delta):

```
3f9fccde v1.127.0's release record (bundle 20261204-115349, ANALYSIS, RESULTS row, release-notes lines)
5fc0ec5f v1.127.0: the version pointers and the re-vendor note
3ff7acc0 v1.127.0: renumbered after the rebase onto v1.126.0 (Loot History #45)
f998cd92 fix(review): Recipes census paragraph, recipe bundle ANALYSIS.md, yield tied to a smoke row
0e2a01c0 test(seeds): test_recipes.py's CLI cases swallow the tool's prints
e96092c3 feat(Recipes): LibKa0s-Recipes-1.0, recipe table and gather nodes moved from Item Search
e8847776 fix(review): ForeverDB minor 5 gates Full on Available(), reads each vendor once
128fc814 feat(ForeverDB): minor 5, Full-aware lookups and vendor stock (TradeCraft)
140dffd6 Merge feat/2026-12-04-lh-feedback-45: v1.126.0, Widgets key 31.4.7.18.3.8.8.7.4.2.2, Feed key 5.7.6.3.3.3 (Loot History #45)
afb773fa v1.126.0's release record (bundle 20261204-092432, ANALYSIS, RESULTS row, release-notes lines)
70593832 v1.126.0: the strata fallback case's getter named, so lizard sees it
a1c3b21e v1.126.0: the version pointers and the re-vendor note
5358e8ee L2-45: Feed 5, a feed's own strata (descriptor.strata)
e4b264bb L1-45: WidgetsHeader 4, a mark's rest tint (SetTint)
```

The ForeverDB, Recipes and kit commits were already in 46b24638 in their pre-rebase form; the rebase rewrote their
shas, not their payload. `git -C ../LibKa0s diff --stat 46b24638 v1.127.0 -- LibKa0s testkit`:

```
 LibKa0s/DebugLogDiagnostics.lua |  2 +-
 LibKa0s/Feed.lua                | 22 +++++++++++++++++-----
 LibKa0s/WidgetsHeader.lua       | 40 +++++++++++++++++++++++++++++++---------
 3 files changed, 49 insertions(+), 15 deletions(-)
```

## Per-file minor delta (3c)

The tag's `LibKa0s/LibKa0s.xml` lists 110 Lua files. 3c's loop over them, printing only the files that moved:

```
Feed.lua           old: local MAJOR, MINOR = "LibKa0s-Feed-1.0", 4  new: local MAJOR, MINOR = "LibKa0s-Feed-1.0", 5
WidgetsHeader.lua  old: local HEADER_MINOR = 3                      new: local HEADER_MINOR = 4
```

No file is new or removed, and no consumer file is behind: no cross-major skew. `DebugLogDiagnostics.lua` changes
one comment (`v1.126.0` became `v1.127.0`); its minor stays 16.

## Diffs (3d)

Before the copy, `diff -r --strip-trailing-cr` of the extract against the addon shows the three files above, the
undeclared icons and `media/sounds`. The kit diff (`testkit` against `tests/_kit`) is empty: kit revision 70 on both
sides. Nothing has forked.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`
names Env, ForeverDB, Launcher, DebugLog, Compat, Core, Bus, Lifecycle, Widgets, Pool, Recipes, WaypointArrow, Perf,
Skin, Media, Tooltip, TooltipBlock, Toast, Options, Schema and Slash. Feed is not looked up. Widgets is.

## Kit revision (3f)

`grep -n 'Kit.VERSION'` gives 70 in the extract's `testkit/framework.lua` and in `tests/_kit/framework.lua`. The kit
does not move. Both payloads are still copied whole in one commit (the v1.9.0 / kit 11 pairing rule).

## Contract delta (3g)

The majors that moved a minor are Feed and Widgets (WidgetsHeader). Feed is not consumed. For Widgets, the diff of
`docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.2-docs.md` against `version-31.4.7.18.3.8.8.7.4.2.2-docs.md` adds
`btn:SetTint(token)` and `btn:GetTint()` (Since WidgetsHeader 4, lines 23-32 of the new document). It changes no
existing sentence and adds no MUST. The new document's line 32 says "What a consumer owes at its re-vendor: nothing
in code; no mark is tinted until a host calls `SetTint`". `grep -rn '__Attach[A-Za-z]*'` outside `libs/` and
`_kit/` finds no host-supplied member on either surface. No test in `tests/` pins a Feed or WidgetsHeader minor.

### Blockers

None.

## Span bundle (3h)

No store yet, so there is no horizon and nothing to back-fill. Measured from this bundle on.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 48, the next non-blank line under the provenance line:
`chevron-down, chevron-right, chevron-up, clear, close, confirm, copy, info, lock, move, reset, settings, unlock,
volume-high` (14 names, all Open Iconic). Kept as decided by the cross-repo run's plan: nothing in this release
adds a library-drawn name. The usual warning stands: hand lists have drifted before (KickCD
`tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`), and the owner's in-client smoke is the
backstop for a name the host forgot to declare.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` prints nothing. No
blocker.

## The provenance pattern

`tests/test_vendor_sync.lua` carried a pre-release pattern (`v[%d%.]+ %+ (%x+)`) that captured the commit. With a
tag vendored, the line names `v1.127.0` alone and the file goes back to the kit default
(`VendorSync.register(_G.TC_TEST, {})`) in the re-vendor commit.
