Delta: LibKa0s v1.129.0 -> v1.130.0

The payload is the LibKa0s tag `v1.130.0` (annotated tag object `aef8b29e`, on the release-record commit `b59690cd`;
pushed, `git -C ../LibKa0s ls-remote --tags origin v1.130.0` prints
`aef8b29eab6433f72a8b0e6c548a0c3a6f68d0ea refs/tags/v1.130.0`), taken with
`git -C ../LibKa0s archive v1.130.0 LibKa0s testkit tools | tar -x -C <scratch>/new`, never the working tree. This is
TradeCraft's re-vendor in the P4 follow-up of the 2026-12-09 addon polish (Ka0sAddonsCommonTasks
`docs/2026-12-09-ADDON_POLISH/`). No owner is present; the run lead's rulings stand in for the interview (see
`03_DECISIONS.md`). Written before the copy.

## Step 0 (this addon)

Run for TradeCraft alone (the roster walk of Step 0 restricted to this repo; the run is fenced to it):

```
TradeCraft  2026-12-08-v1.129.0  base v1.127.0  vendored-before v1.127.0@c628d44  ok
```

The newest single-tag bundle's base agrees with the provenance line before its re-vendor commit `c628d44`. No
correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gives line 49:
  `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.129.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` gives `c628d44`, and its `CLAUDE.md` names v1.129.0. The two
  answers agree; `git log --format='%h %s' c628d44..HEAD -- CLAUDE.md` prints nothing.
- `git -C ../LibKa0s archive v1.129.0 LibKa0s testkit` extracted and compared: `diff -rq` against `libs/LibKa0s`
  prints only the icons the addon does not declare and `media/sounds/callout` (no `LibKa0s sounds:` line, so none);
  against `tests/_kit` it prints nothing. The payload is v1.129.0's.

The base is **v1.129.0**. `git -C ../LibKa0s log --oneline v1.129.0..v1.130.0` lists 26 commits (LG-01 to LG-13, the
LG-REL release run and the ISS-LK129 / LK-REL-129 follow-ups of v1.129.0). `git -C ../LibKa0s diff --stat v1.129.0
v1.130.0 -- LibKa0s testkit` ends `18 files changed, 506 insertions(+), 82 deletions(-)`.

## Actual version (3b)

`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua` gives v1.129.0's minors (the
"old" column below: Options 40, OptionsWidgets 47, OptionsComposeMaster 1, WaypointArrow 3 and the rest). The line
and the bytes agree.

## Per-file minor delta (3c)

The tag's `LibKa0s/LibKa0s.xml` lists 113 Lua files (113 at v1.129.0). 3c's loop over them, printing only the files
that moved:

```
Callout.lua               old: Callout 7               new: 8
WaypointArrow.lua         old: WaypointArrow 3         new: 4
Options.lua               old: Options 40              new: 41
OptionsWidgets.lua        old: WIDGETS_MINOR 47        new: 48
OptionsFlow.lua           old: FLOW_MINOR 3            new: 4
OptionsHeader.lua         old: HEADER_MINOR 1          new: 2
OptionsCompose.lua        old: COMPOSE_MINOR 21        new: 22
OptionsComposeMaster.lua  old: MASTER_MINOR 1          new: 2
Sim.lua                   old: Sim 7                   new: 8
SimPanel.lua              old: SIM_PANEL_MINOR 12      new: 13
SimPanelRender.lua        old: RENDER_MINOR 5          new: 6
```

No file is new and none is removed. No file is behind on the consumer side once copied: no cross-major skew.
`Schema.lua` and `SimTimeline.lua` change comments only (no minor moves, per the v1.130.0 `CHANGELOG.md` LG-01 and
LG-03 entries).

## Diffs (3d)

Before the copy, `diff -rq --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s` shows the eleven Lua files above
plus `Schema.lua` and `SimTimeline.lua`, the undeclared icons and `media/sounds`; the byte diff shows the same 13
files. The kit diff shows `README.md`, `framework.lua`, `prose_lists.lua`, `prose_selftests.lua` and `secrets.lua`
changed. Nothing has forked: every difference is the tag moving ahead of v1.129.0.

## Consumption map (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' --exclude-dir=libs --exclude-dir=tests`
names Bus, Compat, Core, DebugLog, Env, ForeverDB, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes (2 sites),
Schema, Skin (2), Slash, Toast, Tooltip (11), TooltipBlock, WaypointArrow and Widgets, unchanged from v1.129.0.
Export, Feed, Callout, Charts, Verdict, Sim and IconBrowser are not looked up by the host.

## Kit revision (3f)

`grep -n 'Kit.VERSION'` gives 73 in the extract's `testkit/framework.lua` and 72 in `tests/_kit/framework.lua`.
Revision 73 is LG-12 (`Kit.installSecretValue(env)`, `Kit.installSecretType(env)`, `Kit.expose` carrying the six
simulator members) and LG-13 (`SKIPPED_DIRS` gains `docs/seed-research/`, `docs/test-sim/`, `docs/settings-rework/`).
Both payloads are copied whole in one commit (the v1.9.0 / kit 11 pairing rule). No TradeCraft suite pins
`KIT_VERSION` (`grep -rn KIT_VERSION tests --exclude-dir=_kit` is empty).

## Contract delta (3g)

