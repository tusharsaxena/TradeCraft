Delta: LibKa0s v1.133.0 -> v1.134.0

The payload is the LibKa0s tag `v1.134.0` (annotated tag, commit `a7d4b3a8`). It is a **local** tag cut on the
library's run branch `feat/2026-12-15-fade-fold-marker` and not yet on origin
(`git -C ../LibKa0s ls-remote --tags origin v1.134.0` prints nothing); it is pushed only at the run's finalize, with the
owner's go-ahead. It was taken with `git -C ../LibKa0s archive v1.134.0 LibKa0s testkit tools | tar -x -C <scratch>/new`,
never from the working tree. This is TradeCraft's re-vendor in the fade and folded-marker rollout (item FF-1,
Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/00_PLAN.md`, branch `feat/2026-12-15-fade-fold-marker`).
No owner interview: the plan's calls C1-C8 decide the adoption. The provenance line names v1.133.0, so this is a new
re-vendor, not a refresh.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-14-v1.133.0`, states base v1.132.0 on line 1. The commit that vendored v1.133.0
is `fc104a2`, and the provenance line at `fc104a2^` names v1.132.0:

```
TradeCraft  2026-12-14-v1.133.0  base v1.132.0  vendored-before v1.132.0@fc104a2  ok
```

No correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 50: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.133.0 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `fc104a2` (RV133-TC: re-vendor LibKa0s v1.133.0). The two
  walks agree.
- `git -C ../LibKa0s archive v1.133.0 LibKa0s testkit` extracted and compared: `diff -rq --strip-trailing-cr` against
  `libs/LibKa0s` prints only the undeclared icons and sounds under `media/`; against `tests/_kit` it prints nothing. The
  payload is v1.133.0's.

The base is **v1.133.0**. `git -C ../LibKa0s log --oneline v1.133.0..v1.134.0`:

```
a7d4b3a8 LK-REL: v1.134.0's release record (bundle 20261215-105244, ANALYSIS, RESULTS row, release-notes lines)
c80e28ef LK-REL: v1.134.0's release gate, three functions split under CCN 15
fda63234 LK-REL: v1.134.0
c3d7a6a8 LK-REV: fader shows a frame whose fade-out someone else ended, and keeps an OnHide's new fade
0605e005 LK-FADE: the window fade (LibKa0s#98), its Options rows, every library window routed
dad7f028 LK-FOLD: the fold's mode marker (WidgetsHeader minor 6)
c0f12ea0 Merge feat/2026-12-13-issue-batch: 2026-12-13 issue batch and the minimize rollout
dae90103 LK-139: releasing.md lists minimise and expand as host-declared icons for the console's mark
```

`git -C ../LibKa0s diff --stat v1.133.0 v1.134.0 -- LibKa0s testkit`: 15 files, one new (`LibKa0s/WidgetsFade.lua`,
listed in `LibKa0s.xml`), none removed; no new major, no `NEEDS_*` floor rises.

## Actual version (3b) and per-file minors (3c)

The minors in `libs/LibKa0s/*.lua` before the copy are v1.133.0's; the line and the bytes agree. The files whose
constant moved:

| File | old (v1.133.0) | new (v1.134.0) |
|---|---|---|
| `WidgetsFade.lua` | (absent) | `FADE_MINOR = 1` |
| `WidgetsHeader.lua` | 5 | 6 |
| `WidgetsCopyWindow.lua` | 8 | 9 |
| `OptionsAppearance.lua` | 8 | 9 |
| `OptionsSkinPicker.lua` | 13 | 14 |
| `DebugLog.lua` | 24 | 25 |
| `ExportWindow.lua` | 1 | 2 |
| `PerfPanel.lua` | 14 | 15 |
| `SimPanelRender.lua` | 7 | 8 |
| `IconBrowser.lua` | 4 | 5 |
| `WaypointArrow.lua` | 4 | 5 |

Every other file keeps its v1.133.0 constant. No skew after the whole-folder copy.

