# Ka0s TradeCraft

![WoW](https://img.shields.io/badge/WoW-Forever_1.60.1-purple)
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-814%2F814_passing-green)

WoW Forever only. TradeCraft works on WoW Forever's Professions window and reads its recipe and source data from LibKa0s-Recipes and the ForeverDB addon, and that data only exists on WoW Forever.

Ka0s TradeCraft shows what a recipe needs and where to get it, next to what you already carry. On the Professions window each recipe gets a mark for how many times you can craft it, each reagent gets a tag saying where it comes from, and a Recipe tree beside the window breaks the recipe down into its mats and sub-recipes. Away from the window there is a bar of the trade goods in your bags, extra lines on item tooltips, a shopping list that opens at the right vendor, and a tracker for the crafts you are saving up for.

Settings are under the game's Settings, AddOns, Ka0s TradeCraft, and `/tc` (or `/tradecraft`) opens them.

## Screenshots

Screenshots will be added here before the first CurseForge release.

## Usage

Open a profession and each recipe in the list gets a small mark left of its name. A green `×3` means you can craft it three times from what is in your bags. A yellow `1/2` means you hold enough of one of its two mats. A blue `+2` means you can craft it twice more by first making a missing mat with another recipe you know. The number takes the recipe's difficulty color (orange, yellow, green or gray at your skill) when the game knows it. A `0/2` means you hold none of its two mats. The recipe's whole name takes its difficulty color too. Point anywhere on a recipe, its mark included, and a tooltip opens left of the Professions window: its mats, each with a green check or a red cross and how many you hold of how many it takes, then a small skill bar showing where your skill stands in the recipe's orange, yellow, green and gray ranges. The Have mats button above Filter dims the recipes with no mark and counts the ones you can work on; click it again to clear it. The marks can be turned off on the Recipe list settings page.

With **Ka0s Loot History** (recommended) or Syndicator installed, TradeCraft also counts your bank and your other characters. When they hold enough to craft more than your bags allow, a pale blue `×N` right after the recipe's name shows how many you could craft from everything you own, with a bank icon, an alts icon or both saying where the rest is. The row's tooltip puts the same icons and counts before each reagent's held/needed, the Recipe tree's Have column shows them beside a reagent your bags fall short on, and the tree's footer and the shopping list count it as `Fetch` instead of to buy. Without either addon you see your bags alone, as before.

