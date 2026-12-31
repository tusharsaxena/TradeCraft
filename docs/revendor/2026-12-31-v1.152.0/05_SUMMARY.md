# Summary: LibKa0s v1.151.1 -> v1.152.0

- **Base:** v1.151.1, from the provenance line. Options 46, OptionsWidgets 52, WidgetsSaveBox 3, OptionsSaveBox gone. Test kit 84,
  unchanged.
- **Taken out:** what `01_DELTA.md` lists under *What this addon owed*.
- **Adopted, declined, skipped:** nothing.
- **Declarations:** no TOC line and no README credit changed.
- **Gate:** WoW Forever, the one client. `lua tests/run.lua` 1148 passed, 0 failed, 1 skipped, sharded and serial. `luacheck` 0/0
  in 148 files. `tests/perf.lua`: 38 budget checks, 0 over. The category seed's gate passes. Two functions of
  `modules/Tooltip.lua` were above complexity 15 before this step and are not touched by it.
