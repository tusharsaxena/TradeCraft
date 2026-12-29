# Candidates: LibKa0s v1.148.0 -> v1.149.0

Read from the library's `CHANGELOG.md` block v1.149.0.

## Delivered by the copy alone

- Same-named nodes and chests carry their samples added up (LibKa0s#177).

## Candidates

| Surface | What it is | Files here | Kind |
|---|---|---|---|
| `FadeRows{ toolScale = { windows, masterScale } }` (LibKa0s#179) | The scale tooltip names this addon's own windows | `settings/General.lua` | Additive |
| Verdict host `debugEnabled` (LibKa0s#175) | No debug line is built while logging is off | none: no verdict host | Additive |
| `GatherNode(name, id)` (LibKa0s#176) | A node's kind and skill from ForeverDB by its object id | `modules/Classify.lua`, `modules/RecipeCard.lua` | Additive |
| Charts `opts.valueW` (LibKa0s#178) | A wider value column on a bar section | none | Additive |
