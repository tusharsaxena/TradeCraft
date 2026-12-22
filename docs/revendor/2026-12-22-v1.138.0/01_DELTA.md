Delta: LibKa0s v1.137.0 -> v1.138.0

The payload is the LibKa0s tag `v1.138.0` (commit `7ad5fbc1`), a **local** tag cut on the library's run branch
`feat/2026-12-21-is-redesign-lk140` (Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/`, item
`IR-RV-TradeCraft`). Extracted with `git -C ../LibKa0s archive v1.138.0 LibKa0s testkit tools | tar -x`.

## Base (3a, 3b)

- `grep -n 'Bundles' CLAUDE.md` before the copy:
  `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.137.0 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `0744f12` (PL-RV-TradeCraft: re-vendor LibKa0s v1.137.0).
  Its CLAUDE.md names v1.137.0 and its parent's names v1.135.0. The two agree, so the base is **v1.137.0**.
- Step 0 for this addon: the newest single-tag bundle is `2026-12-20-v1.137.0`, line 1 base v1.135.0, and the
  provenance before `0744f12` was v1.135.0: `ok`. No base correction.
- 3b: before the copy the payload matched v1.137.0 (`diff -rq --strip-trailing-cr` of a v1.137.0 extract against
  `libs/LibKa0s` and `tests/_kit`: only the pruned `media/sounds/callout` and the undeclared icons differ).
- 3h: no tag vendored without a bundle; no span bundle owed.

## Per-file minors (3c): `LibKa0s.xml` and `LibKa0sForever.xml` at v1.138.0, the files that moved

| File | Old | New |
|---|---|---|
| CoreIcon.lua | (new) | local ICON_MINOR = 1 |
| TooltipBlock.lua | local MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 3 | local MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 4 |
| TooltipBlockRoles.lua | (new) | local ROLES_MINOR = 1 |
| FeedModel.lua | local MODEL_MINOR = 8 | local MODEL_MINOR = 9 |
| FeedRow.lua | local ROW_MINOR = 8 | local ROW_MINOR = 9 |
| WaypointArrowProvider.lua | (new) | local PROVIDER_MINOR = 1 |
| SkinPaintExtras.lua | local EXTRAS_MINOR = 19 | local EXTRAS_MINOR = 20 |
| SkinPaintTitle.lua | (new) | local TITLE_MINOR = 1 |
| SkinPaintControls.lua | local CONTROLS_MINOR = 21 | local CONTROLS_MINOR = 22 |
| SkinEUI.lua | local EUI_MINOR = 5 | local EUI_MINOR = 6 |
| Widgets.lua | local MAJOR, MINOR = "LibKa0s-Widgets-1.0", 34 | local MAJOR, MINOR = "LibKa0s-Widgets-1.0", 35 |
| WidgetsReorder.lua | local REORDER_MINOR = 7 | local REORDER_MINOR = 8 |
| WidgetsAutocomplete.lua | local AUTOCOMPLETE_MINOR = 8 | local AUTOCOMPLETE_MINOR = 9 |
| WidgetsHeader.lua | local HEADER_MINOR = 7 | local HEADER_MINOR = 8 |
| WidgetsReorderPool.lua | (new) | local POOL_MINOR = 1 |
| WidgetsVirtualBand.lua | (new) | local BAND_MINOR = 1 |
| Export.lua | local MAJOR, MINOR = "LibKa0s-Export-1.0", 1 | local MAJOR, MINOR = "LibKa0s-Export-1.0", 2 |
| ExportWindow.lua | local WINDOW_MINOR = 2 | local WINDOW_MINOR = 3 |
| DebugLog.lua | local MAJOR, MINOR = "LibKa0s-DebugLog-1.0", 26 | local MAJOR, MINOR = "LibKa0s-DebugLog-1.0", 27 |
| DebugLogDiagnostics.lua | local DIAG_MINOR = 18 | local DIAG_MINOR = 19 |
| Options.lua | local MAJOR, MINOR = "LibKa0s-Options-1.0", 42 | local MAJOR, MINOR = "LibKa0s-Options-1.0", 43 |
| OptionsFlow.lua | local FLOW_MINOR = 4 | local FLOW_MINOR = 5 |
| OptionsIdSuggest.lua | local SUGGEST_MINOR = 2 | local SUGGEST_MINOR = 3 |
| OptionsIdList.lua | local IDLIST_MINOR = 9 | local IDLIST_MINOR = 10 |
| OptionsTabbed.lua | local TABBED_MINOR = 4 | local TABBED_MINOR = 5 |
| OptionsScroll.lua | local SCROLL_MINOR = 14 | local SCROLL_MINOR = 15 |
| OptionsNav.lua | local NAV_MINOR = 7 | local NAV_MINOR = 8 |
| OptionsIconChooser.lua | local CHOOSER_MINOR = 2 | local CHOOSER_MINOR = 3 |
| IconBrowserWindow.lua | local WINDOW_MINOR = 3 | local WINDOW_MINOR = 4 |
| ForeverDB.lua | local MAJOR, MINOR = "LibKa0s-ForeverDB-1.0", 8 | local MAJOR, MINOR = "LibKa0s-ForeverDB-1.0", 10 |
| ForeverDBCreatures.lua | local CREATURES_MINOR = 2 | local CREATURES_MINOR = 3 |
| ForeverDBLoad.lua | local LOAD_MINOR = 1 | local LOAD_MINOR = 2 |
| Recipes.lua | local MAJOR, MINOR = "LibKa0s-Recipes-1.0", 2 | local MAJOR, MINOR = "LibKa0s-Recipes-1.0", 3 |
| RecipesForever.lua | local DATA_MINOR = 1 | local DATA_MINOR = 2 |

New: six Lua files (above) and the aggregate `LibKa0sForever.xml`. No new major. No cross-major skew.

## Both diffs (3d)

After the copy and before the prune, `diff -r --strip-trailing-cr` of the extract against `libs/LibKa0s` and
`tests/_kit` was empty for both. After the prune the only differences are `Only in <extract>/LibKa0s/media/icons`
(undeclared icons) and `Only in <extract>/LibKa0s/media/sounds` (no `LibKa0s sounds:` line). Nothing was removed upstream.

## Kit revision (3f)

`Kit.VERSION` 78 -> 81 (79: mask textures; 80: the Forever opt-in in `vendor_sync.lua`; 81: stepped diagnostics).
Both payloads move in one commit, per the pairing rule.

## Consumption (3e)

The addon looks up these majors outside libs/ and tests/: Bus, Callout, Charts, Compat, Core, DebugLog, Env, Export,
Feed, ForeverDB, IconBrowser, Item, Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes, Role, Schema, Sim, Skin,
Slash, Stepper, Toast, Tooltip, TooltipBlock, Verdict, WaypointArrow and Widgets
(`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)'`). It has no `__Attach*` site outside libs/_kit (0 hits).

## The Forever data opt-in (LibKa0s#153, kit 80)

`LibKa0s forever: yes.` sits directly under the `LibKa0s icons:` line. There is no `LibKa0s sounds:` line. The six
Forever files stay, and `TradeCraft.toc` lists `libs\LibKa0s\LibKa0sForever.xml` directly after `libs\LibKa0s\LibKa0s.xml`.
`prune-icons.lua` printed `declares LibKa0s forever: yes.; the Forever data files stay`.

## Blockers (3g, 3j), fixed in the re-vendor commit

1. **The runners read `LibKa0s.xml` alone** (CHANGELOG v1.138.0, *What a consumer owes* under #153). `tests/run.lua`,
   `tests/loader.lua`, `tests/test_loadorder.lua` and `tests/test_locale.lua` now read `Loader.libKa0sFiles()`, which
   returns both aggregates. Without that, the ForeverDB and Recipes majors are undefined headless.
2. **Degraded stubs fell short of the live surface** (`Kit.assertSurfaceParity`):
   - `settings/OptionsSetup.lua` gains a no-op `KeepProbe` (`docs/api/Options/version-43.…-docs.md:27`);
   - `core/ForeverDBSetup.lua` gains `IndexReady` -> `false, "missing"`, plus `ItemSourceCounts` and `WithdrawLoad`
     -> nil, per `docs/api/ForeverDB/version-10.3.2-docs.md:1003` (*Degradation*);
   - `core/RecipesSetup.lua` gains `IndexStep` / `IndexReady` -> `true, nil` (no data file counts as a built index) and
     `StartIndexing` -> nil (`docs/api/Recipes/version-3.2.1-docs.md:25-27`).
3. **Three frame-budget byte ceilings** in `tests/perf_budgets.lua` (`lua tests/perf.lua` exited 1). I bisected by
   swapping v1.137.0 files into a scratch copy. `ForeverDBLoad.lua` 2 (#155 keeps each `RequestLoad` waiter with its host)
   moves `shopAddFirst` from 1476 to 1620 bytes. `ForeverDB.lua` 10 (#157 builds `ItemSources` by kind) moves
   `treeDetailsFold` from 43404 to 46956 and `trackerRecheck11` from 119441 to 122929. API counts, frames and loads did not move.
   The CEILs were re-pinned by the file's own rule (measured + 2%, bytes rounded up to 100): 1700, 47900, 125400.

No 3g host-member contract change (there are no `__Attach*` sites). 3j: `tests/test_recipe_tree.lua:600` opens only
the icons its marks name, and all of them are declared. There is no whole-catalog loop and no `__releaseChrome` mirror.

## Icons (3i)

`LibKa0s icons:` is unchanged (23 Open Iconic names, decided in earlier bundles). Prune: icons kept 25 files (the 23 TGAs
plus the set's license and credits) and removed the undeclared ones; sounds none (362 Callout pack files removed).
