Delta: LibKa0s v1.132.0 -> v1.133.0

The payload is the LibKa0s tag `v1.133.0` (annotated tag `3607ab4c`, commit `07813e50`). It is a **local** tag cut on
the library's run branch `feat/2026-12-13-issue-batch` and not yet on origin
(`git -C ../LibKa0s ls-remote --tags origin v1.133.0` prints nothing); it is pushed only at the run's finalize, with the
owner's go-ahead. It was taken with `git -C ../LibKa0s archive v1.133.0 LibKa0s testkit tools | tar -x -C <scratch>/new`,
never from the working tree. This is TradeCraft's re-vendor in the M6 minimize rollout (item RV133-TC,
Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/M6_MINIMIZE_ROLLOUT.md`, branch `feat/2026-12-13-issue-batch`). No
owner interview: the rollout's rulings (D1-D9) decide the adoption. The provenance line names v1.132.0, so this is a new
re-vendor, not a refresh.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-13-v1.132.0`, states base v1.131.1 on line 1. The commit that vendored v1.132.0
is `bcc0841`, and the provenance line at `bcc0841^` names v1.131.1:

```
TradeCraft  2026-12-13-v1.132.0  base v1.131.1  vendored-before v1.131.1@bcc0841  ok
```

No correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 50: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.132.0 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `bcc0841` (RV-TC: re-vendor LibKa0s v1.132.0). The two
  walks agree.
- `git -C ../LibKa0s archive v1.132.0 LibKa0s testkit` extracted and compared: `diff -rq --strip-trailing-cr` against
  `libs/LibKa0s` prints only the undeclared icons and sounds under `media/`; against `tests/_kit` it prints nothing. The
  payload is v1.132.0's.

The base is **v1.132.0**. `git -C ../LibKa0s log --oneline v1.132.0..v1.133.0`:

```
07813e50 LK-139: v1.133.0's release record (bundle 20261214-102353, ANALYSIS, RESULTS row, release-notes lines)
39231f1e LK-139: v1.133.0
cd765532 LK-139: the debug console folds to its title bar (DebugLogWindow minor 6)
183b1cdf LK-139: characterization before the console fold (console body shown, no mark on copy or step panel)
```

`git -C ../LibKa0s diff --stat v1.132.0 v1.133.0 -- LibKa0s testkit`: `LibKa0s/DebugLogWindow.lua | 103`, one file
changed. No payload file is added or removed, no major is new, no `NEEDS_*` floor rises.

## Actual version (3b) and per-file minors (3c)

The minors in `libs/LibKa0s/*.lua` before the copy are v1.132.0's; the line and the bytes agree. 3c's loop over the
tag's `LibKa0s.xml`, printing only the files whose constant moved:

| File | old (v1.132.0) | new (v1.133.0) |
|---|---|---|
| `DebugLogWindow.lua` | `WINDOW_MINOR = 5` | 6 |

Every other file keeps its v1.132.0 constant. No skew after the whole-folder copy.

## Diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s`, media aside: `DebugLogWindow.lua` differs, nothing
  else.
- `diff -rq --strip-trailing-cr <scratch>/new/testkit tests/_kit`: empty.
- `Only in <scratch>/new/LibKa0s/media/…`: the undeclared icons and the sound pack, the declaration working. No
  `Only in libs/LibKa0s` line.

## Consumption (3e)

Unchanged from v1.132.0: Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool,
Recipes, Schema, Skin, Slash, Toast, Tooltip, TooltipBlock, WaypointArrow, Widgets. The one moved major, DebugLog
(`core/DebugSetup.lua`'s console), is consumed.

## Kit revision (3f)

`grep -n 'Kit.VERSION' <scratch>/new/testkit/framework.lua tests/_kit/framework.lua`: 75 against 75. Both payloads are
copied whole in one commit, so the pairing rule holds by construction.

## Re-pins owed (LK-139's "What a consumer owes")

`grep -rn 'titleBarOffsets\|DebugLogWindow\|minimizeButton\|WINDOW_MINOR' tests --include='*.lua' | grep -v /_kit/`
prints nothing: no suite here pins the console's title-bar offsets, order, minimum width or the DebugLogWindow minor
(the pins BankLedger, PanelMaster and LootHistory carry). Nothing to re-pin.

## Contract delta (3g)

- **DebugLogWindow 6** (`docs/api/DebugLog/version-24.17.2.6-docs.md`): every console carries the stock minimize mark
  and a session-only `Fold` (Copy | Clear | minimize | settings | close). Nothing for a host to pass; no existing member
  changes what it does. Delivered on the copy.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

**Blockers: none.**

## Span bundle (3h)

The listing (horizon 2026-12-04) prints vendored `v1.125.0 v1.127.0 v1.129.0 v1.130.0 v1.130.1 v1.131.0 v1.131.1
v1.132.0`; the store records all but `v1.125.0`, the scaffold's first adoption (`3095787`) and the base on line 1 of
`2026-12-04-v1.127.0/01_DELTA.md`, as every later bundle ruled. No span bundle owed.

## Icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` gives line 51, the next non-blank line under the provenance line.
- **Updated, decided by the rollout:** `expand` and `minimise` join it. The console's minimize mark (DebugLogWindow 6,
  `owner = addonName`) draws them from this addon's copy, and MIN-TC's windows draw the same mark. Both are Open
  Iconic, so the README credit is unchanged. The British catalog key is waived for `CLAUDE.md` alone in the new
  `tests/prose_waivers.lua` (the library's spelling, not ours).
- (b) The provenance sentence ends its line; no split owed.
- Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the
  owner's in-client smoke is the backstop.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_recipe_tree.lua:593-600`
opens only declared art names. No blocker.

## Dead stub mirrors, README provenance, lint scope

- `grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.
- `grep -n -i 'bundles \[LibKa0s' README.md` prints nothing.
- `.luacheckrc` excludes `libs/` and `tests/_kit/`; the host files are inside the checked set.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip`): WidgetsHeader stays at minor
5, which still publishes no tooltip setter on a header mark. The row stands; its re-check note rolls to v1.133.0.
