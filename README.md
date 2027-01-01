# TradeCraft (Forever)

![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
![CurseForge Version](https://img.shields.io/curseforge/v/1864888)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-1155%2F1155_passing-green)](docs/automated-tests/RESULTS.md)

![TradeCraft: What a recipe needs, where to get it, and how much you carry](https://media.forgecdn.net/attachments/2505/637/tradecraft-showcase-webp.webp)

TradeCraft tells you what a recipe needs, where to get it, and how much of it you already carry.
On the Professions window each recipe gets a mark for how many times you can craft it, each reagent
gets a tag saying where it comes from, and the Recipe tree beside the window breaks a recipe down
into its mats and sub-recipes, with costs, profit and sources.

Away from the Professions window there is a bar of the trade goods in your bags, a few extra lines
on item tooltips, a shopping list that opens at the right vendor, and a tracker for the crafts you
are saving up for. TradeCraft never crafts or buys anything on its own. Settings live under the
game's Settings → AddOns → Ka0s TradeCraft, and `/tc` (or `/tradecraft`) opens them.

WoW Forever only. TradeCraft works on WoW Forever's Professions window, and the recipe and source
data it reads only exists on WoW Forever.

## Screenshots

**_Every mat, every source_**

![Every mat, every source](https://media.forgecdn.net/attachments/2505/638/tradecraft-showcase-01-jpg.jpg)

**_See what you can craft_**

![See what you can craft](https://media.forgecdn.net/attachments/2505/639/tradecraft-showcase-02-jpg.jpg)

**_Hover a recipe, see its mats_**

![Hover a recipe, see its mats](https://media.forgecdn.net/attachments/2505/640/tradecraft-showcase-03-jpg.jpg)

**_The whole craft, mat by mat_**

![The whole craft, mat by mat](https://media.forgecdn.net/attachments/2505/641/tradecraft-showcase-04-jpg.jpg)

**_Buy what you're missing_**

![Buy what you're missing](https://media.forgecdn.net/attachments/2505/642/tradecraft-showcase-05-jpg.jpg)

**_Save up for a craft_**

![Save up for a craft](https://media.forgecdn.net/attachments/2505/643/tradecraft-showcase-06-jpg.jpg)

**_Your mats, on one bar_**

![Your mats, on one bar](https://media.forgecdn.net/attachments/2505/644/tradecraft-showcase-07-jpg.jpg)

**_Nine skins, one click_**

![Nine skins, one click](https://media.forgecdn.net/attachments/2505/645/tradecraft-showcase-08-jpg.jpg)

## Usage

### The recipe list

Open a profession and each recipe gets a small mark left of its name, its background saying how
close you are: green `×3` means you can craft it three times from your bags, yellow `1/2` means you
hold enough of one of its two mats (`0/2`, none of them), and blue `+2` means you could craft it
twice more by first making a missing mat with another recipe you know. The number is in the recipe's
difficulty color. When every mat has a price and the result sells, the profit per craft shows at the
right end of the row, red for a loss. Point at a recipe to see its mats, how many of each you hold,
a small skill bar and the profit. The Recipe List page can hide the profits and the name colors.

The **Have mats** button above Filter dims the recipes you hold no mats for and counts the rest;
click it again to clear. With **Ka0s Loot History** (recommended) or Syndicator installed,
TradeCraft also counts your bank and your other characters: a pale blue `×N` after the name shows
how many you could make from everything you own, with a bank or alts icon saying where the rest
sits. Right-click a recipe you know for **Add to shopping list** and **Add to tracker**.

EllesmereUI also restyles the recipe rows, so with it installed TradeCraft asks once per profile,
the first time you open a profession, which of the two draws them. **Use TradeCraft** keeps the
marks, name colors and profits, and turns off EllesmereUI's Profession Tabs option after a reload.
**Use EllesmereUI** keeps its icons and skill-up chances; TradeCraft keeps its tooltip, tags, tree,
shopping list and tracker. Change it later with Profession window on the Recipe List page.

### Reagent tags and item tooltips

Select a recipe and each reagent gets a colored tag under its name: `Gathered · Herb`, `Vendor ·`
and the cheapest price, or `Crafted` when one of your professions makes it. Once Auctionator has
scanned a gathered mat, its tag adds the auction value (`Gathered · Herb · AH 89c`). Hover the tag
for the nearest vendor, the creature that drops it most, the node or the recipe. To hide the tags,
untick Show source badges on the Recipe List page. Under the reagents, **Recipe tree ›** and
**Add to shopping list** send the recipe to those two windows.

Item tooltips add the best place to get the item and how many of your recipes use it. Hold Shift to
see every source. Either line can be turned off on the Tooltips page.

### The Recipe tree

The Recipe tree docks on the right of the Professions window and follows the recipe you select.
Closed, it stays closed until you reopen it with **Recipe tree ›**, its side tab (the wrench on the
window's right edge) or `/tc show`. The recipe and each crafted mat with mats of its own are header
bands; click one, or its arrow, to fold it (the recipe's own band folds only from its arrow or a
double-click).

On the tree's title bar, the shop mark opens the shopping list, the tracker mark the tracker, and
the fold mark hides the card. Drag the title bar or click the dock mark to float the tree (the dock
mark docks it again); the lock mark holds it still and the minimize mark folds it to its title bar.
`/tc toggle` or a key you bind (on the General page's Keybindings tab) opens and closes it, and
`/tc hide` only closes it. `/tc tree 2771`, or Alt+click on an item in your bags or in chat, opens
it on that item.

### The tree's card

The card on the right of the Recipe tree follows the row you click:

- A recipe you have not learned opens with **Taught by**: the nearest trainer, or the pattern that
  teaches it and where to get that. Point at the row for more of them; click it for a waypoint.
- The recipe's row shows how many you can craft, a skill bar with your chance of a skill-up, where
  each gathered mat comes from, the mat costs, and the profit or loss of selling the result to a
  vendor or at auction.
- Any other row shows that mat: how many you hold and need, a Sources tab (drops, vendors, nodes and
  recipes; click one for a waypoint to its nearest spot) and a Used in tab (the recipes that take
  it; click one to open its tree).
- Ctrl+click a row to jump to Used in, or Shift+click to link it in chat. Right-click offers Show
  where it's used, Show in Professions, Link to chat, Add to shopping list and Add to tracker.

A source's waypoint goes to TomTom if installed, otherwise to TradeCraft's own arrow, and a chat
line says where it was set. **Show waypoints with** on the Recipe Tree page picks Automatic (the
default), TomTom, TradeCraft's arrow, or Chat only, which draws no arrow.

### The mats bar

The mats bar shows one button per category of trade goods you carry (Herb, Ore, Cloth and so on),
with its total; point at one and a flyout lists its mats. Click a mat to open the Recipe tree on its
Used in tab, Shift+click to link it, or Alt+click to hide it. Right-click a mat for Move to
category, Always show, Never show and Open the shopping list. To move the bar, type `/tc unlock`,
drag the handle, then `/tc lock`; `/tc bar` turns it off and on. Its settings page adds a grid
layout, your own categories and the category order.

With Loot History or Syndicator, the mats bar counts your bank, mail, auctions and alts too. Each
slot shows your bags' count and, under it in smaller digits, the account total as `/total`. A mat
you hold only elsewhere has its icon dimmed. The Locations list on the Mats Bar page's Items tab
picks which places count and, dragged, the order mats are listed in. Mail and auctions are as of
each character's last mailbox or auction house visit.

The two icons in the bar's header, one person for **Character** and a group for **Account**, pick
between your bags alone and all of the above, in combat too. Account is grayed out without Loot
History or Syndicator. To remove the header, untick **Show header** on the Look tab.

On the Mats Bar page, the Counts and names tab styles both numbers (font, size, color, outline,
shadow, position), and the Look tab the slots' border and background and an optional flyout backdrop,
each following the skin until you change it.

### The shopping list and tracker

**Add to shopping list** puts the vendor mats you are missing on a list. When you talk to a vendor
who sells one, the list opens beside them with the mats they sell already ticked. Untick any you
don't want and click Buy. `/tc shop` opens it any time. **Add to tracker** puts the recipe on the
tracker, a small window with a bar per mat, and a toast tells you once when you can craft it. Click
the toast to open the recipe; to move it, drag the sample toast in test mode. `/tc track` shows or
hides the tracker. Both windows fold to their title bar with the minimize mark. At the auction
house, Shift-click any item TradeCraft shows to search for it.

### Test mode, skins and the minimap button

To preview everything before you have anything to show, type `/tc test` (or tick Test mode on the
General page). Sample mats, a recipe, a shopping list and a waypoint appear under amber bands so
they never pass for your own, and the reagent tags get sample prices that start with TEST. Type it
again, or enter combat, to end it.

A skin picker opens the first time you log in, and `/tc skin` brings it back. Hover a skin to
preview it over test mode's samples (the eye hides them); Apply keeps it, and closing without it
puts your old skin back. The minimap button opens the settings on a left-click; its right-click menu
turns the addon, the mats bar, its lock, test mode and the Recipe tree on and off, and opens the
skin picker. `/tc disable` switches the whole addon off until `/tc enable`.

Windows and the mats bar fade in and out; the General page's Window tab sets the fade or turns it
off, and its Tool window scale resizes the skin picker and the debug windows. The Recipe tree, the shopping list and the tracker each have their own scale on their pages,
and the tracker its own opacity and Hide in combat.

Everything else is on the addon's page under Settings → AddOns, which `/tc` (or `/tc config`) opens, and
`/tc help` (or `/tradecraft help`) lists every command.

## How the mats and sources work

- Your bags are re-counted at most once every fifth of a second, so looting a pile of items costs
  one count, not one per item.
- A recipe's mark compares its mats with what you carry. The blue `+N` also tries the recipes you
  know for any missing mat, up to four sub-recipes deep, using each item in your bags only once.
- What is crafted, and from what, comes from recipe data that ships with the addon. Vendors, drops,
  nodes and containers come from the ForeverDB addon if you have it.
- A reagent's tag picks one source: Crafted if a recipe makes it, else Gathered if a profession
  gathers it, else Vendor if someone sells it without a stock limit, else a drop or a container.
  A vendor with limited stock only wins when nothing else has the item.
- ForeverDB never loads during the loading screen or from a tooltip. It loads once a session, a few
  seconds after you log in and out of combat, or sooner when you first select a recipe. ForeverDB
  (Full), which adds drop rates and map spots, waits until the Recipe tree first opens, and the
  Recipe Tree page can tell it never to load.
- The marks, tags and docked tree sit on top of the Professions window and change nothing in it, so
  selecting and crafting work as they always do. Only the recipes on screen are worked out, so the
  window does not stutter.
- Prices are read when a card shows and never saved: the cheapest vendor from ForeverDB, else
  Auctionator's auction price if you use it.

## FAQ

| Question | Answer |
|---|---|
| Does it work on Retail? | No. Its recipe and source data only exist on WoW Forever, so the game does not list it on Retail. |
| Do I need ForeverDB? | No. Without it the marks, the Recipe tree and the mats bar still work from the recipe data and your bags. ForeverDB adds drops, nodes, vendors and trainers. |
| Does it count my bank or my alts? | Yes, with **Ka0s Loot History** (recommended) or Syndicator installed. TradeCraft reads what they record and records nothing itself. Without either, counts are your bags only. Turn it off with Count the bank and alts on the Recipe List page, and on the mats bar by clicking Character in its header (or with Count the whole account on the Mats Bar page's Items tab). |
| Who teaches a recipe I don't know? | Open it in the Recipe tree. Its card starts with Taught by: the nearest trainer of your faction, or the pattern and where it comes from. If it says "none recorded", ForeverDB lists no trainer, vendor, drop or quest you can use for it. |
| Where is the shopping list? | It opens on its own beside a vendor who sells something on it. Any other time, type `/tc shop`, click the shop mark on the Recipe tree's title bar, or right-click a mats bar slot and pick Open the shopping list. Open at a vendor on the Shopping and Tracker page stops the automatic opening. |
| Why is the mats bar empty? | It shows the trade goods in your bags, and with Loot History or Syndicator those your bank, mail, auctions and alts hold (the Locations list on the Mats Bar page's Items tab). If the header's switch is on Character, click Account to count those too. On the Mats Bar page, check the Never show list and Bar shows on the Items tab (Only my Always show list shows just that list), and When the bar shows on the General tab (On hover keeps it hidden until you point at it). |
| How do I keep a mat on the bar, hide one, or put it in another category? | Right-click its slot: Always show keeps it on the bar even at 0, Never show hides it, and Move to category files it elsewhere, one of your own categories included. The same lists are on the Mats Bar page's Items tab. |
| Where did the Mats tree go? | It is part of the Recipe tree now. Click a mat on the mats bar and the Recipe tree opens on that mat's Used in tab. In the tree, Ctrl+click a row, or pick Show where it's used from its right-click menu, to do the same. |
| Why does Have mats dim recipes instead of hiding them? | Hiding rows means changing Blizzard's recipe list, which is not yet known to be safe on WoW Forever. Until it is, both choices dim. |
| Where do the prices come from? | A mat's price is the cheapest vendor's from ForeverDB, else its auction price from Auctionator once you have scanned the auction house. The auction profit is what a sale nets after the auction house's 5% cut. Without Auctionator the card says "No auction data", and a mat with no price at all leaves the profit out. |
| Why is the skill bar missing? | It needs the recipe's skill levels and your skill in that profession. Recipes the bundled data does not know have no levels, and a guild or linked profession never shows a bar. |
| Why does it ask about EllesmereUI? | EllesmereUI and TradeCraft both draw on the recipe rows and would overlap, so you pick one per profile. Use TradeCraft turns off EllesmereUI's Profession Tabs option (it applies after a reload); Use EllesmereUI needs no reload. Change it with Profession window on the Recipe List page. |
| Can it craft or queue recipes for me? | No. It shows what you need and leaves crafting to the Professions window. |

## Troubleshooting

| Symptom | Fix |
|---|---|
| Account is grayed out on the mats bar | It needs Ka0s Loot History or Syndicator. Install one of them and enable it. |
| A recipe I know says "Not learned" | TradeCraft learns what you know when you open a profession. Open that profession once on this character. |
| The mats bar won't move | It is locked. Type `/tc unlock`, drag it, then `/tc lock`. |
| No marks on the recipe list | Turn on Show mats pips on the Recipe List page. Another player's linked profession never gets marks. |
| The Recipe tree no longer opens with the Professions window | You closed it, and it stays closed until you open it again. Click its side tab or **Recipe tree ›**, or type `/tc show`. Also check Open with the Professions window on the Recipe Tree page. |
| A tooltip says "Sources: open the Recipe tree" | ForeverDB has not loaded yet. Select a recipe or open the Recipe tree once. |
| A mat is missing from the bar | You hid it with Alt+click or Never show. Remove it from Never show on the Mats Bar page's Items tab. |
| I only see sample items and amber bands | Test mode is on. Type `/tc test` to end it. |
| Every command says the addon is disabled | Type `/tc enable`. |
| The minimap button is gone | Tick Minimap button on the General page. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/tc debug on` and reproduce the bug.
- Type `/tc diagnostics`.
- If the debug window isn't open, open it with `/tc debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Bugs, ideas and planned work all go in the GitHub issue tracker:
[https://github.com/tusharsaxena/TradeCraft/issues](https://github.com/tusharsaxena/TradeCraft/issues).
Please file reports there rather than in comments, so nothing gets lost.

## Version History

| Version | Date | Highlights |
|---|---|---|
| 2.3.0 | 2027-01-02 | - Added a header to the mats bar with two icons that switch its counts between this character's bags and your whole account, in combat too; untick Show header on the Mats Bar page's Look tab to remove it<br>- The card of a recipe you haven't learned now opens with Taught by: the nearest trainer your faction can use, or the pattern that teaches it and where to get that. Click it for a waypoint<br>- Added a scale for the Recipe tree, the shopping list, the tracker and the tool windows (skin picker, debug, copy, performance); the tracker also has an opacity and Hide in combat<br>- Added switches for the source badges, the profit and name colors on recipe rows, and each of the two item tooltip lines; you can also set how long the Ready to craft toast stays, and drag it to a new place in test mode<br>- Fixed a disabled TradeCraft still changing EllesmereUI's Profession Tabs option at login |
| 2.2.0 | 2026-12-26 | - The mats bar can count the whole account (your alts' bags, banks, mail and auctions, read from Loot History or Syndicator), with a Locations list on its Items tab to choose and order the places it counts<br>- Added mats bar look settings: the counters' font and position, a slot border and background, and a flyout with its own backdrop and border; counters can stack the count over the total<br>- Shift-click an item on the tracker or the shopping list to put it in the open auction house's search box<br>- The Ready to craft toast shows the profession, the difficulty and the skill-up chance, and clicking it opens the recipe<br>- Waypoints use the Show waypoints with list the other Ka0s addons share, and your saved pick carries over |
| 2.1.0 | 2026-12-17 | - Added a choice between TradeCraft and EllesmereUI for who styles the Professions window's recipe rows, asked the first time the window opens with EllesmereUI's profession restyle installed<br>- Added Add to shopping list and Add to tracker to a recipe row's right-click menu, and renamed the + Shopping list and Track buttons to the same words<br>- Made reagent prices show in coins on the badges, the item tooltip and the Recipe tree's Cost rows, with an AH mark on a gathered reagent's auction price, and let a source's waypoint go to TomTom, TradeCraft's arrow or chat<br>- Added a minimize mark that folds the shopping list, the tracker and the floating Recipe tree to their title bar, and a fade for every window under Settings → General → Window<br>- Fixed recipe rows not selecting on click, the skill-up prefix showing the game's tooltip instead of TradeCraft's, and recipe names drawing white until the pointer crossed them instead of in their difficulty color |
| 2.0.0 | 2026-12-13 | - Merged the Mats tree into the Recipe tree, with Sources and Used in tabs on each mat's card; clicking a mat on the mats bar opens its Used in tab<br>- Made the Recipe tree open with every Professions window and remember when you close it, with a side tab on the window's edge to open and close it<br>- Added bank and alt counts through Ka0s Loot History or Syndicator, and a Profit / Loss section on the recipe card for vendor and auction-house sales<br>- Added a grid layout to the mats bar with Always show, Never show, category moves and your own categories, plus − and + amount controls on the shopping list and the tracker<br>- Reorganized the settings so every page opens on a General tab, and extended test mode to the shopping list, the waypoint arrow, the Ready to craft toast and the tooltip lines |
| 0.2.0 | 2026-12-04 | - The docked tree is now the Recipe tree: one window, docked beside the Professions window or floating, with a lock mark, and it remembers whether you left it open<br>- The Recipe tree, the Mats tree and the shopping list take the Ka0s window look<br>- The new Mats tree lists the recipes that use a mat; Ctrl+click, the swap mark or the right-click menu moves a row between the two trees<br>- A recipe card with a skill bar, the skill-up chance, the item's Use text, mat costs (Auctionator prices if you have it) and profit per skill-up<br>- The mats bar takes Consumable Master's macro-bar look, and its mats and every item row in both trees (reagents and mats) show the game's own item tooltip<br>- Gathered mats rank above vendor mats, and a vendor with limited stock no longer makes a mat a vendor mat |
| 0.1.0 | 2026-12-04 | - Craft marks on every recipe and a Have mats filter<br>- A source tag on each reagent, with the best source on hover<br>- The Mats tree, docked on the Professions window or in its own window, with sources and waypoints<br>- The mats bar of the trade goods in your bags<br>- Item tooltip lines, a shopping list that buys at the vendor, and a craft tracker<br>- Test mode, skins, the probe, diagnostics and the minimap button |

## Credits

The icons on the windows' title bars, buttons and menus, and the debug console's close, copy and
clear buttons, are drawn from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury (MIT).
Only the icons the addon draws are shipped, with their license text and credits beside them.
