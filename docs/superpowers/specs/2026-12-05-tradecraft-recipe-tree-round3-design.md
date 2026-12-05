# Ka0s TradeCraft — Recipe Tree, round 3

Status: approved by the owner on 2026-12-05. They answered the mockup board
https://claude.ai/artifact/CkmxkwaoRXLuPKjoV23Y9N (artifact 5f31373d-499a-4b90-88b7-8c3eb394e6a1) with "remove that
icon; go with your recommendation for all others". This amends the window redo spec
(`2026-12-04-tradecraft-window-redo-design.md`) and the v0.2.0 spec; anything not changed here still applies.

## Intent

The owner's third in-game look:
- the skill bar still doesn't match ItemTree's;
- the card needs the item's icon;
- the ↗ mark should always show;
- the reagent card's long, plain source list should become a proper list view like the Mats tree's.

With **Sources** and **Used in** tabs on the reagent card, the separate Mats tree window has no job left and is retired.

## Decisions (owner-approved)

1. **The ⇄ swap mark is removed** from the Recipe Tree's title bar. Its "Open in the other tree" job ends with the Mats tree
   (decision 7). The title-bar marks become: shop, collapse (decision 5), dock, lock, settings, close.
2. **The skill bar matches ItemTree's** (mockup board "The skill bar, matched to ItemTree"):
   - **Frame:** a 1 px dark border round the whole bar, an outer edge in the skin's border colour, and a 1 px dark line
     between segments.
   - **Segments:** each one gets a gloss, lighter at the top and darker at the bottom (an overlay texture or gradient,
     drawn from skin tokens; no literal colours where a token exists).
   - **Marker:** a white needle, about 3 px wide, with a small triangle above and below the bar and a soft glow. It is
     taller than the bar.
   - **Labels:** the thresholds and "You: N" sit under the bar as today.
3. **The card header has the item's icon.** A 44 px square icon (the item's, or the crafted item's for a recipe) sits to
   the left of the name and its sub-line. That is the craft counts on the recipe card, and the need line on the reagent
   card. The skill bar is not beside the icon; it stays in the Skill section, full width.
4. **The ↗ mark on every row is always visible.**
   - At rest it is desaturated and dimmed, as the header band's mark is.
   - Under the pointer (row hover or mark hover) it shows at full colour with a light glow, matching the title-bar marks'
     hot state.
   - Clicking a row's ↗ selects that reagent and opens its **Used in** tab (decision 6).
   - Its tooltip reads "Show where it's used".
5. **Window:**
   - 820 px wide, docked and floating. The tree pane stays 330 px; the right pane is 490.
   - The right pane is visibly separate: a darker panel fill, behind a black divider with a hairline in the skin's border
     colour.
   - **Collapse mark:** a new title-bar mark folds the right pane away, and the window shrinks to the tree pane (about
     340 px). Clicking it again brings the pane back.
   - The fold is remembered per character (a char-scope schema row, drawn by no control). Selecting a row while folded
     does not unfold it.
   - Docking keeps the window's left edge on the host either way.
6. **The reagent card:**
   - **Layout:** the icon header (decision 3), then two tabs, **Sources** (the default each time a reagent is selected)
     and **Used in**, each with its count. Under the tabs is a list in the Mats tree's style: a column header (the
     `SortHeaderBar` look), `ListRow` stripes and hover, rows 24 px high, scrolling inside the pane, and a one-line footer
     hint.
   - **Sources:**
     - A folding header band per source kind: Drops, Vendors, Gathering nodes, Crafted, Other; only the kinds present.
       The band shows its count.
     - Then rows with columns Source, Zone and Chance. A vendor row puts its price in the Chance column. A row with no
       chance known leaves it blank.
     - Drops are sorted by chance, highest first.
     - Each row's tooltip shows the source's name, its type, level and zone where known, the drop chance or price, and
       the nearest spot when known, then a hint line.
     - Clicking a row sets a waypoint through the existing waypoint seam where a location is known; Shift+click links
       the reagent.
   - **Used in:** the Mats tree's list moved here.
     - Columns: Recipe (icon and name), Uses, Status (Known in the good colour, Not learned muted), Can.
     - Same sort as the Mats tree.
     - Each row's tooltip is the game's item tooltip for the crafted item, then TradeCraft's need line and a hint.
     - Clicking a row opens that recipe in the Recipe Tree; Shift+click links it.
   - **The recipe card gets no tabs.** It keeps Skill, Skill-up chance, Use and Cost under the new icon header.
7. **The Mats tree window is retired.**
   - `modules/MatsTree.lua`, its window, its constants and its settings rows go. A stored setting that only it read is
     dropped by a migration.
   - Every caller moves to the Recipe Tree:
     - **Mats bar click:** a slot click opens the Recipe Tree showing that mat as the tree's only header band, with the
       card on Used in. Clicking a recipe there opens its full tree.
     - **`/tc` verbs and the launcher:** what opened the Mats tree now opens that view. A verb whose only purpose was the
       Mats tree stays as an alias, never a dead verb.
     - **TreeNav history (back/forward):** kept where it still has a meaning (stepping between items shown), removed
       otherwise.
     - **The row menu:** its "Open in Mats tree" entry becomes "Show where it's used".
   - The smoke rows, test suites and docs for the Mats tree are retired or rewritten, not left stale.

## Non-goals

- No version bump without the owner's word.
- No data copied from other addons.
- ItemTree is the look reference only.

## Left to the builder

- **Library calls:** `Skin.SortHeaderBar`, `ListRow`, the tab widget (the options tabs' or `HeaderButtons`-style flat
  tabs, whichever LibKa0s offers for a window).
- **Bar textures:** the gloss and needle textures, from the vendored media or plain textures with gradients.
- **Files and storage:** file splits within the size bands, the collapse row's path and the migration shape.
- **Mapping the data:** how ForeverDB source records map to the Sources kinds.
