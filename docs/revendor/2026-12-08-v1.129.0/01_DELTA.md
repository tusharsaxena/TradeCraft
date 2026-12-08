Delta: LibKa0s v1.127.0 -> v1.129.0

The payload is the LibKa0s tag `v1.129.0` (annotated tag object `a47890cf`, on the release-record commit `1e8cca11`;
master merge `d0e4d093`; pushed, `git -C ../LibKa0s ls-remote --tags origin v1.129.0` prints
`a47890cf72e870806e9f00f348045ffe8e24dbce refs/tags/v1.129.0`), taken with
`git -C ../LibKa0s archive v1.129.0 LibKa0s testkit tools | tar -x -C <scratch>/new`, never the working tree. This is
item `RV-TradeCraft` of the 2026-12-08 collection sweep (Ka0sAddonsCommonTasks
`docs/2026-12-08-COLLECTION_SWEEP/01_SPEC.md` §6, milestone M6). Written before the copy.

## Step 0 (this addon)

The newest single-tag bundle is `docs/revendor/2026-12-04-v1.127.0/`, whose line 1 is
`Delta: LibKa0s v1.125.0 -> v1.127.0`. The commit that rolled the provenance line to v1.127.0 is `bc903ba` (Re-vendor
LibKa0s v1.127.0), found by walking `git log --format=%H -- libs/LibKa0s tests/_kit CLAUDE.md` for the first commit
whose `CLAUDE.md` names v1.127.0 while its parent's does not; its parent's line names v1.125.0. `ok`: no correction
owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 49:
  `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.127.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` gives `bd8a25a`, and its `CLAUDE.md` names v1.127.0. The two
  answers agree.
- `git -C ../LibKa0s archive v1.127.0 LibKa0s testkit` extracted and compared: `diff -rq` against `libs/LibKa0s`
  prints only the icons the addon does not declare and `media/sounds/callout` (no `LibKa0s sounds:` line); against
  `tests/_kit` it prints nothing. The payload is v1.127.0's.

The base is **v1.127.0**. `git -C ../LibKa0s log --oneline v1.127.0..v1.129.0` lists 47 commits across two tags the
addon never vendored on their own, v1.128.0 and v1.129.0. `git -C ../LibKa0s diff --stat v1.127.0 v1.129.0 -- LibKa0s
testkit` ends `48 files changed, 2187 insertions(+), 486 deletions(-)`.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives v1.127.0's minors
(ForeverDB 5, Recipes 1, Skin 18, Widgets 31, Options 39 and the rest in the "old" column below). The line and the
bytes agree.

## Per-file minor delta (3c)

The tag's `LibKa0s/LibKa0s.xml` lists 113 Lua files (110 at v1.127.0). 3c's loop over them, printing only the files
that moved:

