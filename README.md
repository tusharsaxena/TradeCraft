# Ka0s TradeCraft

![WoW](https://img.shields.io/badge/WoW-Forever_1.60.1-purple)
![License](https://img.shields.io/badge/License-MIT-orange)
![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)
![Tests](https://img.shields.io/badge/Tests-421%2F421_passing-green)

WoW Forever only. TradeCraft works on WoW Forever's Professions window and reads its recipe and source data from LibKa0s-Recipes and the ForeverDB addon, and that data only exists on WoW Forever.

Ka0s TradeCraft adds recipe mats, where to get them, and a bar of the trade goods in your bags to WoW Forever's Professions window. Settings are under the game's Settings, AddOns, Ka0s TradeCraft, and `/tc` (or `/tradecraft`) opens them.

This is the first build. It has the settings panel, the mats bar, the Mats tree (docked on the Professions window and as its own window), the item tooltip lines, the shopping list, the tracker, waypoints, test mode, skins and the probe, and on the Professions window a mats pip on each recipe row, a Have mats filter and a source badge on each reagent.

## Usage

Open a profession and each recipe in the list gets a small mark left of its name. A green `×3` means you can craft it three times from what is in your bags. A yellow `1/2` means you hold enough of one of its two mats. A blue `+2` means you can craft it twice more by first making a missing mat with another recipe you know. No mark means you hold none of it. The Have mats button beside Filter dims the recipes with no mark and counts the ones you can work on. Click it again to clear it. The marks can be turned off on the Recipe list settings page.

Select a recipe and each of its reagents gets a small colored tag under its name: green `Gathered · Herb` (or Mining, Skinning, Fishing, Mob drop, Container), gold `Vendor · 60c` with the cheapest price, or blue `Crafted` when one of your professions can make it. Hover a tag to see where to get it: the vendor and their zone, the creature that drops it most often, the node, or the recipe that makes it. Under the reagents, Mats tree and + Shopping list hand the recipe to the Mats tree and the shopping list.

The Mats tree is a window that shows a recipe's mats and what you hold of each. `/tc toggle`, the minimap menu's Show window entry, or a key you bind opens and closes it, and `/tc tree` followed by an item id opens it on that item. No key is bound to start with. Set one under Options, Keybindings, Ka0s TradeCraft, or on the Keybindings tab of the General settings page.

The mats bar puts one icon on screen per category of trade goods you hold, with how many you have. `/tc bar` or the minimap menu's Mats bar entry turns it on and off. To move it, type `/tc unlock`, drag the handle that appears, then type `/tc lock`. Its size, spacing, direction and labels are on the Mats bar settings page. When it shows (always, in combat, out of combat or never), its scale and its opacity are on the General page.

Point at a mat or a reagent and its tooltip gets a Ka0s TradeCraft block: where it comes from (the cheapest vendor and how many sell it, the nearest one by name), how many of your recipes use it, and how many you hold. Hold Shift to list every source. Until ForeverDB has loaded (open the Mats tree once) it says so instead of loading it, and in combat it keeps to the short lines.

+ Shopping list puts the mats a vendor sells, and you lack, on a list. Talk to a vendor who sells one and a Buy missing mats window opens beside theirs: tick what you want and click Buy. Items this vendor does not sell are grayed. `/tc shop` opens it any time, and it can be told not to open on its own.

Track ×N in the Mats tree footer adds the recipe to the tracker, a small list you can drag (and lock) with a bar per mat showing how much you hold. When you can craft it, a toast says so once. `/tc track` shows and hides it. Clicking a creature, node or vendor in the Mats tree's source list points an arrow at the nearest place it is found on your continent.

Test mode lets you see both before you have anything to show. `/tc test`, the Test mode box on the General page or the minimap menu puts sample mats on the bar, a sample recipe in the Mats tree and in the tracker, and sample lines on the Mild Spices tooltip, each surface under an amber band that says so. Turn it off the same way. Entering combat ends it too.

`/tc skin` opens the skin picker. The same picker is on the Appearance tab of the General settings page.

If a feature looks wrong, type `/tc probe`. It writes what your client offers TradeCraft to the debug console: whether the Professions window, the recipe API and the tooltip hooks are there, and which events fired this session. Chat gets one line saying where it went. Use the console's Copy button and paste the text into your bug report.

## How it works

- ForeverDB is optional. TradeCraft never loads it at login and never from a tooltip. The first recipe you select in a session loads it for the reagent tags, out of combat (in a fight it waits until the fight ends). ForeverDB (Full) loads only the first time you open the Mats tree, out of combat, and you can tell it never to load.
- TradeCraft keeps its own settings and reads no other addon's.
- The recipe marks and reagent tags are drawn on top of the Professions window and change nothing in it, so selecting and crafting a recipe work as they always do. Only the recipes on screen are worked out, and the Have mats count is spread over several frames, so the window does not stutter.
- When you disable the addon (`/tc disable`, or Enabled in the minimap menu), it stops completely: the window and the bar close and nothing runs until you type `/tc enable`.

## FAQ

| Question | Answer |
|---|---|
| Does it work on Retail? | No. The game does not list it on Retail, because its recipe and source data only exist on WoW Forever. |
| Do I need ForeverDB? | No. Without it the Mats tree still shows recipes and what you hold. ForeverDB adds drop sources and vendors. |
| Why does Have mats dim recipes instead of hiding them? | Hiding rows means changing Blizzard's recipe list, and that is not yet known to be safe on WoW Forever. Until it is, both settings dim. |
| Why is the mats bar empty? | This first build shows sample mats in test mode only. The bag scan comes in a later build. |

## Troubleshooting

| Symptom | Fix |
|---|---|
| The mats bar won't move | It is locked. Type `/tc unlock`. |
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
| 0.1.0 | unreleased | - The first build: the settings panel, the mats bar and the Mats tree window as shells, test mode, skins, the probe, diagnostics and the minimap button |

## Credits

The title-bar and menu icons are drawn from [Open Iconic](https://github.com/iconic/open-iconic) by Waybury (MIT). Only the icons the addon draws are shipped, with their license text and credits beside them.
