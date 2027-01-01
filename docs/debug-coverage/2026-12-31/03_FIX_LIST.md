# Ka0s TradeCraft: debug coverage, fix list, 2026-12-31

2 findings: 1 blocks the release (missing) and 1 does not (noise). Both apply to WoW Forever, the only client the addon ships
on. The newest audit (`docs/audits/2026-12-31`) lists neither. The 23 rows of the first bundle are built and none came back.

## Blocking

### DC-1: Say when a fight hides the tracked recipes?

- **Id:** `DEBUG:missing:modules/Tracker.lua:Refresh`
- **Where:** `modules/Tracker.lua:469`; the reason is known at `modules/Tracker.lua:450`. **Rule:** debug-logging-§8. **Blocks the release:** yes, because the list of a main flow leaves the screen, or `/tc track` in a fight shows nothing, with no line that says why.
- **Before:** With Hide in combat on (off by default), the list goes at the pull and no line is written. Its return writes only `[TIMING] Tracker open`. The diagnostics report says `tracker recipes=1 shown=false` with no reason.
- **After:** `[Track] list hidden: in combat`, written once per change. The report's tracker line gains the same reason. Putting the list away by hand keeps its `[Set] char.trackerOpen = false` line and gets no second one.
- **How often:** Once per fight, and only with that setting on. Nothing at the default. It adds one line to step 6c and none to the steady state.
- **Test:** With the setting on, 100 bag updates inside one fight write the line once; with it off, 100 pulls write none.
- **Recommendation:** Yes. It is the same gap the mats bar had, and it came with the new setting.

## Not blocking

### DC-2: Write the unreadable reagent list once, not at every repaint?

- **Id:** `DEBUG:noise:modules/ReagentBadges.lua:activeSlots`
- **Where:** `modules/ReagentBadges.lua:111`. **Rule:** debug-logging-§4 and §9. **Blocks the release:** no.
- **Before:** `[Badges] reagent slot pool unreadable: no badges`, written again at each repaint while the client's list cannot be read: 100 lines for 100 repaints (step 6b, 101 with the recipe's own line).
- **After:** The same line, written once until the list can be read again.
- **How often:** Only if a client patch changes that list, and then on each repaint. It takes 99 lines from step 6b.
- **Test:** 100 repaints with the list raising write one line; after a good read a new failure writes it again.
- **Recommendation:** Yes. It would otherwise push the useful lines out of the log just when they are needed.

## For LibKa0s

Both were in the first bundle and are already asked in other addons' attempt files, so they are not asked again here.

- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer`: a timed open builds its texts while logging is off
  (`libs/LibKa0s/DebugLogTiming.lua:97`, `:122`, `:145`, `:146`): 14 opens in the measured run, 14 texts at each line. Still so in v1.151.1.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit`: a drag in a color picker writes many `[Set]` lines. Not measured again.

## Side findings

- **Two functions are over the complexity limit of 15:** `TT.Lines` at 17 (`modules/Tooltip.lua:237`) and `memoLines` at 19
  (`modules/Tooltip.lua:319`). They grew with the tooltip's own switches (d5013aa), not with this step. The release battery
  refuses a function above 15, so they need a split first.
- **A bought row can still be skipped without a word in chat** when a ticked item left the vendor's list
  (`modules/ShoppingWindow.lua:379`). The log says it now.