## Diffs (3d), before the copy

- `diff -rq --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s`, media aside: the eleven files above differ, plus
  `LibKa0s.xml`; `Only in <scratch>/new/LibKa0s: WidgetsFade.lua`. No `Only in libs/LibKa0s` line.
- `diff -rq --strip-trailing-cr <scratch>/new/testkit tests/_kit`: `README.md`, `framework.lua`, `mock_base.lua`.
- After the copy, both diffs are empty apart from the undeclared media the prune removes.

## Consumption (3e)

Unchanged from v1.133.0: Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool,
Recipes, Schema, Skin, Slash, Toast, Tooltip, TooltipBlock, WaypointArrow, Widgets. Every moved file belongs to a
consumed major (Widgets, Options, DebugLog, Perf, WaypointArrow); SimPanelRender, ExportWindow and IconBrowser ride in
the copy and are not reached by this addon's code.

## Kit revision (3f)

`grep -n 'Kit.VERSION' <scratch>/new/testkit/framework.lua tests/_kit/framework.lua`: 76 against 75. Revision 76
sets `LIBKA0S_FADE_MODE = "instant"` in `mock_base.lua`. Both payloads are copied whole in one commit, so the pairing
rule holds by construction. `grep -rn 'KIT_VERSION\|MODULES' tests --include='*.lua' | grep -v /_kit/` prints nothing:
no suite here pins the kit revision or a MODULES minor, so nothing to re-pin.

## Contract delta (3g)

- **Options 9 (`OptionsAppearance`): `FadeRows`.** A new instance member. `tests/test_surface_parity.lua`'s Options
  case went red on the copy (`FadeRows is missing (live: function)`): the library-absent stub in
  `settings/OptionsSetup.lua` must carry it. **Blocker, fixed in this commit:** the stub gains `H.FadeRows` answering
  `{}` (a hollow composer, like `ColorPair`).
- **Library windows now fade and answer a LOGICAL shown state** (DebugLog 25, WidgetsCopyWindow 9, PerfPanel 15,
  WaypointArrow 5): false from the start of a fade-out. Host reads: `core/PerfSetup.lua:83` reveals the console with
  `if not NS.DebugLog:IsShown() then NS.DebugLog:Show() end`; during a fade-out that now shows it again (the fade
  reverses), which is the intent. No other host site reads those right after a hide. Delivered on the copy.
- **WidgetsHeader 6 (`spec.marker` on `W.Fold`)**: optional; nothing changes for a fold that passes none.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

**Blockers: one (the Options stub's `FadeRows`), fixed in the re-vendor commit.**

## Span bundle (3h)

The store records every tag vendored since its horizon (2026-12-04): v1.127.0, v1.129.0, v1.130.0, v1.130.1,
v1.131.0, v1.131.1, v1.132.0, v1.133.0 (v1.125.0 is the scaffold's first adoption and the base of the first bundle,
as every later bundle ruled). No span bundle owed.

## Icon declaration (3i)

- (a) `grep -n 'LibKa0s icons:' CLAUDE.md` gives line 51, the next non-blank line under the provenance line.
- Unchanged: the fade and the fold's marker draw no art. The prune kept the 23 declared icons and removed the 362
  undeclared sound files (no `LibKa0s sounds:` line).
- (b) The provenance sentence ends its line; no split owed.
- Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the
  owner's in-client smoke is the backstop.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_recipe_tree.lua:593-600`
opens only declared art names. No blocker.

## Dead stub mirrors, README provenance, lint scope

- `grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.
- `grep -n -i 'bundles \[LibKa0s' README.md` prints nothing.
- `.luacheckrc` excludes `libs/` and `tests/_kit/`; the host files are inside the checked set.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip`): WidgetsHeader moves to
minor 6 (the fold's marker), whose minimize mark and `W.Fold` still write `__tip`; no `SetTip` arrives. The row stands;
its re-check note rolls to v1.134.0.
