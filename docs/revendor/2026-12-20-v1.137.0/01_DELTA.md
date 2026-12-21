Delta: LibKa0s v1.135.0 -> v1.137.0

The payload is the LibKa0s tag `v1.137.0` (commit `3a37d229`). It is a **local** tag cut on the library's run branch
`feat/2026-12-19-perf-loads-windows` and not yet on origin (`git -C ../LibKa0s ls-remote --tags origin v1.137.0`
prints nothing); it is pushed only at the run's finalize, with the owner's go-ahead. It was taken with
`git -C ../LibKa0s archive v1.137.0 LibKa0s testkit tools | tar -x -C <scratch>/ext`, never from the working tree
(the library checkout was clean). This is TradeCraft's re-vendor in the perf/loads/windows run (item `PL-RV-TradeCraft`,
Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/M4_REVENDOR_STEP.md`, branch
`feat/2026-12-19-perf-loads-windows`). Non-interactive: no owner interview; the run's manifest decides adoption. The
provenance line named v1.135.0, so this is a new re-vendor, not a refresh. v1.136.0 was never vendored here; the
`v1.135.0..v1.137.0` range covers it.

## Step 0 (this addon)

The newest single-tag bundle, `2026-12-16-v1.135.0`, states base v1.134.0 on line 1; the commit that vendored v1.135.0
is `cbff9ce`, and the provenance line at `cbff9ce^` names v1.134.0. `ok`; no correction owed.

## Base (3a)

- `grep -n '[Bb]undles' CLAUDE.md` gave line 51: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.135.0 (MIT).`
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit`, its `CLAUDE.md` names v1.135.0. The walks agree.
- `git -C ../LibKa0s archive v1.135.0 LibKa0s testkit` extracted and compared with `diff -rq --strip-trailing-cr`:
  only the undeclared icons under `libs/LibKa0s/media/icons` and the undeclared sound packs
  (`media/sounds/callout`, no `LibKa0s sounds:` line, so none); `tests/_kit` clean. The payload is v1.135.0's.

`git -C ../LibKa0s log --oneline v1.135.0..v1.137.0`: 41 commits (NS-LK-01 .. NS-FIX-11, the v1.136.0 NPC Search round;
PL-LK-146 .. PL-LK-R2, the v1.137.0 perf/loads round). `git -C ../LibKa0s diff --stat v1.135.0 v1.137.0 -- LibKa0s testkit`:
33 files changed, 5520 insertions(+), 417 deletions(-). Added: `LibKa0s/DebugLogTiming.lua`, `ForeverDBCreatures.lua`,
`ForeverDBLoad.lua`, `Stepper.lua`, `WidgetsLoading.lua`, `WidgetsSearchBox.lua`, `WidgetsVirtualList.lua`;
`testkit/foreverdb_loads.lua`, `perf_budget.lua`, `test_foreverdb_loads.lua`. Nothing removed. One new major
(`LibKa0s-Stepper-1.0`); no `NEEDS_*` floor rises.

## Actual version (3b) and per-file minors (3c)

The minors before the copy were v1.135.0's (`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR ...' libs/LibKa0s/*.lua`); the
line and the bytes agreed. Files whose constant moved (3c's loop over the tag's `LibKa0s.xml`):

