# Candidates: LibKa0s v1.150.0 -> v1.151.0

One, and it was decided before the re-vendor (standard v2.154.0, options-ui-§36; the owner's ruling of 2026-12-31).

- **`O.SaveBox`** (OptionsSaveBox 1; `docs/api/Options/version-44.5.50.5.7.3.10.19.6.2.4.23.5.15.8.5.8.10.16.4.1.2.6.3.1.2.1-docs.md`)
  for the one AceGUI edit box this addon makes itself: `settings/PageMatsBarItems.lua`'s New category name. It is an add box,
  and the Add button beside it goes.

Not candidates:

- **Show a mat, Hide a mat and Move a mat** (`O.IdList`, the same tab). The library makes and draws them, each a lookup with
  its own Add button and suggestion list, and v1.151.0 leaves `OptionsIds.lua` and `OptionsIdList.lua` as they were.
- **The Profiles page's box** is drawn by AceConfigDialog from AceDBOptions' table.

`W.SaveBox` has no use here: no window of this addon's own holds a text box.
