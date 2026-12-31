# Debug — Ka0s TradeCraft

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`), titled `TradeCraft - Debug` (owner
ruling 7: TradeCraft's own windows read `TradeCraft - <Window>`; the short brand and `L["Debug"]`
through the windows' `"%s - %s"` key, with the library's `" — Debug"` suffix set empty through the
descriptor's `L.TITLE_SUFFIX`; the diagnostics markers and chat keep `Ka0s TradeCraft`). `/tc debug`
toggles the window;
`/tc debug on` and `/tc debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window, so a
bug can be reproduced with the console closed and read afterwards.

Every line starts with its tag. A line that repeats a pass (a repaint, a recount, a vendor update) is
written when it differs from the last one (`NS.DebugChanged`), so 100 bag updates that change nothing
write nothing. What the login finds is held until logging is on (`NS.DebugAtEnable`), each line once.
With logging off nothing is written and no text is built: a call hands raw values, and a list or a count
is built behind `NS.State.debug` (`tests/test_debug_trace.lua` holds every flow to this).

| Tag | What it says |
|---|---|
| `[Init]` | the session's summary as logging goes on (version, schema, profile, rejected events), and an event handler that raised |
| `[Set]` | each written setting with its value; a list or a color shows its items, a set of ids reads `{2880}` (`settings/Schema.lua` `valueText`) |
| `[Test]`, `[Migrate]`, `[Bus]` | test mode, a schema step, a message or event refused at the stand-up |
| `[Known]` | a profession's learned recipes, how many and how many before, or why a list was not recorded: not ready, a linked or guild view, an unreadable profession |
| `[Data]` | ForeverDB and ForeverDB_Full: asked for (and waiting for combat to end), loaded, failed, not available and why, or the request withdrawn at the stand-down |
| `[Holdings]` | the addon the bank and alt counts come from, or none, and each different error a read of it raised, once |
| `[List]` | the recipe list attached or not found; how many rows show each mark, or why they stay plain; a row hook the client refused as TradeCraft is turned back on, once per enable (rows laid out later stay plain, so none are counted); the Have mats filter, its count on a change, a refusal and a list that never came ready; the row menu's missing hook; the profession window question waiting for combat to end; a write to EllesmereUI's Profession Tabs option |
| `[Badges]` | the schematic form attached or not found, a recipe's reagents and how many got a source tag, the ids with no source, the slot pool unreadable (once, until a read works again), the form's change callback refused by the client, a hook body that raised |
| `[Tree]` | the docked window opened with Professions, or what keeps it closed; a pinned window not following the list; each build's rows, the items with no source and the names still loading; a word that names no item; an Alt+click hook body that raised |
| `[Nav]` | an item not linked and why; Show in Professions opened, refused or failed |
| `[Waypoint]` | a waypoint set and who shows it, a source with no position, TomTom refusing one, and LibKa0s-WaypointArrow-1.0's own lines |
| `[Shop]` | each add with its mats (or nothing to add, all held, queued, refused, replayed, dropped); an entry the bags covered, hidden, back, removed, changed or cleared; why the window did or did not open at a vendor; a Buy click's rows, copper and what it could not buy |
| `[Track]`, `[TOAST]` | a recipe tracked, changed or removed, craftable (message shown or turned off) or short again; the list hidden by a fight, once per fight; the message library's own lines, a card that raised among them |
| `[Bar]` | what the mats bar shows (categories, mats, bags or account), that it is empty, or what hides it; why a category of the player's own was not added, or not changed in combat |
| `[Tooltip]` | which hook attached (the TooltipDataProcessor post call or the `OnTooltipSetItem` fallback) and the recipe index's build |
| `[Skin]` | the first-run skin picker held back, and by what |
| `[TIMING]` | each timed open's ms and heap (LibKa0s-DebugLog-1.0's `OpenTimer`) |
| `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[Debug]` | the library's own lines |

## Not traced on purpose

The owner's ruling of 2026-12-31 (`docs/debug-coverage/2026-12-30/`, DC-23).

| Flow | Why it has no line | Date |
|---|---|---|
| The tooltip block filled in on hover (`modules/Tooltip.lua` `write`) | A line per item pointed at would flood the log. The diagnostics report gives the tooltip's hook, memo and settings. | 2026-12-31 |
| The bag count's own bump (`modules/Counts.lua` `bump`) | What a bag update changed is said by the `[Bar]`, `[List]`, `[Shop]` and `[Track]` lines it leads to; a line per bag update would say nothing more. | 2026-12-31 |

## The diagnostics report

Two forms and no third: `/tc diagnostics` and `/tc debug diagnostics`, plus the console title bar's
Diagnostics link. All three run `NS.DebugLog:RunDiagnostics()`.

- It runs while the addon is disabled.
- It turns debug logging on for the session first when it is off (the addon keeps the default; it
  never calls `SetEnabled` around the run).
- It **appends** to the console, after whatever trace is already there, and never clears it, so one
  Copy carries the trace and the report.
- It stays under the library's line cap and per-list caps; a capped report ends with a `truncated` line.

The library writes both markers (with the brand `Ka0s TradeCraft`), the identity header and a guard
per section. This addon writes the sections, in `modules/Diagnostics.lua`:

