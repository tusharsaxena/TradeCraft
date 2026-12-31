# Delta: LibKa0s v1.151.1 -> v1.152.0

2026-12-31. The tag is local, not on GitHub. `git -C ../LibKa0s rev-parse 'v1.152.0^{commit}'` prints
`91c9a84ebf0be5514cc4064ef49c265c5ed29db3`. Neither v1.151.0 nor v1.151.1 was published either.

## Base

`CLAUDE.md`'s Bundles line named v1.151.1, and so did it at the last commit that touched either payload (`df979d7`).
`diff -rq` of the v1.152.0 tag against both payloads named the files below and nothing else but what this addon prunes, so
nothing had forked. No span bundle is owed.

## Per-file minors

| File | Old | New | Here |
|---|---|---|---|
| `LibKa0s/Options.lua` | 45 | 46 | Copied |
| `LibKa0s/OptionsWidgets.lua` | 51 | 52 | Copied |
| `LibKa0s/OptionsSaveBox.lua` | 2 | none | Deleted |
| `LibKa0s/WidgetsSaveBox.lua` | 2 | 3 | Copied |

`LibKa0s.xml` moved with them: it no longer loads `OptionsSaveBox.lua`. The test kit is the same, at revision 84. The bytes
come from the tag by `git archive`.

## Contract changes

From the library's `CHANGELOG.md`, block v1.152.0: `O.SaveBox`, `O.SaveBoxState`, `O.DropSaveDrafts`, `row.saveBox` and
`row.draftKey` are gone, and a text row is AceGUI's own box again. The owner ruled the save box off the settings pages on
2026-12-31; it stays in an addon's own windows (`W.SaveBox`).

## What this addon owed

- New category name (`settings/PageMatsBarItems.lua`) is an AceGUI box with its own Add button beside it, the code before
  SB-TC-02. The locale's `Saved` went with the save box.
- `core/TradeCraft.lua` `reloadProfile` no longer calls `O.DropSaveDrafts`, and the library-absent stub loses its three members.
- `tests/test_save_boxes.lua`, its bench `tests/save_box_bench.lua` and one case of `tests/test_database.lua` are deleted.
- Smoke row BAR-54 is retired. BAR-25 has its earlier words back and a blank Result.

## Declarations

- **Icons:** the line is kept.
- **Forever:** `yes.` is kept.
- **Sounds:** no line, so no voice packs.