The majors that moved a minor, intersected with the ones the host looks up: **Options** and **WaypointArrow**
(Callout and Sim moved; the host consumes neither). Read against each new document's *Supersedes* row and the
v1.130.0 `CHANGELOG.md` block:

- **Options 41, `O.RefuseInCombat`** (`docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md:40-46`):
  a new instance member. Additive for the live path, but TradeCraft's `tests/test_surface_parity.lua` holds the
  library-absent stub in `settings/OptionsSetup.lua` to the live surface, and a dry run of the copy (a scratch clone,
  payloads copied, `lua tests/run.lua`) turned `parity: the Options stub carries every helper the degraded build can
  reach` red: `RefuseInCombat is missing (live: function)`. **A blocker** (below).
- **OptionsFlow 4** (the same document, lines 20-28): a drawn row with no `subgroup` after a subsection in the same
  group is now reported through `geterrorhandler`. The contract it tightens is every page's row order. The kit's
  mocks render no AceGUI page, so the check was made over the schema in the scratch clone: a throwaway suite walked
  `NS.Schema` per `page/group` in declaration order (the order `RenderTabbedSchema` draws a tab), skipping
  `skipRender` rows, and found **0** strays. Not a blocker; the owner's in-client open of each page is the backstop.
- **OptionsComposeMaster 2** (lines 85-92): the composed *Test mode* row declares `default = false`. TradeCraft's
  bound set is value-based (`settings/General.lua:89-92`: it toggles only when the value differs), and its own patch
  (`settings/General.lua:99-102`) sets the same value, so nothing breaks; the patch is now redundant (a Step 5
  candidate, G-11).
- **OptionsCompose 22** (`needs`, LG-04; the skin tooltips' wording, LG-05): TradeCraft composes no `FontGroup`,
  `BarGroup`, `BorderGroup`, `ColorPair` or `PositionBlock` (`grep -rn 'H\.FontGroup\|H\.BarGroup\|H\.BorderGroup\|H\.ColorPair\|H\.PositionBlock'
  settings modules core` prints nothing) and no test or smoke row quotes the old words. Not a contract change here.
- **OptionsHeader 2** (`layout`, LG-06) and **OptionsWidgets 48** (`O.Section{ parent }`, LG-08): opt-in, byte-identical
  without the new key.
- **WaypointArrow 4** (`docs/api/WaypointArrow/version-4.3-docs.md:23-36`): `sampleStrip` is opt-in; "Unset, no strip:
  a host's own is not doubled" (line 296). TradeCraft does not stub the arrow instance in any suite, so the new
  `SampleStrip` instance member owes no stub. Not a blocker; adopting it is a Step 5 candidate (G-20).
- `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` prints
  nothing: the host supplies no member through an attach seam.
- Pinned constants: `grep -rnE 'MODULES|_MINOR' tests --exclude-dir=_kit` is empty, so no suite pins a moved minor.

### Blockers

1. **The Options stub's surface parity** (Options 41). v1.129.0's document lists no `RefuseInCombat`; v1.130.0's
   introduces it at `version-41...-docs.md:42`. Resolved in the re-vendor commit the way the v1.129.0 re-vendor
   resolved `SkinNoticeArm`: `tests/test_surface_parity.lua` lists `RefuseInCombat` among the members no page file
   reaches. The Mats bar Defaults confirmation (G-26, a later commit of this run) is the first host caller; that
   commit moves the member into the stub and off the list.

## Span bundle (3h)

The listing (the audit's payload walk plus the provenance rolls on `CLAUDE.md`, since the store's horizon
`2026-12-04 00:00`) prints `v1.125.0`, `v1.127.0` and `v1.129.0` as vendored; the store records `v1.127.0` and
`v1.129.0`. `v1.125.0` is the scaffold's first adoption (`3095787`), the base named on line 1 of
`2026-12-04-v1.127.0/01_DELTA.md`; a first adoption is `wow-new-addon`'s, as `2026-12-08-v1.129.0/01_DELTA.md` (*Span
bundle*) already ruled. No span bundle is written.

## Icon declaration (3i)

`grep -n 'LibKa0s icons:' CLAUDE.md` gives line 50, the next non-blank line under the provenance line: `add, cart,
chevron-down, chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, dash, external-link, info, lock,
move, reset, settings, task, transfer, unlock, volume-high` (21 names, all Open Iconic). Kept: the tag's
`docs/releasing.md` *Library-drawn icons are the host's to declare* table (lines 722-747) is unchanged in this range,
and the one new library draw this run adopts, WaypointArrow's `sampleStrip`, draws the `icon` the host hands it
(`info`, already declared). Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup
`tests/test_mediasetup.lua:19`), and the owner's in-client smoke is the backstop for a name the host forgot to
declare.

## Whole-folder icon tests (3j)

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'` finds
`tests/test_recipe_tree.lua:593-600`, which opens the file of each art name the code uses and accepts it only when
declared. It reads declared names only, so the prune cannot turn it red. No blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` prints nothing.

## Deviation rows re-checked at this re-vendor

`docs/ARCHITECTURE.md` `## Documented deviations`, the library-stack-§7 row (`btn.__tip` on three header marks):
its trigger is "every re-vendor of LibKa0s". Widgets does not move in v1.130.0, so still no public tip setter. The row
stays; its *Why* moves to name v1.130.0.