| File | old (v1.135.0) | new (v1.137.0) |
|---|---|---|
| Stepper.lua | (new) | Stepper 1 (new major) |
| ForeverDB.lua | ForeverDB 6 | ForeverDB 8 |
| ForeverDBCreatures.lua | (new) | CREATURES_MINOR 2 |
| ForeverDBLoad.lua | (new) | LOAD_MINOR 1 |
| VerdictScore.lua | SCORE_MINOR 1 | 3 |
| VerdictGear.lua | GEAR_MINOR 2 | 4 |
| FeedPreview.lua | PREVIEW_MINOR 3 | 4 |
| Skin.lua | Skin 19 | Skin 20 |
| Widgets.lua | Widgets 33 | Widgets 34 |
| WidgetsSearchBox.lua | (new) | SEARCH_MINOR 1 |
| WidgetsLoading.lua | (new) | LOADING_MINOR 1 |
| WidgetsVirtualList.lua | (new) | VLIST_MINOR 1 |
| DebugLog.lua | DebugLog 25 | DebugLog 26 |
| DebugLogDiagnostics.lua | DIAG_MINOR 17 | 18 |
| DebugLogTiming.lua | (new) | TIMING_MINOR 1 |
| Options.lua | Options 41 | Options 42 |
| OptionsTabbed.lua | TABBED_MINOR 3 | 4 |
| OptionsScroll.lua | SCROLL_MINOR 13 | 14 |
| OptionsSkinPicker.lua | PICKER_MINOR 14 | 15 |
| OptionsSkinPickerQueue.lua | QUEUE_MINOR 3 | 4 |
| OptionsMedia.lua | MEDIA_MINOR 5 | 6 |
| IconBrowserSources.lua | IconBrowser 1 | IconBrowser 2 |
| IconBrowser.lua | BROWSER_MINOR 5 | 6 |

No cross-major skew: the copy is whole.

## Diffs (3d), before the copy

`diff -rq --strip-trailing-cr <scratch>/ext/LibKa0s libs/LibKa0s`: 17 files differ, the seven new files only in the
tag, plus the undeclared icons and `media/sounds/callout` (undeclared; no sounds line means none). Nothing only in the
addon. `diff -rq <scratch>/ext/testkit tests/_kit`: `README.md`, `framework.lua`, `inventory.lua`,
`mock_foreverdb.lua`, `run-automated-tests.sh`, `skin_switch.lua` differ; `foreverdb_loads.lua`, `perf_budget.lua`,
`test_foreverdb_loads.lua` only in the tag.

## Consumption (3e)

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)'` outside `libs/` and `tests/`: Env, Compat, Core, ForeverDB,
Bus, Lifecycle, DebugLog, Recipes, WaypointArrow, Launcher, Perf, Media, Skin, Widgets, Pool (`core/*Setup.lua`),
Options (`settings/OptionsSetup.lua`), Schema, Slash (`settings/`), Tooltip, TooltipBlock, Toast (`modules/`).
Not looked up: Stepper (new), Verdict, Feed, IconBrowser, Callout, Charts, Export, Glow, Item, Role, Sim, Export.
No host `W.SearchBox` today (the recipe list's search box is its own; `modules/RecipeList.lua`).

## Kit revision (3f)

`Kit.VERSION` 76 -> 78. Both payloads move together in one commit (the pairing rule).

## Contract delta (3g): moved majors x consumed majors

Read from the tag's `CHANGELOG.md` v1.136.0 and v1.137.0 blocks (*What a consumer owes*) and the `docs/api/` documents
they link:

- **ForeverDB 8, `vendorInfo`'s `limited` (PL-LK-146, LibKa0s#146; CHANGELOG v1.137.0 line 10).** A contract change
  under an unchanged signature: a stacked vendor row with no `vlim` row now answers `limited = false`. TradeCraft's
  `modules/Classify.lua` `unlimitedVendor` reads `limited` and gets the corrected source category on the copy. This is
  a fix arriving, not a break; the host rework with its tests is the run's own item `PL-TC-146` (after
  `PL-R-TradeCraft`). Re-checked at the gate: any suite whose expectation is built on the old `limited`/`stock` is
  fixed in this commit only as far as green needs.
- **ForeverDB host stub parity (v1.136.0 lines 14, 36, 54; v1.137.0 line 42).** `tests/test_surface_parity.lua:80`
  checks the degraded ForeverDB table against the live one: the stub adds the creature lookups, `QuestsSourcingItem`,
  `ItemVendors` and the six scheduler members. **Blocker (stub parity), fixed in this commit.**
- **DebugLog 26 (v1.137.0 line 134).** A console degradation stub gains `CancelReport` (a no-op answering 0);
  `tests/test_surface_parity.lua:21`. **Blocker, fixed in this commit** if the parity case goes red.
- **Options 42 (v1.137.0 line 92).** A degraded Options stub checked with `assertSurfaceParity` adds `ViewSwitch` and
  `ForgetTabs`; `tests/test_surface_parity.lua:26`. **Blocker, fixed in this commit** if red.
