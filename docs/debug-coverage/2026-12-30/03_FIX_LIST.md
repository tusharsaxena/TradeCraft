# Ka0s TradeCraft: debug coverage, fix list, 2026-12-30

23 findings: 13 block the release (1 unsafe, 12 missing) and 10 do not (8 missing, 2 noise). Every row applies to
WoW Forever, the only client the addon ships on. The newest audit (`docs/audits/2026-12-30`) lists none of them, and there is
no earlier bundle. Proposed lines are examples: their ids and counts are invented, and the final wording may be shorter.

## Blocking

### DC-1: Stop eight debug sites building their text while logging is off?

- **Id:** `DEBUG:unsafe:core/TradeCraft.lua:OnSharedFeatureEvent`
- **Where:** `core/TradeCraft.lua:58`, `core/Bus.lua:51`, `core/WaypointSetup.lua:192`, `core/WaypointSetup.lua:241`, `modules/Classify.lua:70`, `modules/ReagentBadges.lua:380`, `modules/RecipeTree.lua:805`, `modules/Tooltip.lua:552`. **Rule:** debug-logging-§4. **Blocks the release:** yes.
- **Before:** Each turns its values into text, and core/Bus.lua:51 joins a list, before anything checks whether logging is on.
- **After:** The raw values go to the console, which formats them safely only while logging is on. The joined list is built behind the same check. The lines read as they do now.
- **How often:** Rarely: a data load, a caught error, a waypoint, an index build. No change to the line counts.
- **Test:** With logging off, play each site and count the text built: none.
- **Recommendation:** Yes. The cost is tiny, but the rule allows none.

### DC-2: Say why a profession's learned recipes were not recorded, and how many were?

- **Id:** `DEBUG:missing:modules/Known.lua:Refresh`
- **Where:** `modules/Known.lua:58`, `modules/Known.lua:60`, `modules/Known.lua:65`. **Rule:** debug-logging-§8. **Blocks the release:** yes.
- **Before:** "[Known] profession 164: learned set replaced" gives no count. A list that is not ready, a linked or guild view and an unreadable profession write nothing.
- **After:** "[Known] profession 164: 37 learned (was 36)", and "[Known] not recorded: a linked or guild view", "... the list is not ready" or "... the profession cannot be read".
- **How often:** On change only: one line when the answer differs from the last one.
- **Test:** Play each of the three refusals and a real change: one line each. 100 unchanged list updates add none.
- **Recommendation:** Yes. Known recipes decide the blue marks and what the tree offers, so a wrong mark starts here.

### DC-3: Write one line for what the recipe list's marks show?

- **Id:** `DEBUG:missing:modules/RecipeList.lua:Repaint`
- **Where:** `modules/RecipeList.lua:1209`, `modules/RecipeList.lua:892`. **Rule:** debug-logging-§8, debug-logging-§9. **Blocks the release:** yes.
- **Before:** Nothing says that rows were painted, how many got a mark, or that EllesmereUI's rows or a linked view kept them plain.
- **After:** "[List] 14 rows: 3 full, 2 with sub-crafts, 4 partial, 5 none (drawn by tradecraft)", or "[List] rows left plain: EllesmereUI draws them".
- **How often:** On change of that summary, once per repaint at most. Never per row.
- **Test:** Repaint a list with every kind of mark: one line with the counts. 100 unchanged repaints add none.
- **Recommendation:** Yes. The marks are the addon's main feature, and "no numbers on my recipes" cannot be explained today.

### DC-4: Write one line for the source tags on a recipe's reagents?

- **Id:** `DEBUG:missing:modules/ReagentBadges.lua:paint`
- **Where:** `modules/ReagentBadges.lua:339`, `modules/ReagentBadges.lua:262`, `modules/ReagentBadges.lua:124`. **Rule:** debug-logging-§8, debug-logging-§9. **Blocks the release:** yes.
- **Before:** Picking a recipe writes nothing. A reagent whose source is unknown gets no tag, and nothing says so.
- **After:** "[Badges] recipe 2330: 3 reagents, 2 tagged; no source for 990110 (ForeverDB loading)".
- **How often:** Once per recipe picked, and again only if the answer changes.
- **Test:** Pick a recipe with a tagged and an unknown reagent: one line naming the unknown one. 100 repaints of it add none.
- **Recommendation:** Yes. A missing tag is a likely report, and the item id is what is needed to look into it.

### DC-5: Say when ForeverDB is asked for, waits for combat to end, or is refused?