Select a recipe and each reagent gets a small colored tag under its name: teal `Gathered · Herb` (or Mining, Skinning, Fishing, Mob drop, Container), orchid `Vendor · 60c` with the cheapest price, or blue `Crafted` when one of your professions can make it. Hover a tag to see where to get it: the nearest vendor and their zone, the creature that drops it most often, the node, or the recipe that makes it. Under the reagents, Recipe tree › and + Shopping list send the recipe to those two. The Recipe tree sits on the right edge of the Professions window, clear of other addons' side tabs, and follows the recipe you select; It opens every time you open a profession; Recipe tree › closes it until you next open the window, and Open the Recipe tree with the Professions window on the Recipe tree page turns that off. The tree has its own tab, a wrench, in the column of side tabs on the window's right edge (the profession tabs, SkillUp's button and the like), in the first free spot below them and drawn like them: it is lit while the tree is open, and clicking it opens or closes the tree. The recipe and each crafted reagent with mats of its own are header bands: click a reagent's band to fold or unfold it, or the arrow on any row. Clicking the recipe's own band brings its card back (double-click it, or click its arrow, to fold it), and clicking any other row fills the card on the right with that mat. The recipe's own row shows the recipe card: how many you can craft, a skill bar with the orange, yellow, green and gray levels, your chance of a skill-up, where each gathered mat comes from, what the mats cost in total, and a Profit / Loss section: what the item sells for at a vendor and at the auction house, each with its profit per craft. Any other row shows that mat's card: how many you hold and need, then two tabs. Sources lists where it comes from, grouped into drops, vendors, gathering nodes, crafted and other, with each one's zone and drop chance or vendor price (click one for a waypoint). Used in lists the recipes that take it, how many each uses, whether you know it and how many you can make (click one to open its tree). Columns show each reagent's source and how many you have, and hovering a row explains it. The line along the bottom adds up what is left to gather and to buy.

The Recipe tree opens with the Professions window. Close it and it stays closed the next time you open a profession, until you open it again (the `Recipe tree ›` button, the side tab or `/tc show`). Point at anything on the tree's right-hand card (a section, a cost or profit row, the craft counts, the tabs, Track or + Shopping list) for a tooltip saying what it is.

The shop mark on the tree's title bar opens and closes the shopping list, the tracker mark beside it does the same for the tracker, and the fold mark beside it folds the card pane away so only the tree shows, in a narrow window; click it again to bring the card back. The tree remembers the fold for each character. Drag the tree's title bar and it floats as a window of its own; the dock mark on its title bar puts it back beside the Professions window, and the lock mark holds it in place. `/tc toggle`, the minimap menu's Show window entry or a key you bind opens and closes it, and `/tc tree` with an item id or link opens it on that item. Alt+click an item in your bags or a link in chat does the same. No key is bound to start with; set one under Options, Keybindings, Ka0s TradeCraft, or on the Keybindings tab of the General settings page. If you would rather keep the tree floating, turn off Dock beside the Professions window on the Recipe tree page.

The mats bar puts one button on screen per category of trade goods in your bags (Herb, Ore, Cloth and so on), showing the category's total. It looks like Consumable Master's macro bar and follows your skin. Point at a button (out of combat) and a flyout lists every mat in it, biggest stack nearest the bar, in rows of four once there are more than six (both set on the Layout tab). Pointing at a mat shows the game's own item tooltip, then how many you hold (or how many more the shopping list needs), Auctionator's price if you use it, and one line of click hints. Click a mat to open the Recipe tree on it, the mat alone with its card on the Used in tab: each recipe's count of the mat, whether you know it and how many you can craft (click one to open its full tree). Shift+click a mat to link it in chat, or Alt+click to hide it from the bar. In the Recipe tree, the arrow mark on a row and Ctrl+click both show where its mat is used, opening the card on its Used in tab (on the recipe's own row, the crafted item alone with the recipes that use it); Shift+click links the row, and right-click opens a menu with Show where it's used, Show in Professions, Link to chat, + Shopping list and Track. The Mats bar settings page has four tabs. Layout turns the bar into a grid, one row per category, sets which way the bar grows and when it wraps, the icon size, spacing and padding, and how the flyout opens, grows and sorts. Look sets the backdrop and border (their colors follow your skin until you pick one), the slot edges, icon zoom, counts and labels, and when the bar shows: always, out of combat only, or only while you point at it, with a fade. Items chooses whether the bar shows every mat you hold or only your Always show list, and holds Always show (mats kept on the bar, grayed at 0 when you have none), Never show (the mats you hid), category moves and categories of your own; Order sets the category order, your own categories included. Right-click a mat for Move to category, Always show, Never show and Open the shopping list, or a category button for the shopping list and these settings.

`/tc bar` or the minimap menu's Mats bar entry turns it on and off. To move it, type `/tc unlock`, drag the handle that appears, then type `/tc lock`. When it shows (always, in combat, out of combat or never), its scale and its opacity are on the General page. The Mats bar page's own General tab holds the bar's switch and its Visibility block (when the bar shows, and its opacity in combat and while you are not pointing at it).

Point at a mat or a reagent in your bags (or anywhere outside TradeCraft) and its tooltip gets a short TradeCraft block, two lines at most: where it comes from (the cheapest vendor and how many sell it with the nearest one by name, or the node and zone), then how many of your recipes use it. Hold Shift to list every source. TradeCraft's own rows and mats bar slots show the game's item tooltip with just what you need and one hint line, since the card already says the rest. Until ForeverDB has loaded (select a recipe or open the Recipe tree once) the block says so instead of loading it, and in combat it keeps to the short lines.

+ Shopping list puts the vendor mats you lack on a list and opens it (an add with nothing left to buy only says so). Drag the list by its title and it opens there next time, unless you are at a vendor. Point at a row for − and + to need one fewer or one more, and × to take it off. Talk to a vendor who sells one and the TradeCraft - Shopping List window opens beside theirs, one row per mat with what you need and its price: tick what you want and click Buy. Items this vendor does not sell are grayed out. `/tc shop`, the shop mark on the Recipe tree's title bar or a mats bar slot's right-click Open the shopping list opens it any time, and Open at a vendor on the Shopping and tracker page stops it opening on its own.

