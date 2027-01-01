# Candidates: LibKa0s v1.151.0 -> v1.151.1

None.

- **`row.saveBox = false`** (OptionsWidgets 51) is the one new surface. It is for a `dialogControl = "EditBox"` row inside a
  draft editor whose own Save stores everything. This addon has no such row and no draft editor.

Delivered by the copy alone, on New category name (`settings/PageMatsBarItems.lua`):

- the green edge lasts its two seconds when the tab is drawn again after the save;
- text typed after a profile change and before the next refresh is kept;
- a refresh that changes nothing makes no garbage.