- **Id:** `DEBUG:missing:modules/Classify.lua:RequestSources`
- **Where:** `modules/Classify.lua:102`, `modules/Classify.lua:111`, `modules/Classify.lua:70`, `modules/Classify.lua:379`. **Rule:** debug-logging-§8 (deferred work). **Blocks the release:** yes.
- **Before:** Only the finished load has a line, "[Data] ForeverDB base: true nil". Without ForeverDB installed, adding a recipe and picking one wrote no line at all.
- **After:** "[Data] ForeverDB asked for: waits for combat to end", "... not available: missing", "[Data] ForeverDB loaded" and "... request withdrawn".
- **How often:** Once per ask, and once per different refusal. +1 line in a normal session.
- **Test:** Ask in combat, with ForeverDB missing and with it ready: held and loaded lines pair up, and 100 refused asks write one line.
- **Recommendation:** Yes. Sources, tags, vendors and prices all depend on this load, and held work has to show in the log.

### DC-6: Say why the Recipe tree opened, or stayed closed, with the Professions window?

- **Id:** `DEBUG:missing:modules/RecipeTree.lua:hostShown`
- **Where:** `modules/RecipeTree.lua:679`, `modules/RecipeTree.lua:685`, `modules/RecipeTree.lua:686`, `modules/RecipeTree.lua:774`. **Rule:** debug-logging-§8. **Blocks the release:** yes.
- **Before:** Nothing. The docked tree opening with the window has no line, not even a timing line, and neither has the tree staying closed.
- **After:** "[Tree] opened with Professions (docked)" or "[Tree] stays closed: closed by the player", "... closed this visit", "... set not to open" or "... set not to dock". Also "[Tree] not following: pinned to item 2771" once per pin.
- **How often:** Once each time the Professions window opens.
- **Test:** Open the window with each of the settings: one line with that reason.
- **Recommendation:** Yes. "The tree does not open" is one of the likeliest reports, and four different settings can cause it.

### DC-7: Write one line for what the Recipe tree built?

- **Id:** `DEBUG:missing:modules/TreeView.lua:rebuild`
- **Where:** `modules/TreeView.lua:646`, `modules/TreeView.lua:685`. **Rule:** debug-logging-§8, debug-logging-§9. **Blocks the release:** yes.
- **Before:** Only the time an open took. Nothing gives the recipe, the size of the tree, or items it could not name or place.
- **After:** "[Tree] recipe 2330 x1: 6 rows, 1 with no source (2880), 1 name still loading".
- **How often:** On change of that line. A rebuild that changes nothing writes nothing.
- **Test:** Build a tree with an unknown source and an uncached name: one line naming both. 100 bag updates add none.
- **Recommendation:** Yes. The standard asks for one line per recompute of a view, and the tree is the addon's largest one.

### DC-8: Say what adding a recipe to the shopping list did, and why when it added nothing?

- **Id:** `DEBUG:missing:modules/Shopping.lua:Add`
- **Where:** `modules/Shopping.lua:158`, `modules/Shopping.lua:125`, `modules/Shopping.lua:272`. **Rule:** debug-logging-§8. **Blocks the release:** yes.
- **Before:** Nothing. Chat says that mats were added, are already held or are not sold by a vendor, but the log does not, and no line names an item.
- **After:** "[Shop] add recipe 2330 x1: 2880 need 3 (3 to buy)", or "nothing to add: 0 of 4 mats are vendor mats", "all held in the bags", "queued: ForeverDB is loading", "refused: no ForeverDB", and "2 queued adds replayed" or "dropped".
- **How often:** Once per click. +4 lines in the measured session.
- **Test:** Play each of the six ends: one line each, with its reason.
- **Recommendation:** Yes. Which mats count as sold by a vendor is the question behind most shopping list reports.

### DC-9: Trace entries leaving the shopping list, by the bags or by the player?

- **Id:** `DEBUG:missing:modules/Shopping.lua:reconcile`
- **Where:** `modules/Shopping.lua:89`, `modules/Shopping.lua:181`, `modules/Shopping.lua:197`, `modules/Shopping.lua:218`. **Rule:** debug-logging-§8 (data mutations). **Blocks the release:** yes.
- **Before:** Nothing. An entry the bags cover is deleted, and Remove, a changed amount and Clear delete stored entries, all without a line.
- **After:** "[Shop] bags cover 2880: off the list", "[Shop] hidden, held in bank or alts: 2880", "[Shop] removed 2880", "[Shop] need of 2880 set to 5" and "[Shop] cleared 4 entries". Several at once share one line.
- **How often:** Once per change, never on an unchanged bag update. +5 lines in the measured session.
- **Test:** Buy an item out of the list, remove one, change one, clear: one line each. 100 unchanged bag updates add none.
- **Recommendation:** Yes. "My shopping list lost an item" cannot be answered today.