Track ×N in the Recipe tree's action bar adds the recipe to the tracker, a small list with a band per recipe and a bar per mat showing how much you hold (click a band to fold it; point at a band for − and + to change how many crafts, and × to stop tracking). Drag it by its title, or lock it with the lock mark; the settings mark on its title opens the Shopping and tracker settings page. When you can craft the recipe, a toast says so once. `/tc track` and the tracker mark on the Recipe tree's title bar show and hide it, and a tracker you closed stays closed after a `/reload` until you open it again or track something new. Clicking a creature, node or vendor on a mat card's Sources tab points an arrow at the nearest place it is found on your continent; with the arrow turned off on the Waypoints tab, chat names the spot instead.

Test mode is for seeing the addon before you have anything to show it. `/tc test`, the Test mode box on the General page or the minimap menu puts sample mats on the bar, a sample recipe in the Recipe tree (with its cards) and in the tracker, a sample list in the shopping window and a sample target on the waypoint arrow, each under an amber band that says so, previews the Ready to craft toast once, and adds sample lines to the Mild Spices, Copper Ore and Copper Bar tooltips, each led by a line that says so. Turn it off the same way. Entering combat or Reset all settings ends it too. `/tc skin` opens the skin picker: while it is up the addon shows in test mode so you can see each skin on it, and Apply keeps the one you chose (closing it without applying puts everything back). The same picker is on the Skin tab of the General settings page.

If a feature looks wrong, type `/tc probe`. It writes what your client offers TradeCraft to the debug console: whether the Professions window, the recipe API and the tooltip hooks are there, and which events fired this session. Chat gets one line saying where it went.

Everything else is on the addon's page under Settings, AddOns, and `/tc help` (or `/tradecraft help`) lists every command.

## How the mats and sources work

- Your bags are counted after they settle, a fifth of a second after the last change, so looting a pile of items counts once. Without Ka0s Loot History or Syndicator, the bank and other characters are not counted.
- A recipe's mark compares its mats with your bags. The blue `+N` also tries the recipes you know for its missing mats, up to four sub-recipes deep, using each item in your bags only once.
- Sources come from two places. The recipe data that ships with the addon knows what is crafted and from what. ForeverDB, if you have it, adds vendors, drops, nodes and containers. A reagent counts as Crafted when a recipe makes it, else Gathered when a profession gathers it (a herb or mining node, skinning, or a herb, ore, stone, leather or fish trade good), else Vendor if someone sells it without a limit, else a mob drop or container, and a vendor who sells it in limited stock counts only when that is the only source.
- ForeverDB is optional. TradeCraft never loads it at login and never from a tooltip. The first recipe you select in a session loads it, out of combat (in a fight it waits until the fight ends). ForeverDB (Full), which adds drop rates and map spots, loads only the first time you open the Recipe tree, and the Recipe tree page can tell it never to load.
- The recipe marks, reagent tags and the docked Recipe tree are drawn on top of the Professions window and change nothing in it, so selecting and crafting a recipe work as they always do. TradeCraft never crafts for you. Only the recipes on screen are worked out, and the Have mats count is spread over several frames, so the window does not stutter.
- The shopping list buys only when you click Buy, never in combat, and it drops a mat from the list once your bags show it arrived, so a refused purchase stays listed.
- When you disable the addon (`/tc disable`, or Enabled in the minimap menu), it stops completely: every window, the bar and the tracker close and nothing runs until you type `/tc enable`.

## FAQ

