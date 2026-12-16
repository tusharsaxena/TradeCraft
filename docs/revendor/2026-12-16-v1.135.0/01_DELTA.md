Delta: LibKa0s v1.134.0 -> v1.135.0

The payload is the LibKa0s tag `v1.135.0` (commit `ec4c6d03`). It is a **local** tag cut on the library's run branch
`feat/2026-12-16-owner-feedback-r8b` and not yet on origin (`git -C ../LibKa0s ls-remote --tags origin v1.135.0`
prints nothing); it is pushed only at the run's finalize, with the owner's go-ahead. It was taken with
`git -C ../LibKa0s archive v1.135.0 LibKa0s testkit tools | tar -x -C <scratch>/new`, never from the working tree.
This is TradeCraft's re-vendor in owner feedback round 8b (item R8B-RV1, Ka0sAddonsCommonTasks
`docs/2026-12-15-OWNER_FEEDBACK_ROUND8/`, branch `feat/2026-12-16-owner-feedback-r8b`). No owner interview: the run's
grip brief (`plan-data/grip-brief.md`) decides the adoption. The provenance line named v1.134.0, so this is a new
re-vendor, not a refresh.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-15-v1.134.0`, states base v1.133.0 on line 1; the commit that vendored v1.134.0
is `ff7ea8d`, and the provenance line at `ff7ea8d^` names v1.133.0. `ok`; no correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gave line 50: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.134.0 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `ff7ea8d`, whose line names v1.134.0. The walks agree.
- `git -C ../LibKa0s archive v1.134.0 LibKa0s testkit` extracted and compared with `diff -rq --strip-trailing-cr`:
  only the undeclared media under `libs/LibKa0s/media`; `tests/_kit` clean. The payload is v1.134.0's.

`git -C ../LibKa0s log --oneline v1.134.0..v1.135.0`:

```
ec4c6d03 R8B-LK2: v1.135.0's release record (bundle 20261216-015148, ANALYSIS, RESULTS row, release-notes lines)
07386942 R8B-LK2: v1.135.0
c6f27cd2 R8B-LK1: a locked window hides its resize grip (Core 22, WidgetsHeader 7, Widgets 33, OptionsComposeMaster 4)
a4124ae9 Merge feat/2026-12-15-fade-fold-marker: window and display fade (LibKa0s#98) and the folded test/sim marker
```

`git -C ../LibKa0s diff --stat v1.134.0 v1.135.0 -- LibKa0s testkit`: 4 files changed, none added or removed; no new
major, no `NEEDS_*` floor rises.

## Actual version (3b) and per-file minors (3c)

The minors before the copy are v1.134.0's; the line and the bytes agreed. The files whose constant moved:

| File | old (v1.134.0) | new (v1.135.0) |
|---|---|---|
| `Core.lua` | 21 | 22 |
| `Widgets.lua` | 32 | 33 |
| `WidgetsHeader.lua` | 6 | 7 |
| `OptionsComposeMaster.lua` | 3 | 4 |

Every other file keeps its v1.134.0 constant. No skew after the whole-folder copy.

## Diffs (3d)

Before the copy, the four files above differ (content). After the copy, `diff -r --strip-trailing-cr` is empty for
both payloads; after the prune, only the undeclared media differ.

## Consumption (3e)

Unchanged from v1.134.0. Core, Widgets and Options are consumed; this addon calls no `Core.MakeResizable`, builds no
`W.Footer` with `opts.resize`, passes no `gripShown` to `W.Fold` (both folds set `resize = false`) and composes no
plain *Lock frame* row (the mats bar's lock row carries its own tooltip, `settings/General.lua:57`).

## Kit revision (3f)

`grep -n 'Kit.VERSION'`: 76 on both sides. The kit does not move; the pairing rule holds by construction.

## Contract delta (3g), and LibKa0s `docs/releasing.md` step 8 for v1.135.0

- **Re-pinned minors:** `grep -rnE "Stop the frame being dragged|== 21|== 32|minor" tests --include='*.lua'` outside
  `_kit/`: no suite pins Core 21, Widgets 32, WidgetsHeader 6 or OptionsComposeMaster 3. Nothing to re-pin.
- **The tooltip sentence:** no suite or doc carries the old *Lock frame* sentence. Nothing to move.
- **CoreSetup stubs:** `core/CoreSetup.lua`'s library-absent branch publishes NS members, not a stub of the Core
  library table, and `tests/test_surface_parity.lua` checks it against the live NS publications; `SyncResizeGrips` is
  a lib-level member this addon never reaches. No stub owed; the parity case stays green.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

**Blockers: none.**

## Span bundle (3h)

Every tag vendored since the store's horizon has a bundle (v1.134.0 the newest). No span owed.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 51, directly under the provenance line; unchanged (v1.135.0 draws no new
art). The prune kept the declared icons and removed the 362 undeclared sound files (no `LibKa0s sounds:` line). Hand
lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the
owner's in-client smoke is the backstop.

## Whole-folder icon tests (3j)

`tests/test_recipe_tree.lua:593-600` opens only declared art names. No blocker.

## Dead stub mirrors, README provenance, lint scope

`__releaseChrome`: none. No README provenance line. `.luacheckrc` excludes `libs/` and `tests/_kit/`; host files are
inside the checked set.

## Deviation rows re-checked

`docs/ARCHITECTURE.md` library-stack-§7 row (`btn.__tip`): WidgetsHeader 7 still writes and reads `__tip`
(`libs/LibKa0s/WidgetsHeader.lua:227`, `:373`, `:397`); no `SetTip`. The row stands; its note rolls to v1.135.0.