### DC-10: Say why the shopping window did, or did not, open at a vendor?

- **Id:** `DEBUG:missing:modules/Shopping.lua:autoOpen`
- **Where:** `modules/Shopping.lua:290`, `modules/Shopping.lua:239`, `modules/Shopping.lua:320`. **Rule:** debug-logging-§8. **Blocks the release:** yes.
- **Before:** Nothing at a vendor that sells none of the list, or with the setting off. Where it opens, only the timing line.
- **After:** "[Shop] vendor: 2 of 4 entries sold here, window opened", or "... none of 4 entries sold here (12 items read)", "... the list is empty" or "... opening is turned off".
- **How often:** Once per visit, and again only if a late item list changes the answer.
- **Test:** Visit a vendor in each of the four states: one line each. 100 merchant updates add none.
- **Recommendation:** Yes. The window not opening at a vendor is a likely report with four possible causes.

### DC-11: Say what the Buy button bought, and why it bought less or nothing?

- **Id:** `DEBUG:missing:modules/ShoppingWindow.lua:buy`
- **Where:** `modules/ShoppingWindow.lua:393`, `modules/ShoppingWindow.lua:378`. **Rule:** debug-logging-§8. **Blocks the release:** yes.
- **Before:** Nothing in any of four plays: refused in combat, no money, bought but nothing arrived, bought and arrived. A row the vendor no longer sells is skipped without a word, in chat too.
- **After:** "[Shop] buy: 2 of 3 rows asked for, 85c; short of money for 2880; no longer sold: 3371", or "[Shop] buy refused: in combat".
- **How often:** Once per click on Buy.
- **Test:** Play each of the four, and a row whose slot is gone: one line with the item and the reason.
- **Recommendation:** Yes. It is the one place the addon spends the player's gold.

### DC-12: Trace recipes being tracked and untracked, and the "Ready to craft" message?

- **Id:** `DEBUG:missing:modules/Tracker.lua:Check`
- **Where:** `modules/Tracker.lua:157`, `modules/Tracker.lua:115`, `modules/Tracker.lua:489`, `modules/Tracker.lua:505`, `modules/TrackerToast.lua:215`. **Rule:** debug-logging-§8. **Blocks the release:** yes.
- **Before:** Nothing when a recipe is tracked, changed or removed, when it becomes craftable, or when the message is turned off. An error while drawing the message is caught and lost.
- **After:** "[Track] added 2330 x3", "[Track] removed 2330", "[Track] 2330 x3 is craftable: message shown" or "... message is turned off", "[Track] 2330 fell short again", and the message library's own lines, one of which names a drawing error.
- **How often:** Once per change. +5 lines in the measured session.
- **Test:** Track, reach the count with the message on and off, fall short, untrack: one line each. 100 unchanged bag updates add none.
- **Recommendation:** Yes. "I never got the message" has no answer in the log today.

### DC-13: Say when and why the mats bar shows or hides, and what it found?

- **Id:** `DEBUG:missing:modules/MatsBar.lua:Refresh`
- **Where:** `modules/MatsBar.lua:738`, `modules/MatsBar.lua:348`, `modules/MatsBar.lua:104`, `modules/MatsBar.lua:719`. **Rule:** debug-logging-§8, debug-logging-§9. **Blocks the release:** yes.
- **Before:** Nothing. The bar hiding in combat, an empty bar and the switch from bags to account counts all leave no line.
- **After:** "[Bar] shown: 5 categories, 18 mats (account)", "[Bar] hidden: in combat", "... turned off", "... visibility is set to never" or "[Bar] empty: no mats held".
- **How often:** On change of that line. At most two per fight, and only when the bar is set to hide in combat.
- **Test:** Play each reason: one line each. 100 fights with the default settings and 100 bag updates add none.
- **Recommendation:** Yes. "My mats bar is gone" is one of the likeliest reports, and five settings can cause it.

## Not blocking

### DC-14: Say when the Have mats filter is refused or gives up?

- **Id:** `DEBUG:missing:modules/RecipeList.lua:startJob`
- **Where:** `modules/RecipeList.lua:1061`, `modules/RecipeList.lua:1222`. **Rule:** debug-logging-§8. **Blocks the release:** no.
- **Before:** On a linked or guild profession the filter stays off without a line. When the recipe list is not ready after eight tries, the count is dropped without a line.
- **After:** "[List] Have mats refused: a linked or guild view" and "[List] Have mats: the list was never ready, no count".
- **How often:** Rarely.
- **Test:** Play both: one line each.
- **Recommendation:** Yes.

