# Ka0s TradeCraft — window redo (after v0.2.0)

Status: approved by the owner on 2026-12-04 ("looks good - go ahead and build"). They approved the
mockup board https://claude.ai/artifact/SR1suibHMDKHMUfdYiZufC (artifact
cdcedb9f-bd21-422d-9c15-78a0ebceb1e7). This amends the v0.2.0 spec
(`2026-12-04-tradecraft-v0.2.0-design.md`); anything not changed here still applies.

## Intent

The owner's second in-game look found that the Recipe Tree, its card and the tracker still don't read
as Ka0s windows. Text overlaps in the tree, and the TradeCraft tooltip block is too spammy. They
also asked for far more mats bar settings, plus a whitelist, a blacklist and category reassignment.
This round fixes the look, removes the noise and makes the bar configurable.

## Decisions (owner-approved)

1. **One width.** The Recipe Tree is 720 px wide when docked and when floating. The tree pane is
   330 px and the card pane takes the rest, in both placements. Docked, it takes the Professions
   window's height; floating keeps its own height.
2. **Header bands, Character Ledger style.** The recipe root row, and every crafted reagent that
   has children, draws as a header band:
   - the fill is `list.header.bg`, with no hairline;
   - a fold chevron sits at the left;
   - the name uses the `heading` text token;
   - the craft count (`×N`) and the marks sit at the right.

   The reference is `CharacterLedger/modules/Blocks.lua` `buildHeader` and `cl.headerBg`, which
   follows `list.header.bg`. A click anywhere on the band folds or unfolds it (Ctrl-click and
   right-click keep their v0.2.0 meanings). A nested band is indented by its depth.
3. **No inline sub-text in tree rows.** The grey "Gathered · Herb" or "Made by …" under a row's name
   is removed; the Source column says it, and the detail moves to the tooltip. A row's name is
   bounded by the columns, so nothing overlaps at any width.
4. **The "open in the other tree" mark gets its own column.** A fixed 22 px column at the far right
   of every row and band holds the ↗ mark.
   - On a row it shows only while the pointer is on that row.
   - On a header band it is always visible, like Character Ledger's header marks.
   - It never sits over the name or the Source text. Hovering a header no longer shows "Mats tree"
     text over the name.
5. **The recipe card in ItemTree's layout.**
   - **Title block:** the recipe name in gold at a larger size, then the craft-counts line, muted.
   - **Sections:** each opens with a gold heading (`heading` token): Skill, Skill-up chance, Use,
     Gathered, Cost. There are 12 px between sections.
   - **Skill bar,** matching the owner's reference image:
     - four segments, orange, yellow, green and gray, sized by their real ranges (orange
       `orange..yellow`, yellow `yellow..green`, green `green..gray`, and a gray tail);
     - a light vertical marker at the player's skill;
     - the four threshold numbers under the bar at their positions, and "You: N" under the marker;
     - no text inside the bar;
     - above the bar, a muted line "Skill range starts at N".
   - **Skill-up chance:** heading left, value right. The value takes the colour of the band the
     player's skill sits in: orange at 100%, then yellow, green, and gray at 0%. The same tokens as
     the bar segments are used.
   - **Use:** the item's Use text, wrapped to the pane.
   - **Gathered:** one line per gathered reagent: its name, then where it comes from (node kind and
     skill, nearest zone when known). This fixes the v0.2.0 bug that printed "Mageroyal: Mageroyal".
   - **Cost:** a two-column table. Each reagent reads "name ×n", with its price source small and
     muted, and the price right-aligned with gold, silver and copper coin icons. Under it:
     - **Reagents** (gold), the total;
     - **Vendor sell price** (gold);
     - **Auction price** (gold).

     Each of the last two carries its profit per skill-up, and a loss is shown in the `sem.danger`
     colour. The reagent card follows the same section style.