| Section | Lines |
|---|---|
| `identity` | stored and code schema version, the profile, `enabled` and stood-down, the latch's holds |
| `settings` | every setting that differs from its default, plus `enabled`, `skin.source`, `skin.skin` always |
| `state` | the Recipe tree window shown and the item it was asked for; the mats bar shown, wanted and locked, test mode, its layout and how many categories, buttons and grid slots it drew, and why it is hidden when it is; the shopping list's stored entries (hidden ones included, never reconciled by the read) and its window; the tracker's recipes, whether it is shown, and why it is hidden when a fight hides it; or "stood down: runtime state released" |
| `data` | ForeverDB present and loaded (never a load: `Available()` is the call that loads it, so the report reads `Status` and `IsLoaded`), ForeverDB_Full's status and the `tree.fullDB` policy, LibKa0s-Recipes-1.0's presence, the build its table was generated from, `tooltipWarm` (the tooltip's warm flag, the one built state the addon can see: the library keeps its own private, and the badges, the tree and the recipe list build the index through their first lookup too) and, only once warm, the recipe count, else `count=unknown` (the report never builds the index to find out) |
| `caches` | the learned-recipe cache's size (recipes and skill lines, this character), the tooltip memo's entries, the shopping list's and the tracker's entries; then the lists themselves, a line each, cut at 40: every shopping entry (need, left, in the bags) as stored, every tracked recipe with its count and whether it is craftable, and each profession's learned recipes |
| `integrations` | the launcher; the recipe list's hook (attached, the Have mats filter, the last pass's count); who draws the recipe rows and the profile's choice; the reagent badges' hook (attached, the recipe shown, a ForeverDB load waiting for combat to end); the tooltip hook's mode, the waypoint library and its target; the bank-and-alts source as it stands (read with no hook and no bump), whether it counts and its generation; one probe line, how many client functions were checked and the names of those missing (`/tc probe` lists them all) |
| `coexisting` | loaded or not, one line: TomTom, Auctionator, ForeverDB, ForeverDB_Full, SkillUpForever, ItemTree, TradeSkillMaster, Skillet, EllesmereUI, ElvUI, LootHistory, Syndicator (`C_AddOns.IsAddOnLoaded`; nothing is loaded) |
| `skin` | the skin engine's minor, the stored and the applied choice |
| `timing` | each timed open's count and its first, last and largest ms (the library's `TimingSection`, LibKa0s-DebugLog-1.0) |
| `rejected` | the events `SafeRegisterEvent` refused this session |

The report reads state only. It registers no event, takes no hold, starts no timer, reconciles no
shopping entry, hooks no data addon, calls no protected function and is safe in combat. It does not read other addons' data or the chat log.

## The probe

`/tc probe` (`modules/Probe.lua`) writes what the client offers TradeCraft to the debug console:
the Professions window, `C_TradeSkillUI.OpenRecipe` and `GetRecipeSchematic`, `TooltipDataProcessor`,
`Enum.CraftingReagentType.Basic`, the recipe list and its scroll box, the recipe list's hooks and
pieces (`ScrollUtil.AddInitializedFrameCallback`, `EventUtil.ContinueOnAddOnLoaded`, the list's
`FilterDropdown` and its ScrollBox's `GetDataProvider`), the data core's reads
(`C_Item.GetItemCount`, `C_TradeSkillUI.GetChildProfessionInfo`, `GetAllRecipeIDs`,
`IsTradeSkillLinked`), the field names of the last live schematic the data core read
(modules/RecipeFacts.lua) and the events seen this session (`BAG_UPDATE_DELAYED`,
`TRADE_SKILL_LIST_UPDATE`, `TRADE_SKILL_DATA_SOURCE_CHANGED`, the merchant's and every other feature
event, counted once by the event dispatcher, `OnFeatureEvent` in `core/TradeCraft.lua`), plus the
tooltip's post call (`TooltipDataProcessor.AddTooltipPostCall`, `Enum.TooltipDataType.Item`), the
merchant window and the addon-loaded read the diagnostics report uses. It reads presence only, and
four states of ours: `Recipe row hover poll`, whether the recipe row tooltip's hover poll is armed and
the recipe under the pointer as its last tick saw it (`armed, hovered recipe 2330`; `stopped` while
the Professions list is closed or the addon stood down; 2026-12-13 TC-37, which replaced TC-35's
`Frame.SetPropagateMouseMotion` read when the row's cover went); `Recipe row menu`, whether
`Menu.ModifyMenu` took the row menu's callback and how many recipe row menus it has seen
(`hooked, 2 menus seen`; R9-TC1, [forever-probes.md](forever-probes.md) P15); `EllesmereUI profession
restyle`, `on` or `off` for this session (R9-TC3, P16); and `Profession window choice`, the profile's
`profession.owner`, the rows' mode, whether EllesmereUI could restyle the window and its Profession
Tabs option as stored now (R9-TC4, P16).

The report goes through `NS.DebugLog:Report` (debug-logging-§15): it lands under a `/tc probe`
header whether or not logging is on, the console opens if it is hidden, chat gets exactly one
pointer line, and the console's Copy carries the report out. Without LibKa0s the
`core/DebugLogSetup.lua` stub streams the lines to chat with no pointer.
