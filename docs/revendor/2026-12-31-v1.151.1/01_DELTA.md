Delta: LibKa0s v1.151.0 -> v1.151.1

The payload comes from `git archive v1.151.1` (`9c695040`). The tag was local on this day: `git -C ../LibKa0s ls-remote --tags
origin v1.151.1` prints nothing. If it moves before it is pushed, this is a refresh (`06_REFRESH_1.md`).

## Base

`CLAUDE.md`'s provenance line named v1.151.0, and so does the last commit that touched a payload (`509a885`). The newest
bundle (`2026-12-31-v1.151.0`) ends there. Every tag vendored since the store began has a bundle, so no span bundle is owed.

## Payload before the copy

- `diff -r --strip-trailing-cr` of the v1.151.0 tag's `testkit/` against `tests/_kit/`: empty.
- `diff -rq --strip-trailing-cr` of its `LibKa0s/` against `libs/LibKa0s/`: only undeclared icons and sounds are missing here.

Nothing had forked. After the copy and before the prune, `diff -r` of both payloads against the v1.151.1 tag was empty, bytes
included.

## Per-file minors

`diff -rq` of the two tags' payloads names four files.

| File | Old | New |
|---|---|---|
| `Options.lua` | 44 | 45 |
| `OptionsWidgets.lua` | 50 | 51 |
| `OptionsSaveBox.lua` | 1 | 2 |
| `WidgetsSaveBox.lua` | 1 | 2 |

The test kit stays at revision 84, byte for byte. No load list moved.

## Contract changes under the majors this addon looks up

`LibKa0s-Options-1.0` (`settings/OptionsSetup.lua:16`) and `LibKa0s-Widgets-1.0` (`core/WidgetsSetup.lua:10`) moved, and both
are looked up here. Read from the two versions' API documents and the library's `CHANGELOG.md` block.

- **`applyDefault` answers exactly `false` for a row it left alone** (Options 45). `settings/OptionsSetup.lua:25` returns
  `NS.ApplyDefault(row)`, which is the schema library's own answer, so it already does.
- **`O.DropSaveDrafts(rows)` goes by place.** This addon calls it with no argument (`core/TradeCraft.lua:186`), which still
  forgets everything.
- **`"justSaved"` belongs to the key and not to the box** (WidgetsSaveBox 2). `tests/test_save_boxes.lua` expects the green over
  the tab's redraw and holds. No case expects `"saved"` inside the two seconds.
- **Pinned minors:** no suite of this addon pins any of the four.

## Blockers

None. There are no `__Attach*` calls and no `__releaseChrome` mirror here, and the library-absent stub needs no new member.

## Declarations

- **Icons:** the line is kept. The release draws no new icon.
- **Forever:** `yes.` kept. `core/ForeverDBSetup.lua:18` and `core/RecipesSetup.lua:14` read the Forever-only majors, and
  `TradeCraft.toc:31` names `LibKa0sForever.xml` right after `LibKa0s.xml`.