```
Core.lua                old: Core 20             new: 21
CorePixel.lua           old: PIXEL_MINOR 2       new: 3
TooltipBlock.lua        old: TooltipBlock 1      new: 2
Lifecycle.lua           old: Lifecycle 3         new: 4
Bus.lua                 old: Bus 2               new: 3
Schema.lua              old: Schema 3            new: 4
ForeverDB.lua           old: ForeverDB 5         new: 6
Recipes.lua             old: Recipes 1           new: 2
Verdict.lua             old: Verdict 3           new: 4
VerdictSettings.lua     old: SETTINGS_MINOR 2    new: 3
Toast.lua               old: Toast 4             new: 5
FeedModel.lua           old: MODEL_MINOR 7       new: 8
FeedRow.lua             old: ROW_MINOR 6         new: 8
CalloutSettings.lua     old: SETTINGS_MINOR 6    new: 7
Charts.lua              old: Charts 3            new: 4
Skin.lua                old: Skin 18             new: 19
SkinAce.lua             old: ACE_MINOR 9         new: 10
Widgets.lua             old: Widgets 31          new: 32
WidgetsDragHandle.lua   old: DRAG_MINOR 18       new: 19
WidgetsCopyWindow.lua   old: COPY_MINOR 7        new: 8
WidgetsDragPlace.lua    old: PLACE_MINOR 2       new: 3
Export.lua              old: (none)              new: LibKa0s-Export-1.0 1
ExportWindow.lua        old: (none)              new: WINDOW_MINOR 1
DebugLog.lua            old: DebugLog 23         new: 24
DebugLogDiagnostics.lua old: DIAG_MINOR 16       new: 17
DebugLogGates.lua       old: GATES_MINOR 1       new: 2
Slash.lua               old: Slash 23            new: 24
Launcher.lua            old: Launcher 11         new: 12
Options.lua             old: Options 39          new: 40
OptionsWidgets.lua      old: WIDGETS_MINOR 46    new: 47
OptionsAppearance.lua   old: APPEARANCE_MINOR 7  new: 8
OptionsSkinPickerQueue  old: QUEUE_MINOR 1       new: 2
OptionsMedia.lua        old: MEDIA_MINOR 4       new: 5
OptionsIconChooser.lua  old: CHOOSER_MINOR 1     new: 2
IconBrowser.lua         old: BROWSER_MINOR 3     new: 4
IconBrowserLease.lua    old: (none)              new: LEASE_MINOR 1
Perf.lua                old: Perf 16             new: 17
Sim.lua                 old: Sim 6               new: 7
SimPanel.lua            old: SIM_PANEL_MINOR 11  new: 12
SimPanelRender.lua      old: RENDER_MINOR 4      new: 5
```

Three files are new (`Export.lua`, `ExportWindow.lua`, `IconBrowserLease.lua`); none is removed. No file is behind on
the consumer side once copied: no cross-major skew. Seventeen of these files moved first for LKA-7's lint rename (an unread
receiver named `_`, every colon call unchanged); several of them carry a feature as well.

## Diffs (3d)

Before the copy, `diff -rq --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s` shows the 40 changed Lua files
above, `LibKa0s.xml`, `media/fonts/FONTS.md`, the three new files, the undeclared icons and `media/sounds`. The kit
diff shows `README.md`, `framework.lua`, `mock_base.lua`, `mock_paint.lua`, `mock_record.lua` changed and
`flush_notes.lua` new. Nothing has forked: every difference is the tag moving ahead of v1.127.0.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests`
names Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes (2 sites),
Schema, Skin (2), Slash, Toast, Tooltip (11), TooltipBlock, WaypointArrow and Widgets. Export, Feed, Callout, Charts,
Verdict, Sim and IconBrowser are not looked up by the host.

## Kit revision (3f)

`grep -n 'Kit.VERSION'` gives 72 in the extract's `testkit/framework.lua` and 70 in `tests/_kit/framework.lua`
(71 came with v1.128.0's `afterSuite`, 72 with v1.129.0's `Kit.flushNotes`, `M.__hooks` / `M.__fireHooks` and the
cheaper `M.__fire`). Both payloads are copied whole in one commit (the v1.9.0 / kit 11 pairing rule). No TradeCraft
suite pins `KIT_VERSION` (`grep -rn KIT_VERSION tests --exclude-dir=_kit` is empty).

## Contract delta (3g)

The majors that moved a minor, intersected with the ones the host looks up: Core, Lifecycle, Bus, Schema, ForeverDB,
Recipes, TooltipBlock, Toast, Skin, Widgets, DebugLog, Slash, Launcher, Options and Perf. Read against each new
document's *Supersedes* row and the v1.128.0 / v1.129.0 `CHANGELOG.md` blocks:

- **LKA-7 (seventeen files):** "No member, argument, return value, string or floor moves" (CHANGELOG v1.129.0,
  *No top-level lint ignore*). Not a contract change.
- **ForeverDB 6** (`docs/api/ForeverDB/version-6-docs.md:19-35`): `Available()` now answers `false, "combat"` when
  the base addon is not loaded and the player is in combat, and the answer is never kept. The contract it tightens is
  a host that reads any non-true answer as "absent for the session". TradeCraft never caches it: `modules/Classify.lua`
  `sourcesReady` and `Classify:LoadSources` both compare `(F.Available()) == true` on each call, and `LoadSources`
  already refuses in combat itself. Not a blocker; the host's own guard is now redundant and is a Step 5 candidate.
- **Recipes 2** (`docs/api/Recipes/version-2.1.1-docs.md:19-47`): an empty `ByReagent` / `ByMade` answer is a fresh
  table each call. TradeCraft only counts (`#NS.Recipes.ByMade(itemID) > 0`, `modules/Classify.lua`) or iterates the
  answers; nothing compares two empties by identity (`grep -rn 'rawequal' modules core` is empty). The host's own
  library-absent `EMPTY` in `core/RecipesSetup.lua` is its stub, not a comparison. Not a blocker.
