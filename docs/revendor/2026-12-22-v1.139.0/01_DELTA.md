Delta: LibKa0s v1.138.0 -> v1.139.0

The payload is the LibKa0s tag `v1.139.0` (commit `d4f23162`), a **local** tag cut on the library's run branch
`feat/2026-12-22-ir-followups` (Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/`, item `FU-RV-TradeCraft`;
`git -C ../LibKa0s ls-remote --tags origin v1.139.0` prints nothing). Extracted with
`git -C ../LibKa0s archive v1.139.0 LibKa0s testkit tools | tar -x`.

## Base (3a, 3b)

- `grep -n 'Bundles' CLAUDE.md` before the copy:
  `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.138.0 (MIT).`
- `git log -1 --format=%h -- libs/LibKa0s tests/_kit` gives `ffe3d86` (IR-RV-TradeCraft: re-vendor LibKa0s v1.138.0).
  Its CLAUDE.md names v1.138.0 and its parent's names v1.137.0. The two agree, so the base is **v1.138.0**.
- Step 0 for this addon: the newest single-tag bundle is `2026-12-22-v1.138.0`, line 1 base v1.137.0, and the
  provenance before `ffe3d86` was v1.137.0: `ok`. No base correction.
- 3b: before the copy the payload matched v1.138.0 (`diff -rq --strip-trailing-cr` of a v1.138.0 extract against
  `libs/LibKa0s` and `tests/_kit`: only the pruned `media/icons` and `media/sounds` files differ).
- 3h: the walk lists one tag with no bundle of its own, v1.125.0. That is the tag the scaffold commit `3095787`
  (`/dev-copilot:wow-new-addon`, a first adoption, not a re-vendor) was born on, and it is recorded as the base on line 1
  of `2026-12-04-v1.127.0/01_DELTA.md`. No span bundle is owed, as in the earlier bundles.

## Per-file minors (3c): `LibKa0s.xml` and `LibKa0sForever.xml` at v1.139.0, the files that moved

| File | Old | New |
|---|---|---|
| TooltipBlock.lua | local MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 4 | local MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 5 |
| TooltipBlockRoles.lua | local ROLES_MINOR = 1 | local ROLES_MINOR = 2 |
| WidgetsReorder.lua | local REORDER_MINOR = 8 | local REORDER_MINOR = 9 |
| WidgetsReorderPool.lua | local POOL_MINOR = 1 | local POOL_MINOR = 2 |
| WidgetsVirtualBand.lua | local BAND_MINOR = 1 | local BAND_MINOR = 2 |
| ExportWindow.lua | local WINDOW_MINOR = 3 | local WINDOW_MINOR = 4 |
| ExportChat.lua | (new) | local CHAT_MINOR = 1 |
| OptionsTabbed.lua | local TABBED_MINOR = 5 | local TABBED_MINOR = 6 |

New: `ExportChat.lua` (listed in `LibKa0s.xml` after `ExportWindow.lua`). No new major, nothing removed upstream, no
cross-major skew. `LibKa0sForever.xml` and its files did not move.

## Both diffs (3d)

After the copy and before the prune, `diff -r --strip-trailing-cr` and `diff -rq` (bytes) of the extract against
`libs/LibKa0s` and `tests/_kit` were empty for both. After the prune the only differences are
`Only in <extract>/LibKa0s/media/icons` (undeclared icons) and `Only in <extract>/LibKa0s/media/sounds` (no
`LibKa0s sounds:` line). No file was deleted from `libs/` against the diff.

## Kit revision (3f)

`Kit.VERSION` 81 -> 81 (the kit did not move in this range). Both payloads were still copied whole in one commit, per
the pairing rule.

## Consumption (3e)

Unchanged from v1.138.0: Bus, Callout, Charts, Compat, Core, DebugLog, Env, Export, Feed, ForeverDB, IconBrowser, Item,
Launcher, Lifecycle, Media, Options, Perf, Pool, Recipes, Role, Schema, Sim, Skin, Slash, Stepper, Toast, Tooltip,
TooltipBlock, Verdict, WaypointArrow and Widgets (`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)'`, outside
libs/ and tests/). Of the moved majors the addon reaches TooltipBlock (`modules/Tooltip.lua`), Widgets' `ReorderPool`
(`settings/PageMatsBar.lua:355`, no new option passed), Options and Export. It has no `__Attach*` site outside
libs/_kit (0 hits) and no `__releaseChrome` mirror.

## Blockers (3g, 3j), fixed in the re-vendor commit

1. **The degraded Options stub fell short of the live surface** (CHANGELOG v1.139.0, OptionsTabbed 6, *What a consumer
   owes*; `docs/api/Options/version-43.5.48.5.7.3.10.19.6.2.4.22.4.15.8.5.8.9.15.4.1.2.6.3-docs.md:39`).
   `tests/test_surface_parity.lua` went red after the copy: `KeepDefer is missing (live: function); KeepOwn is missing
   (live: function)`. `settings/OptionsSetup.lua` now gives the stub `KeepOwn` -> `false` and `KeepDefer` -> a `part`
   that runs its fill now, a no-op `done` and `false` (the library's own answer outside a kept body, docs :3074-3075).

No suite pins a TooltipBlock, Widgets, Export or OptionsTabbed minor or `MODULES` set; the Export stub parity case
stayed green. No host-member contract change (no `__Attach*` sites). 3j: unchanged since v1.138.0, no whole-catalog loop.

## Icons (3i)

`LibKa0s icons:` is unchanged (23 Open Iconic names, decided in earlier bundles). `LibKa0s forever: yes.` stays under
it and `TradeCraft.toc` still lists `libs\LibKa0s\LibKa0sForever.xml` right after `libs\LibKa0s\LibKa0s.xml`. The prune
kept the declared icons and removed the 362 Callout sound-pack files (`sounds none`); no icon file changed in git.