| Question | Answer |
|---|---|
| Does it work on Retail? | No. The game does not list it on Retail, because its recipe and source data only exist on WoW Forever. |
| Do I need ForeverDB? | No. Without it the marks, the Recipe tree and the bar still work from the recipe data and your bags. ForeverDB adds drop sources, nodes and vendors. |
| Why does Have mats dim recipes instead of hiding them? | Hiding rows means changing Blizzard's recipe list, and that is not yet known to be safe on WoW Forever. Until it is, both settings dim. |
| Why is the mats bar empty? | It only shows trade goods in your bags. With none, a locked bar hides. Check the Never show list on the Mats bar page's Items tab too. On the Items tab, check Bar shows: under Only my Always show list the bar holds just that list. On the General tab, check Visibility: with When the bar shows on On hover it stays invisible until you point at it, and Out of combat only hides it in a fight. |
| Where is the shopping list? | It opens on its own beside a vendor who sells something on it. Any other time, type `/tc shop`, click the shop mark on the Recipe tree's title bar, or right-click a mats bar slot and pick Open the shopping list. |
| How do I keep a mat on the bar, hide one, or put it in another category? | Right-click its slot: Always show keeps it on the bar even at 0 (grayed), Never show hides it, and Move to category puts it in another category, one of your own included. The same lists, and your own categories, are on the Mats bar page's Items tab. |
| Where did the Mats tree go? | It is now part of the Recipe tree. Click a mat on the mats bar and the Recipe tree opens on that mat with its card on the Used in tab, listing the recipes that use it. In the tree, the arrow mark on a row, Ctrl+click or the right-click menu's Show where it's used does the same for any mat. Click a recipe in the list to open its full tree. |
| Does it count my bank or my alts? | Yes, with a bag addon installed: **Ka0s Loot History is recommended**, and Syndicator works too. TradeCraft reads what they record (your bank, and your other characters' bags, bank and mail) and records nothing itself. Without either, counts are your bags only. Turn it off with Count the bank and alts on the Recipe list settings page. |
| Can it craft or queue recipes for me? | No. It shows what you need and leaves crafting to the Professions window. |
| Where do the prices on the recipe card come from? | A mat's price is the cheapest vendor's from ForeverDB, else its auction price from Auctionator when you have it installed and have scanned the auction house. The sell price is what a vendor pays for the crafted item, and the auction line is what a sale nets after the auction house's 5% cut. Prices are read when the card shows and never saved. Without Auctionator the card says "No auction data", and a mat with no price at all marks the total as partial and leaves the profit out. |
| Why is the skill bar missing? | The bar and the skill-up chance need the recipe's skill levels and your skill in its profession. Recipes the addon's recipe data does not know have no levels. Your skill is read for the recipe's own profession where the game says which one that is; where it does not, only a recipe of the open profession gets a bar, so one you opened from a Used in list or with the Professions window closed may show none, and its profit then reads per craft. A recipe in a guild or linked profession view never shows a bar. A recipe you cannot learn yet shows the bar but no chance. |

## Troubleshooting

| Symptom | Fix |
|---|---|
| The mats bar won't move | It is locked. Type `/tc unlock`. |
| No marks on the recipe list | Turn on Show mats pips on the Recipe list page. Another player's linked profession never gets marks. |
| A tooltip says "Sources: open the Recipe tree" | ForeverDB has not loaded yet. Select a recipe or open the Recipe tree once. |
| A mat is missing from the bar | You hid it with Alt+click. Remove it from Never show on the Mats bar page's Items tab. |
| Every command says the addon is disabled | Type `/tc enable`. |
| The minimap button is gone | Tick Minimap button on the General page. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/tc debug on` and reproduce the bug.
- Type `/tc diagnostics`.
- If the debug window isn't open, open it with `/tc debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Ideas and problems go on the GitHub issues page, https://github.com/tusharsaxena/TradeCraft/issues. That list is what the work gets planned from, so please file there rather than in comments.

## Version History

| Version | Date | Highlights |
|---|---|---|
| 0.2.0 | 2026-12-04 | - The docked tree is now the Recipe tree: one window, docked beside the Professions window or floating, with a lock mark, and it remembers whether you left it open<br>- The Recipe tree, the Mats tree and the shopping list take the Ka0s window look<br>- The new Mats tree lists the recipes that use a mat; Ctrl+click, the swap mark or the right-click menu moves a row between the two trees<br>- A recipe card with a skill bar, the skill-up chance, the item's Use text, mat costs (Auctionator prices if you have it) and profit per skill-up<br>- The mats bar takes Consumable Master's macro-bar look, and its mats and every item row in both trees (reagents and mats) show the game's own item tooltip<br>- Gathered mats rank above vendor mats, and a vendor with limited stock no longer makes a mat a vendor mat |
| 0.1.0 | 2026-12-04 | - Craft marks on every recipe and a Have mats filter<br>- A source tag on each reagent, with the best source on hover<br>- The Mats tree, docked on the Professions window or in its own window, with sources and waypoints<br>- The mats bar of the trade goods in your bags<br>- Item tooltip lines, a shopping list that buys at the vendor, and a craft tracker<br>- Test mode, skins, the probe, diagnostics and the minimap button |

## Credits

The title-bar and menu icons are drawn from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury (MIT). Only the icons the addon draws are shipped, with their license text and credits beside them.