6. **Tooltips.**
   - **TradeCraft's own surfaces** (tree rows in both trees, mats bar slots): the TradeCraft block is
     not written. The tooltip is the game's item tooltip, then one line of the row's need ("Need 2 ·
     Have 0" in the trees, "Shopping list: need N more" on a slot), then one hint line.
   - **Item tooltips elsewhere** (bags and so on): the block shrinks to at most two lines, with no
     brand line, no "Hold Shift" hint and no recipe names:
     - line 1, the source badge and best spot;
     - line 2, "Used in N of your recipes".

     Shift still lists every source, and the `tooltip.enabled` switch stays (owner accepted the
     recommendation).
7. **The tracker as a Ka0s HUD.**
   - It has a title band reading `TradeCraft - Tracker`, with lock and close marks.
   - Each tracked recipe gets a header band (fold, name, `×N`), and the bands fold independently.
   - Each mat gets a row: its name, then a Character Ledger-style progress bar. That is a dark
     trough, a fill in the skin's in-progress colour (the done colour once complete), and "have /
     need" centred in the bar.
   - Every colour comes from skin tokens, so a skin switch repaints it.
8. **Mats bar settings: four tabs on the Mats bar page.** The tabs are Layout, Look, Items and Order
   (Order is the existing order list). Every new setting is a schema row. Colour rows default to the
   skin and offer a custom swatch, and reset returns them to the skin.
   - **Layout, bar:**
     - layout (bar or grid);
     - bar grows: right, left, up or down;
     - buttons before wrap;
     - wrap grows (the perpendicular direction);
     - icon size, spacing, padding, scale.
   - **Layout, flyout:**
     - opens on: hover or click;
     - icons grow: auto (away from the nearest screen edge, which is today's rule), up, down, left
       or right;
     - column holds up to (default 6), then rows of (default 4);
     - sort: biggest stack, name, or quality;
     - flyout scale, gap from the bar, and a close delay after leaving.
   - **Look:**
     - bar backdrop on or off, and its colour;
     - bar border on or off, its colour and its thickness;
     - opacity, and fade when not hovered;
     - slot border: item quality, category, or skin;
     - icon zoom (trim);
     - show count, and its position;
     - show label, label text (category name or short name), label position (below or above) and
       label size;
     - show the bar (always, out of combat only, or on hover), plus an in-combat alpha;
     - category accents.
   - The existing `bar.orientation` is folded into "bar grows" with a migration: horizontal becomes
     right, vertical becomes down.
9. **Mats bar items: whitelist, blacklist, reassigned and custom categories.** On the Items tab:
   - **Bar shows:** "every mat I hold, minus Never show" (the default) or "only my Always show list".
   - **Always show** (whitelist): an add box (item name, id or link) and a list with remove marks.
     These items stay on the bar at count 0, greyed (desaturated).
   - **Never show** (blacklist): today's `bar.hidden`, now with an add box. Alt-click on a slot still
     adds to it.
   - **Category for an item:** an add box with a category dropdown, and a list of the overrides. The
     category is a built-in one or a custom one.
   - **My categories:** add or remove a named category. Custom categories join the Order tab and the
     bar like the built-in ones. Removing one returns its items to their natural category.
   - **The slot's right-click menu** (a Ka0s `ContextMenu`) offers: Move to category… (a submenu),
     Always show, Never show, Open the shopping list. A category button's right-click menu offers
     Open the shopping list and Mats bar settings.
10. **Finding the shopping list.** The Recipe Tree's title bar gains a shopping-list mark, and the
    mats bar's right-click menus gain an entry (decision 9). Both toggle the shopping list window,
    which already opens on its own beside a vendor that sells something on the list, and with
    `/tc shop`.

## Non-goals

No version bump without the owner's word. The merchant window is not TradeCraft's: TradeCraft writes
nothing on MerchantFrame (owner question, answered). No data copied from any other addon.

## Left to the builder

- Exact LibKa0s calls: `Skin.TitleBar`, `HeaderButtons`, `ListRow`, `Bar`, `ContextMenu`, the
  options composer's `color` rows and list rows.
- File splits within the size bands, and the token names for the new bar colours.
- The migration shape.
- Where the settings page's list editors live.
