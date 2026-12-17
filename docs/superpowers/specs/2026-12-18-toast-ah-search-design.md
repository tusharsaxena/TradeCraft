# Ready-to-craft toast (rich, clickable) and Shift-click to the AH search box: design

Owner feedback, 2026-12-18. Mockup: https://claude.ai/artifact/8EhzWnzHqXHCwMR34y6ZPZ (variant A, picked by the owner).

## Intent

1. **Auction house.** While the auction house is open, a Shift-click on an item TradeCraft shows puts that
   item's name in the AH's search box (and runs the search), instead of trying to link it to chat. The
   owner hit this on the tracker's mat rows, which today take no click at all.
2. **The toast.** Clicking *Ready to craft* opens the Professions window on that profession with the
   recipe selected. The toast itself gets richer, as the mockup's variant A shows.

## Goals

- One Shift-click rule everywhere: `NS.TreeNav.LinkItem` is the one door (Recipe tree rows, tree card
  lists, the mats bar already call it). AH open → AH search; else chat, as today.
- New Shift-click callers: the tracker's mat rows and the shopping window's rows.
- Toast variant A: the made item's icon with a quality-colored border; "READY TO CRAFT" eyebrow;
  the recipe's made item in its quality color with ×N; a line with profession and skill, the difficulty
  dot and word (Orange/Yellow/Green/Gray) and the skill-up chance ("100% skill-up", "no skill-up" when
  gray); a hint "Click to open in <Profession>" ("Opens when combat ends" in combat).
- Left click → `NS.TreeNav.ShowInProfessions(recipeID)` (C_TradeSkillUI.OpenRecipe only, refused in
  combat with its line), then the toast closes. Hover shows the made item's tooltip (the library already
  holds the countdown on hover). ✕ and right click close, as today.

## Non-goals / anti-goals

- No replacement of Blizzard's `ChatFrameUtil.InsertLink`/`HandleModifiedItemClick` (taint). We set
  text on the AH search box and start its search; nothing hooks the AH.
- The toast never opens anything for test mode's preview (sample data); the click only closes it.
- No new settings rows.

## Constraints

- WoW Forever only. Which AH UI Forever ships is unverified: Compat answers for the modern
  `AuctionHouseFrame.SearchBar` (SearchBox + StartSearch) and the legacy `BrowseName` +
  `AuctionFrameBrowse_Search`; with the AH open but neither search box visible (Auctionator's Shopping
  tab on top), `LinkItem` falls back to the chat link path, which Auctionator's own InsertLink hook
  turns into its search, and stays silent rather than saying "Open the chat box".
- Difficulty and chance come from the reads the recipe list already uses (`NS.RecipeList.DiffToken`,
  `Compat.RecipeSkillThresholds`, `Compat.ProfessionSkill`, `NS.RecipeCard.SkillUpChance`); any part that
  does not read is left out of the line.
- Profession name: `C_TradeSkillUI.GetProfessionInfoByRecipeID(id).professionName`, else
  `C_TradeSkillUI.GetTradeSkillDisplayName(skillLine)`, else nil (the line then shows only what reads;
  the hint reads "Click to open in Professions").
- 1500-line cap: the toast moves into its own file, `modules/TrackerToast.lua`.

## Approaches

- **A, the card (picked by the owner):** 44 px icon, four short lines, ~78 px tall.
- B, the compact strip: the same facts on two lines at 52 px, click hint only in the tooltip. Not picked.
- Keeping today's one line and only adding the click: rejected, the owner asked for a richer toast.

## Left to the builder

Exact pixel insets, font tokens (`heading`/`body`/`small` of NS.Skin.Text), the width (360 px).
