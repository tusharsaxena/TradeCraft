# Ka0s TradeCraft: debug coverage, fix list, 2026-12-31 (second)

2 findings, both missing lines, and neither blocks the release. Both apply to WoW Forever, the only client the addon ships on.
Nothing is unsafe and nothing is noise. The newest audit (`docs/audits/2026-12-31-3`) lists neither. The rows of the two earlier
bundles are built and none came back.

## Blocking

Nothing.

## Not blocking

### DC-1: Say when the client refuses the recipe marks as TradeCraft is turned back on?

- **Id:** `DEBUG:missing:modules/RecipeList.lua:stand-up`
- **Where:** `modules/RecipeList.lua:1377`, and the reagent tags' twin at `modules/ReagentBadges.lua:558`. **Rule:** debug-logging-§8. **Blocks the release:** no. The diagnostics report names the missing client function in its probe line, and it takes a patch that removes one.
- **Before:** The Professions window is first opened while TradeCraft is disabled, then TradeCraft is enabled. If the client no longer offers the function the marks hang on, no mark is drawn and no line says so. The log even reads as if they were: `[List] recipe list attached`, then `[List] 1 rows: 0 full, ... (drawn by tradecraft)`. Step 7b wrote word for word what the healthy step 7a wrote. TC-40 moved the hook to this place today; opened while enabled, the refusal has its line.
- **After:** `[List] row marks unavailable: the client took no row hook`, and for the tags the line an enabled window already writes, `[Badges] AllocationsModified unavailable: badges follow Init only`. The rows line says `rows left plain: no row hook` in that state.
- **How often:** Once per enable, and only after such a patch. No step of a normal session changes.
- **Test:** Load the window while disabled with both functions gone, then enable: one line each, and no count of marked rows. With the functions there, neither line. With logging off, nothing.
- **Recommendation:** Yes. A log that says the marks were drawn when they were not sends the reader the wrong way.

### DC-2: Log why a category of the player's own was not added?

- **Id:** `DEBUG:missing:settings/PageMatsBarItems.lua:addCategory`
- **Where:** `settings/PageMatsBarItems.lua:281`, and the refusal in combat at `settings/PageMatsBarItems.lua:276`. **Rule:** debug-logging-§8. **Blocks the release:** no, it is a side feature.
- **Before:** A refused name, or an add or remove in combat, writes one chat line and nothing in the log. Read in the code, not measured.
- **After:** `[Bar] category not added: <the reason chat gives>`, or `[Bar] category change refused: in combat`.
- **How often:** Once per refused click.
- **Test:** Play a refused name and an add in combat: the chat line stays and one log line gives the reason. With logging off, nothing.
- **Recommendation:** Yes. A pasted log does not carry chat, and the addon's other refusals have had a line since the first bundle (DC-19 there).

## Already in the audit

- **TC-41** (`docs/audits/2026-12-31-3/02_DEVIATIONS.md`): with logging on, `noteRowsSoon` (`modules/RecipeList.lua:1145`) starts a timer
  while TradeCraft is disabled. It is debug code, it is asked in the fixes step, and it is not asked again here. With logging off
  nothing starts, so it is not an unsafe row.

## For LibKa0s

Both were in the earlier bundles and are already asked in other addons' attempt files, so they are not asked again here.

- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer`: a timed open builds its texts while logging is off
  (`libs/LibKa0s/DebugLogTiming.lua:97`, `:122`, `:145`, `:146`): 14 opens in the measured run, 14 texts at each line. Still so in v1.152.0.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit`: a drag in a color picker writes many `[Set]` lines. Not measured again.

## Side findings

- **A bought row can still be skipped without a word in chat** when a ticked item left the vendor's list
  (`modules/ShoppingWindow.lua:379`). The log says it.