- **OptionsWidgets 47** (`docs/api/Options/version-40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2-docs.md`,
  *Function tooltips*): a row's `tooltip` may be a function. A host test that hard-codes a string tooltip must accept
  a function only where the host adopts one; nothing changes for a host that does not.
- **CorePixel 3 / Widgets 32** (`docs/api/Core/version-21.3-docs.md:29-37`): "With no stop anywhere the walk is
  byte-for-byte the old one." Opt-in.
- **Toast 5, Core 21, WidgetsDragHandle 19 (LKA-25):** a secret size takes the fallback where it raised. Additive.
- **TooltipBlock 2 (LIB-IS-43):** fewer font reads, no member or answer change.
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing: the host
  supplies no member through an attach seam.
- Pinned constants: `tests/test_slash.lua:52` pins `DISABLED_LINE_FORMAT` through `T.assertLibraryConstant`; Slash 24
  keeps it. No suite pins a moved minor or `MODULES` table (`grep -rnE 'MODULES|_MINOR' tests --exclude-dir=_kit` is
  empty).

### Blockers

None.

## Span bundle (3h)

The listing (the audit's payload walk plus the provenance rolls on `CLAUDE.md`, since the store's horizon
`2026-12-04 00:00`) prints `v1.125.0` and `v1.127.0` as vendored; the store records `v1.127.0`. `v1.125.0` is the
scaffold's first adoption (`3095787`, the line `v1.125.0 + 46b24638 (pre-release ...)`), the same day as the horizon,
and is the base named on line 1 of `2026-12-04-v1.127.0/01_DELTA.md`, which records the pre-release bytes in full. A
first adoption is `wow-new-addon`'s, not a re-vendor, and the 2026-12-08 audit
(`docs/audits/2026-12-08/03_EVIDENCE.md:284-285`) reads the same walk as "Nothing unrecorded". No span bundle is
written.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 50, the next non-blank line under the provenance line: `add, cart,
chevron-down, chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, dash, external-link, info, lock,
move, reset, settings, task, transfer, unlock, volume-high` (21 names, all Open Iconic). Kept: nothing in v1.128.0 or
v1.129.0 adds a library-drawn name that TradeCraft's surfaces reach (the new Export window draws `spreadsheet` only
for a host that opens it, and TradeCraft does not). Hand lists have drifted before (KickCD
`tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`), and the owner's in-client smoke is the
backstop for a name the host forgot to declare.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` finds
`tests/test_recipe_tree.lua:593-600`, which opens the file of each art name the code uses and accepts it only when
declared (or pending). It reads declared names only, never the whole catalog, so the prune cannot turn it red. No
blocker.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip` on three header marks):
its trigger is "every re-vendor of LibKa0s: a public `btn:SetTip` (or a tip function) replaces the writes". v1.129.0's
Widgets document (`docs/api/Widgets/version-32.4.7.19.3.8.8.8.4.2.3-docs.md:316`) still names `spec.tip` kept as
`btn.__tip` and no setter. The row stays, its *Why* moved to name v1.129.0.
