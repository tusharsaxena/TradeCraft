# Candidates: LibKa0s v1.145.0 -> v1.148.0

Read from the library's `CHANGELOG.md` blocks v1.146.0 to v1.148.0 and the API documents of the moved majors.

## Delivered by the copy alone

- A composed row's tooltip says its default at the hover (LibKa0s#168).
- The recipe index and ForeverDB's vendor index are built once for every Ka0s addon in the client (LibKa0s#165).
- The complexity suite counts a loop whose header spans lines (kit revision 83, LibKa0s#170).

## Candidates

| Surface | What it is | Files here | Kind |
|---|---|---|---|
| `FadeRows{ toolScale = true }` (LibKa0s#167) | Tool window scale: one size for the debug console, copy, perf panel and skin picker windows | `settings/General.lua`, `defaults/Profile.lua`, `locales/enUS.lua` | Additive |
| ForeverDB `Readable`, `DescribeSources`, `ChanceText`, Recipes `GatherKind` (LibKa0s#144) | One set of rules for an item's source rows, a node's gathering skill and a chance's words | `modules/Classify.lua`, `core/Format.lua`, `core/WaypointSetup.lua`, `modules/RecipeCard.lua` | Replaces a local copy |
| `Kit.assertDegradation` (kit revision 83) | What a library-absent stub answers | `tests/test_surface_parity.lua` | Additive |
| Charts `ctx:renderHeatmap` (LibKa0s#169), Export `marker` and `scale` (LibKa0s#171) | A heatmap; a strip on sample exports | none | Majors not looked up |
| Verdict `questItems` (DropWatcher#26) | A kind for a quest item that can be traded | none | Major not looked up |
| TooltipBlock `Header`, `Gap`, `Hint` (v1.146.0, v1.147.0) | The shape of a block added to the game's tooltip | `modules/Tooltip.lua` | Additive |
