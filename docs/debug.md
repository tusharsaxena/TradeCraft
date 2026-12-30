# Debug — Ka0s TradeCraft

## The console

LibKa0s-DebugLog-1.0's console (`core/DebugLogSetup.lua`), titled `TradeCraft - Debug` (owner
ruling 7: TradeCraft's own windows read `TradeCraft - <Window>`; the short brand and `L["Debug"]`
through the windows' `"%s - %s"` key, with the library's `" — Debug"` suffix set empty through the
descriptor's `L.TITLE_SUFFIX`; the diagnostics markers and chat keep `Ka0s TradeCraft`). `/tc debug`
toggles the window;
`/tc debug on` and `/tc debug off` turn logging on and off. The flag is session-only
(`NS.State.debug`, off at every login and `/reload`, never saved) and independent of the window, so a
bug can be reproduced with the console closed and read afterwards. Lines are tag-first: `[Set]` (the
write seam), `[Test]` (test mode), `[Init]` (a dispatcher handler that raised), `[Migrate]`, `[Bus]`,
`[Known]` (a learned set replaced), `[List]` (the recipe list attached or not found, the Have mats
filter turned on or off, each finished pass's count), `[Badges]` (the schematic form attached or
not found, the slot pool unreadable, a hook body that raised), `[Data]` (each ForeverDB and
ForeverDB_Full load's answer, `modules/Classify.lua`), `[Tree]` (the docked panel attached or
ProfessionsFrame not found, an Alt+click hook body that raised), `[Tooltip]` (which hook attached: the TooltipDataProcessor post call or the
`OnTooltipSetItem` fallback), `[Waypoint]` (LibKa0s-WaypointArrow-1.0's own debug lines),
plus the library's own `[Cmd]`, `[Cfg]`, `[Launcher]` and `[Lifecycle]` lines.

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
| `state` | the Recipe tree window shown and the item it was asked for; the mats bar shown, wanted and locked, test mode, its layout and how many categories, buttons and grid slots it drew; the shopping list's stored entries (hidden ones included, never reconciled by the read) and its window; or "stood down: runtime state released" |
| `data` | ForeverDB present and loaded (never a load: `Available()` is the call that loads it, so the report reads `Status` and `IsLoaded`), ForeverDB_Full's status and the `tree.fullDB` policy, LibKa0s-Recipes-1.0's presence, the build its table was generated from, `tooltipWarm` (the tooltip's warm flag, the one built state the addon can see: the library keeps its own private, and the badges, the tree and the recipe list build the index through their first lookup too) and, only once warm, the recipe count, else `count=unknown` (the report never builds the index to find out) |
| `caches` | the learned-recipe cache's size (recipes and skill lines, this character), the tooltip memo's entries, the shopping list's and the tracker's entries |
| `integrations` | the launcher; the recipe list's hook (attached, the Have mats filter, the last pass's count); the reagent badges' hook (attached, the recipe shown, a ForeverDB load waiting for combat to end); the tooltip hook's mode, the waypoint library and its target; the bank-and-alts source as it stands (read with no hook and no bump), whether it counts and its generation; every `/tc probe` fact by presence |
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
