# Execution plan

One commit, R2-TC.

1. The payload whole, the provenance line, the prune by `tools/prune-icons.lua`.
2. Tests first, red without the change: `tests/test_fade.lua` (the windows the scale tooltip names),
   `tests/test_classify.lua` (a node known by its object id) and `tests/test_recipe_card_layout.lua` (its skill from ForeverDB,
   the list's, or none; every row invented).
3. `toolScale = TOOL_SCALE` in `settings/General.lua`, the object id at both `GatherNode` calls.
4. Docs, and smoke rows FADE-10 and CARD-22.
