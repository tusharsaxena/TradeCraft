Delta: LibKa0s v1.150.0 -> v1.151.0

Item SB-TC-01 of the save box run (Ka0sAddonsCommonTasks `docs/2026-12-31-SAVE_BOXES/`). The payload comes from
`git archive v1.151.0` (`ac03634a`). The tag was local on this day: `git -C ../LibKa0s ls-remote --tags origin v1.151.0`
prints nothing. If it moves before it is pushed, this is a refresh (`06_REFRESH_1.md`).

## Base

`CLAUDE.md`'s provenance line named v1.150.0, and the newest bundle (`2026-12-30-v1.150.0`) ends at v1.150.0. No span bundle
is owed and no base needs correcting.

## Payload before the copy

`diff -rq --strip-trailing-cr` of the v1.150.0 tag against `libs/LibKa0s/`: only the undeclared icons and the voice packs are
missing here. `diff -r --strip-trailing-cr` of its `testkit/` against `tests/_kit/`: empty. Nothing had forked. After the copy, and
before the prune, both diffs against the v1.151.0 tag were empty.

## Per-file minors

`git -C ../LibKa0s diff --stat v1.150.0 v1.151.0 -- LibKa0s testkit tools` names five files.

| File | Old | New |
|---|---|---|
| `Options.lua` | 43 | 44 |
| `OptionsWidgets.lua` | 49 | 50 |
| `OptionsSaveBox.lua` | new | 1 |
| `WidgetsSaveBox.lua` | new | 1 |
| `LibKa0s.xml` | | loads the two new files |

The test kit stays at revision 84, byte for byte.

## Contract changes under the majors this addon looks up

`LibKa0s-Options-1.0` and `LibKa0s-Widgets-1.0` are both looked up here.

- **A `dialogControl = "EditBox"` row is a save box.** No row of this addon is one: `grep -rn dialogControl settings core
  modules` is empty.
- **A row's `set` now says whether it stored, and `d.get` of a parent path answers the settings table.** Both are read for
  text rows only, so neither is reached here.

## Blockers, fixed in this commit

- **A profile change, copy or reset owes `O.DropSaveDrafts()`.** `core/TradeCraft.lua`'s `reloadProfile` calls it first. Case:
  `tests/test_database.lua`.
- **The library-absent stub** lacked the three new members, and `tests/test_surface_parity.lua` said so. `SaveBox` and
  `SaveBoxState` answer nil, `DropSaveDrafts` does nothing.

No suite pins an Options or OptionsWidgets minor. Both load lists (`tests/run.lua`, `tests/loader.lua`) are read from
`LibKa0s.xml`, so neither needed a new name.

## Declarations

- **Icons:** the line is kept. The save box's check mark is `confirm`, which is declared.
- **Forever:** `yes.` kept; `TradeCraft.toc` names `LibKa0sForever.xml` right after `LibKa0s.xml`.