- **Kit 78 inventory (v1.137.0 line 50).** `{ name = "test_foreverdb_loads", dir = "tests/_kit/" }` joins
  `tests/run.lua`'s suite list (the kit inventory goes red without it). **Blocker, fixed in this commit.**
- **Widgets 34, `W.SearchBox` debounce.** Not consumed (no host search box on `W.SearchBox`); nothing moves.
- **Skin 20, `Skin:Repaint` paints only shown frames.** The host repaints through `NS.SkinRepaint` and
  `OnLooksChanged`; any suite that hides a frame, switches the skin and reads the hidden frame's paint fires `OnShow`
  first or calls `Skin:PaintPending(owner)`. Measured at the gate.
- `__Attach*` sites in the host: none (`grep -rn '__Attach[A-Za-z]*' --exclude-dir=libs --exclude-dir=_kit`).

## Span (3h)

The vendored walk from the store's horizon (2026-12-04) lists `v1.125.0` as unrecorded; it is the scaffold's first
adoption (`3095787`), the base named on line 1 of `2026-12-04-v1.127.0/01_DELTA.md`, settled in
`2026-12-09-v1.130.0/01_DELTA.md:130`. No span bundle owed.

## Icons (3i) and whole-folder test assumptions (3j)

- `LibKa0s icons:` kept as is (CLAUDE.md line 52, directly under the provenance line): add, cart, chevron-down,
  chevron-left, chevron-right, chevron-up, clear, close, confirm, copy, dash, expand, external-link, info, lock,
  minimise, move, reset, settings, task, transfer, unlock, volume-high. The tag's `docs/releasing.md` diff against
  v1.135.0 adds no library-drawn name; nothing new is drawn in this commit. No `LibKa0s sounds:` line: none ship.
- `grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests` (outside `_kit`): `tests/test_recipe_tree.lua:600` opens only the
  marks the tree names (declared art), not the catalog; no blocker.
- `__releaseChrome` mirrors: none.

## After the copy (measured at the gate)

The four blockers above went red as predicted and are fixed in the re-vendor commit, beside the payload and the
provenance line; two more cases moved and are listed:

- `tests/test_surface_parity.lua` DebugLog case: the stub lacked `CancelReport` and the five `DebugLogTiming` members
  (`OpenTimer`, `TimingNote`, `TimingSection`, `Timings`, `WatchLongFrames`). Added to `core/DebugLogSetup.lua`.
- Options case: `ForgetTabs` and `ViewSwitch` added to the load-completing stub in `settings/OptionsSetup.lua`.
- ForeverDB case: 23 members (7 / 7.1 creature lookups, `QuestsSourcingItem`, `ItemVendors`, the 8.2.1 scheduler)
  added to `core/ForeverDBSetup.lua`, answering the Degradation section of `docs/api/ForeverDB/version-8.2.1-docs.md:835`.
- `tests/run.lua`: `{ name = "test_foreverdb_loads", dir = "tests/_kit/" }` wired (3 new cases, green: no own load).
- `tests/test_classify.lua` (`Sources lists every source ...`): the vendor's `stock` is now `vlim`'s count (the kit
  fixture's 2) where it read `vendx`'s purchase stack (5); the expectation and one message re-pinned. This is the
  `vendorInfo` contract change arriving; the host rework stays `PL-TC-146`.
- `tests/test_disabled.lua` (`disabled 2-3`): the library's ForeverDB load-scheduler frame
  (`ForeverDBLoad.lua:301`) hears `PLAYER_ENTERING_WORLD` from file load until it first fires, and the suite's
  bring-up never fired it, so it read as a survivor of the stand-down. `bringUp` now fires `PLAYER_ENTERING_WORLD`
  once on that frame and on the stepper's idle frame when either still listens, as it already fires
  `PLAYER_LOGIN` on the skin library's EllesmereUI retry frame. No host code changed for it.

Skin 20 (`Repaint` paints shown frames only) moved no case: the kit's `skin_switch.lua` paints what is pending.