### DC-15: Say which addon counts the bank and alts, and when reading it fails?

- **Id:** `DEBUG:missing:modules/Holdings.lua:Source`
- **Where:** `modules/Holdings.lua:76`, `modules/Holdings.lua:103`, `modules/Holdings.lua:123`, `modules/Holdings.lua:228`, `modules/Craftability.lua:241`. **Rule:** debug-logging-§8 (dependencies, caught errors). **Blocks the release:** no.
- **Before:** Nothing. A test source that raised an error on every read wrote no line, and its items just counted as none.
- **After:** "[Holdings] counting with loothistory", "[Holdings] no source", and once per different error "[Holdings] loothistory ItemCount failed: <error>".
- **How often:** Once per change of source, once per different error.
- **Test:** Add a source, make it raise 100 times, remove it: three lines.
- **Recommendation:** Yes. Bank and alt counts were asked for by players, and a changed Loot History or Syndicator would fail silently.

### DC-16: Say when the TradeCraft or EllesmereUI question, or the skin picker, waits or is skipped?

- **Id:** `DEBUG:missing:modules/ProfessionChoice.lua:MaybeAsk`
- **Where:** `modules/ProfessionChoice.lua:127`, `core/SkinSetup.lua:288`. **Rule:** debug-logging-§8 (deferred work). **Blocks the release:** no.
- **Before:** The question waits for combat to end without a line. The skin picker is skipped in combat, or behind the question, without one.
- **After:** "[List] profession window question waits for combat to end", "[Skin] picker not shown: in combat" and "... behind the profession window question".
- **How often:** At most a few times per session.
- **Test:** Play each in combat and out: a wait line, then the existing shown line.
- **Recommendation:** Yes.

### DC-17: Keep three lines written at login so that they show once logging is turned on?

- **Id:** `DEBUG:missing:modules/Tooltip.lua:Attach`
- **Where:** `modules/Tooltip.lua:461`, `modules/RecipeList.lua:1188`, `modules/ProfessionChoice.lua:80`. **Rule:** debug-logging-§8 (dependencies), debug-logging-§9. **Blocks the release:** no.
- **Before:** Logging is always off at login, so the tooltip hook, the missing row menu and the write to EllesmereUI's option are lost. The menu line instead repeats on every profession switch and stand-up.
- **After:** The console holds them until logging is on, as it does for the launcher's line, and each is written once.
- **How often:** Once per login. +1 line in a normal session, or +2 with EllesmereUI.
- **Test:** Log in with logging off, then turn it on: each line is there once. A second profession switch adds none.
- **Recommendation:** Yes. The change to another addon's option is worth seeing in a log.

### DC-18: Show the value in the log when a list or a color setting changes?

- **Id:** `DEBUG:missing:settings/Schema.lua:SchemaRuntime:bar.order`
- **Where:** `settings/Schema.lua:187`, `settings/RowMakers.lua:120`, `settings/RowMakers.lua:115`. **Rule:** debug-logging-§10. **Blocks the release:** no.
- **Before:** "[Set] bar.hidden = table: 0x5dd52e56bf40". The six list settings of the mats bar and its colors all read like this.
- **After:** "[Set] bar.hidden = {2880}", "[Set] bar.order = Herb, Ore, ..." and colors as four numbers.
- **How often:** One line per change, as now.
- **Test:** Write each kind once: the line holds the value and never "table:".
- **Recommendation:** Yes. The library already takes a format function for this; TradeCraft passes none.

### DC-19: Log the refusals that only chat shows today?

- **Id:** `DEBUG:missing:core/WaypointSetup.lua:To`
- **Where:** `core/WaypointSetup.lua:231`, `modules/TreeNav.lua:87`, `modules/TreeNav.lua:109`, `modules/TreeNav.lua:135`, `modules/TrackerToast.lua:210`, `modules/RecipeTree.lua:499`. **Rule:** debug-logging-§8 (refusals). **Blocks the release:** no.
- **Before:** A source with no map position, an item still loading, no open chat box, Show in Professions in combat or failing, and a wrong /tc tree each write one chat line and nothing in the log.
- **After:** One log line each, with the id: "[Waypoint] no position for object 1731", "[Nav] Show in Professions refused: in combat (recipe 2330)". A waypoint that is set gets one too, naming who shows it.
- **How often:** Once per click.
- **Test:** Play each refusal: the chat line stays and one log line names the reason.
- **Recommendation:** Yes. A pasted log does not carry chat.

