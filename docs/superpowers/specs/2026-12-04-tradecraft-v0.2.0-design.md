# Ka0s TradeCraft v0.2.0 — the owner's first in-game feedback

Status: approved by the owner on 2026-12-04, who picked from the mockup board
https://claude.ai/artifact/J6zKhUZJ5oRub51Fd8PFXH. It amends `2026-12-04-tradecraft-design.md`
(the v0.1.0 spec), and anything not changed here still applies.

## Intent

The owner's first look in game found that TradeCraft's windows don't look like Ka0s windows. They
also found three other gaps: the tree lacks the recipe facts ItemTree's tooltip gives, the two
trees have no link between them, and gathered herbs are badged Vendor. v0.2.0 makes every
TradeCraft surface read as a Ka0s addon and adds the missing information and navigation.

## Decisions (owner-approved)

1. **Classification fix.** The order is: crafted, then gathered by a profession (herb or mining
   node, skinning, or a Herb/Ore/Stone/Leather/Fish category), then unlimited vendor, then mob drop
   or container, then a limited vendor when it is the only source. A limited-stock vendor never
   makes a mat a vendor mat. The owner chose to keep drops below unlimited vendors. This shipped on
   `fix/classify-limited-vendor` (aa633ce), which is folded into v0.2.0.
2. **Rename.** The docked tree, which runs from a recipe down to its reagents, is the
   **Recipe Tree**. The tree that runs from a mat up to the recipes that use it (opened from the
   mats bar) is the **Mats Tree**. Every user-facing string, slash help, settings label, binding and
   doc follows the rename.
