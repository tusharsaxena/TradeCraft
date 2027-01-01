# Execution plan

1. **SB-TC-01.** Both payloads whole, the prunes by `tools/prune-icons.lua`, the provenance line, and the two blockers of
   `01_DELTA.md` with their cases.
2. **SB-TC-02.** New category name on `O.SaveBox`, as an add box. Cases first (`tests/test_save_boxes.lua` over
   `tests/save_box_bench.lua`, 8 red before the change), then `nameBox` and `addCategory` in
   `settings/PageMatsBarItems.lua`, the Add button gone, the word Saved in `locales/enUS.lua`, the docs, and the smoke
   rows BAR-54 (new) and BAR-25 (reworded).