### DC-20: List the shopping entries, the tracked recipes and who draws the recipe rows in the diagnostics report?

- **Id:** `DEBUG:missing:diagnostics:lists`
- **Where:** `modules/Diagnostics.lua:24`, `modules/Diagnostics.lua:98`, `modules/Diagnostics.lua:122`. **Rule:** debug-logging-§14. **Blocks the release:** no.
- **Before:** "shopping stored=1" and "tracker recipes=1" give only sizes. Learned recipes are one total, and the EllesmereUI choice and its effect are in /tc probe only.
- **After:** One line per list, cut at 40 entries: "shopping: 2880 need 3 left 3 in bags 0", "tracked: 2330 x3 (craftable)", "known: 164=37, 186=22", "rows drawn by tradecraft, choice ask", and why the bar is hidden.
- **How often:** Five lines more in the report.
- **Test:** Build the report with sample entries, and stood down: the ids are there, and nothing is changed by the read.
- **Recommendation:** Yes. Without the entries a report cannot show which item is wrong.

### DC-21: Write the Have mats count only when it changes?

- **Id:** `DEBUG:noise:modules/RecipeList.lua:finish`
- **Where:** `modules/RecipeList.lua:1037`. **Rule:** debug-logging-§9. **Blocks the release:** no.
- **Before:** "[List] Have mats pass: 2 of 2 learned recipes have a pip" is written after every bag update while the filter is on: 100 or 200 lines for 100 updates that changed nothing.
- **After:** The same line, only when one of its two numbers differs from the last one.
- **How often:** Now once or twice per bag update; then once per change. At least 100 fewer lines in the steady state.
- **Test:** 100 bag updates with nothing changed add no line; a new mat adds one.
- **Recommendation:** Yes. It is the only repeating line the addon has.

### DC-22: Shorten the diagnostics report by listing only the game functions that are missing?

- **Id:** `DEBUG:noise:diagnostics:probe`
- **Where:** `modules/Diagnostics.lua:139`. **Rule:** debug-logging-§14. **Blocks the release:** no.
- **Before:** 63 of the report's 117 lines read "probe: <name>=<type>", one per game function TradeCraft can use.
- **After:** One line, "probe: 63 checked, missing: C_Map.GetMapInfo, ...", cut at 40 names. /tc probe still shows them all.
- **How often:** About 60 lines fewer in each report.
- **Test:** Build the report with two functions missing: one line names exactly those two.
- **Recommendation:** Yes. Only a missing one explains a bug, and half the report is spent on the rest.

### DC-23: Leave two side flows out of the log on purpose, and write that down?

- **Id:** `DEBUG:missing:modules/Tooltip.lua:write`
- **Where:** `modules/Tooltip.lua:349`, `modules/Counts.lua:57`. **Rule:** debug-logging-§8 (Not traced on purpose). **Blocks the release:** no.
- **Before:** Pointing at an item writes no line about the tooltip TradeCraft added, and a bag update writes no line of its own. Nothing records that this is meant.
- **After:** No new lines. docs/debug.md gets a "Not traced on purpose" table with both and their reasons: a line per item pointed at would flood the log, and what a bag update changed is said by the bar, list and tracker lines above.
- **How often:** Never.
- **Test:** None: documentation only.
- **Recommendation:** Yes, leave them out. The report already gives the tooltip's hook and setting.

## For LibKa0s

Both reach this addon and are already asked in other addons' attempt files of today. They are not asked again here, so that
one answer files one issue.

- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` (asked by BankLedger and AbsorbTracker): a timed open builds its parts,
  heap and total text while logging is off (`libs/LibKa0s/DebugLogTiming.lua:145`). TradeCraft times the tree, the
  shopping list and the tracker: 13 opens in the measured run, 13 texts built at each of four lines.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` (asked by AbsorbTracker): a drag in a color picker writes many
  `[Set]` lines. TradeCraft's mats bar has color pickers.

## Side findings

- **A bought row can be skipped without a word.** When a ticked item is no longer in the vendor's list at the click on Buy,
  `modules/ShoppingWindow.lua:381` passes over it, and chat says nothing either. DC-11 puts it in the log; whether chat
  should say it too is a question for a review.
- `docs/debug.md:14` describes `[Init]` as a handler that raised. The same tag carries the session summary. One for the docs
  step.