3. **Ka0s window chrome on both trees and the shopping list.** Each uses the LibKa0s skin and
   widgets wherever they exist:
   - the title band (`Skin.TitleBar`) and the `HeaderButtons` marks: swap tree, dock or undock,
     lock, settings, close, plus back and forward on the Mats Tree. The lock is the standard Ka0s
     lock mark (as on ItemSearch's window): while locked the title bar does not drag, so a floating
     window does not move and the docked one does not tear off to float. The docked placement never
     moves anyway, so the lock only matters for the floating placement. The TC-06 waiver (no lock
     mark) is retired (owner ruling, 2026-12-04);
   - a column header row (`list.header.*`), with Reagent / Source / Have on the Recipe Tree and
     Used in / Uses / Status / Can on the Mats Tree;
   - striped rows (`list.stripe`), with hover (`list.hover`) and selection (`list.sel`);
   - an action bar holding Track and + Shopping list;
   - the LibKa0s `Footer`, with the status line on the left and `v<version>` on the right.

   Every row in every tree has a tooltip. The TC-07 custom footer exception
   (`docs/ARCHITECTURE.md`) is retired if the standard Footer fits. Otherwise it stays, still tied
   to LibKa0s#132.
4. **Branding, option A, without "Ka0s" (owner ruling, 2026-12-04).** Titles read
   `TradeCraft - <Window Name>`: `TradeCraft - Recipe Tree`, `TradeCraft - Mats Tree` and
   `TradeCraft - Shopping List`. There is one title in both placements, with no separate narrow or
   docked variant. The mats bar's drag strip reads `TradeCraft - Mats bar` while unlocked, and the
   last line of each slot tooltip is `TradeCraft`. "Ka0s TradeCraft" stays only in the TOC Title
   (the addon list) and on the top-level settings page.
5. **Recipe card, option 1A.** The Recipe Tree's right pane follows the selected row.
   - **A recipe row** shows:
     - the skill range bar (orange / yellow / green / grey thresholds), with the player's skill
       marked;
     - the skill-up chance;
     - the crafted item's Use text;
     - one source line per gathered reagent, from ForeverDB;
     - a cost table: each reagent's price and where it came from, the reagent total, the vendor sell
       price and the auction price, each with profit per skill-up.
   - **A reagent row** shows held and needed, its sources with Waypoint buttons, its price, and
     "used in N recipes, K known" with a link to the Mats Tree.
   - **Data sources:**
     - Skill thresholds (owner ruling, 2026-12-04: the full ItemTree info is present) come first
       from the client's recipe info, if WoW Forever exposes them; a new `/tc probe` row checks
       this. When the client lacks them, they come from LibKa0s-Recipes-1.0, our own MIT library
       data generated from the DB2 (SkillLineAbility): its `min`, `yellow` and `gray` fields, with
       green derived as the standard midpoint `floor((yellow + gray) / 2)` unless the library
       carries it. Only when neither has them are the bar and the chance hidden. Never copy
       ItemTree or SkillUpForever data.
     - The skill-up chance uses the standard formula, (grey − skill) / (grey − yellow) between
       yellow and grey.
     - Auction prices come from Auctionator's public API (`Auctionator.API.v1`) when it is loaded,
       otherwise "no auction data". The owner approved this; it lifts the v0.1 non-goal on auction
       pricing. Prices are read only, with nothing stored.
     - Vendor buy prices come from ForeverDB, and sell prices from item info.
6. **Opening the Recipe Tree, options A and D.** The "Recipe tree ›" button under the reagents opens
   and closes it, and its open state is remembered. The bare ‹ edge tab is removed. The docked panel
   anchors clear of the side tabs that ForeverCore and WhatsTraining add. Dragging its title bar
   floats it as a free window, and the dock mark returns it. This merges the docked panel and the
   standalone window into one window with two placements.
7. **Moving between the trees.**
   - The row under the pointer shows a "↗ Mats tree" or "↗ Recipe tree" mark.
   - Ctrl-click does the same.
   - A right-click Ka0s menu on every row offers: open in the other tree, show in Professions
     (known recipes only), link to chat, add to the shopping list, track.
   - Shift-click stays link-to-chat.
   - The title bar's ⇄ swaps trees for the selected row, and ‹ › step through what was opened.
   - "Show in Professions" must use only taint-safe, documented selection calls, and is dropped if
     none exists.
8. **Mats bar in ConsumableMaster's macro-bar look.** The reference is ConsumableMaster's
   `modules/MacroBarButton.lua`, `MacroBarFlyout.lua` and `MacroBar.lua`. That means square icon
   slots with a black edge, the count in the HUD face at the bottom right, a label under each slot,
   and the bar's backdrop, all from skin tokens (`icon.*`, `hud.*`).
   - **Flyout, option A:** a column stacking upward, biggest stack nearest the bar. It becomes rows
     of four once a category holds more than six mats.
   - The flyout's header text and always-on hint line are removed. Each slot gets a tooltip instead:
     the name, how the mat is gathered and how many are held, "used in", the click hints, then
     `TradeCraft`.
   - **Amended (owner request, 2026-12-04; plan ruling 8):** the slot tooltip is the game's real item
     tooltip (`GameTooltip:SetItemByID`, placed beside the bar). It already carries TradeCraft's item
     block and other addons' lines, such as Auctionator's price. The slot appends only the shopping-list
     need and the click hints, plus used-in and held when the TradeCraft block is turned off. Reagent and
     mat rows in both trees use the same item tooltip. This replaces the custom slot tooltip list above
     and the "`TradeCraft` last" line in decision 4.
   - The grid layout stays, in the same slot look.
   - The flyout is not secure: it uses nothing protected. It opens on hover out of combat only, as
     v0.1 does.

## Non-goals

Bank and alt counts (TradeCraft#1). Crafting queues. Price history or storing prices. Copying any
other addon's data.

## Left to the builder

The exact LibKa0s calls for each piece, file splits (keep files under the size bands), and how the
docked and floating placements share one frame. Also the client threshold field names once the
probe reports them; build against a Compat accessor that falls back to LibKa0s-Recipes-1.0 until
then.
