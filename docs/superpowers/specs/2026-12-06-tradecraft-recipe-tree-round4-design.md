# TradeCraft — Recipe Tree round 4 (the owner's feedback on round 3)

Date: 2026-12-06. Branch `feat/2026-12-06-recipe-tree-round4`. A short design: the owner gave the
feedback with screenshots, ruled the one open question ("match the left pane") and said to build it.

## Intent

Round 3's Recipe tree worked but did not look like a Ka0s window on its right side, and a few marks
were either noisy or unexplained. Round 4 makes the card pane read as part of the same window, tidies
the marks and explains the recipe list's numbers.

## The feedback and what was built

| # | The owner said | Built |
|---|---|---|
| 1 | The right pane does not have the Ka0s look | The pane's own darker fill (`tc.paneBg`) is gone: the pane sits on the window's fill, as the tree pane does, behind round 3's divider and hairline (ruled: "match the left pane") |
| 2 | The big icon should show the tooltip | The card header's icon shows the item's game tooltip (`NS.Tooltip.ShowItem`: the crafted item, or the reagent); an enchant's recipe, which makes no item, shows the Ka0s line tooltip under its name |
| 3 | The skill indicator is very prominent but looks weird | A slim pin: a 2 px light needle, 1 px past the bar each side, outlined dark, under one caret on the bar's top edge. Round 3's second triangle and the glow either side are gone (with `tc.barNeedleGlow`) |
| 4 | Why does Chance show a copper value | The Sources column holds a drop's or node's chance and a vendor's price, so it is titled `Chance / Price` |
| 5 | Give the recipe card the Sources list's header and alternating rows | Each section head is a header band (`tc.headerBg`, `C.CARD.BAND_H`), and each section's rows (gathered reagents, cost rows, totals) are `C.CARD.ROW_H` high and striped with the skin's list stripe, the first plain; every line keeps `C.CARD.PAD` px at both ends |
| 6 | Remove the ↗ icons from the tree view | The row ↗ mark and its 22 px go column are gone (with `tc.markGlow`); Ctrl-click and the row menu's first row still show where an item is used, and a reagent card's Used in tab lists it |
| 7 | Make the selected and the hovered row obvious | The rows draw their own hover (`tc.rowHover`, a neutral light) and selection (`tc.rowSel`, gold, with a `C.TREE.SEL_EDGE` px `tc.rowSelEdge` edge at its left, inset with a band); a selected row under the pointer shows both |
| 8 | Explain the numbers left of a recipe, with tooltips | Answered: they are the mats pips (`×N` craftable now, `a/b` reagents held in full of the total, `+N` craftable through sub-recipes). Each pip now explains itself in the Ka0s line tooltip (`NS.RecipeList.PipTip`); see 13 to 15 for where the second pass took it |

## The second pass (the owner's review of the build)

| # | The owner said | Built |
|---|---|---|
| 9 | The reopen tab should be a button on the right side of the Professions window, like SkillUp's, overlapping no other addon | `NS.TreeReopen` is a square button in the side-tab column: `Compat.EdgeColumn` lists every shown frame (the window's child or UIParent's, at most `SIDE_MAX` px each way) that starts on the window's right edge, and `TR.Slot` takes the column's size and spacing in the first gap that holds it, else under the last tab while the window's height allows, else round 3's place past the column. Rechecked once `SIDE_RECHECK` s after a show, for a tab another addon lays out late |
| 10 | Use a tree icon, the game's own, not a LibKa0s glyph | `C.RECIPE_TREE.SIDE_ICONS`: `Spell_Nature_ProtectionformNature`, a herb should it be missing, in the skin's icon edge |
| 11 | The yellow bar left of a section header looks weird | A band takes the selection's wash with no `tc.rowSelEdge` edge; plain rows keep it |
| 12 | Double-clicking the recipe's header should fold it too | The root band folds and unfolds on a double-click (the client's OnDoubleClick); a nested band already folds on its first click, so its double-click adds nothing |
| 13 | Show each reagent with a check or a cross and its count, colored | One line per reagent: the client's ready-check mark, the name, held/needed in `tc.pipFull` or `tc.pipPartial` (the tree's Have colors) |
| 14 | The tooltip anywhere on the recipe row, not just the number | The Blizzard row's own OnEnter / OnLeave are post-hooked once per pooled row (`HookScript`); the pip no longer takes the pointer |
| 15 | No commentary; the header is `<item name> (<x>/<y>)` | The title is `<recipe> (<pip>)` and the lines are the reagents alone; the four explaining strings left the locale |
| 16 | The split as thin as the window border, down to the footer, an equal gap each side | One 1 px `tc.paneHairline` (following `win.border`) centered in `C.TREE.SPLIT_GAP` px each side, from the header's top down past the action bar (`TreeChrome:BodyDrop`); R2's 2 px black divider and `tc.paneDivider` are gone |
| 17 | Remove the `- 1 +` stepper from the Recipe tree | The stepper is off the action bar (`C.TREE.STEP_W` with it); `View:SetQty` stays, so a tree opens at 1 |

## Approaches considered

- **The right pane (1).** (a) Drop the pane's own fill so it shows the window's fill, as the tree
  pane does; (b) re-skin the pane as a library `Inset`/`Card` box. The owner picked (a), "match the
  left pane". (b) would still read as a different surface from the tree pane.
- **Hover against selection (7).** (a) Keep `S.ListRow` for both and add an edge; (b) draw the hover
  and the selection from owner tokens, keeping `S.ListRow` for the stripe. Under Ka0s Default the
  library's hover and selection are both gold (.16 and .26), the very thing the owner could not tell
  apart, so (b): a neutral hover and a stronger gold selection with an edge. Builder's call.
- **The pip's tooltip (8, 14).** (a) A pip that takes the pointer's motion only
  (`SetMouseClickEnabled(false)`), so a click still reaches the Blizzard row under it; (b) a post-hook
  on the Blizzard row's own OnEnter / OnLeave. The first pass built (a). The owner then asked for the
  tooltip anywhere on the row, which only (b) gives: `HookScript` runs after the row's own scripts and
  writes no field, so it is the same post-hook kind as the list's OnShow hook (docs/taint.md).
- **The side button's slot (9).** (a) A fixed offset under the profession tabs; (b) read the column
  and take the first free slot. (a) collides with whatever another addon puts there (SkillUp's button
  sits just under the tabs), so (b). The button keeps the Ka0s icon edge, not the client's spellbook
  tab frame the other tabs wear (skinning). It carries no text label, so it never runs wider than
  the column. Builder's call.

## Constraints

- skinning-§7: an owner token for a hover, a selection or a stripe never defaults fainter than the
  library's `list.*` values and holds the floors. `tc.rowHover` is white at .16 (18 L* off Ka0s
  Default's window, 16 off a stripe) and `tc.rowSel` gold at .30 (9 L* off the hover); under every
  other skin they follow `list.hover` and `list.sel`, which the library holds to the floors.
- No Blizzard frame is written to: the pip, the icon's hit frame and the side button are our own;
  the recipe row is only post-hooked, and other addons' side tabs are only read.
- Nothing new is stored: round 4 adds no schema row and no migration.

## Left to the builder (decided in the build)

- The section gap went from 12 to 8 px now that each head is a band.
- The Use text, the Skill range note, the skill bar and the profit caption take no stripe.
- `L[">"]` (the go mark's glyph) left the locale with the mark.
