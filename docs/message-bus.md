# Message bus — Ka0s TradeCraft

Every message TradeCraft sends on its bus: who sends it, what it carries and who listens. This page
holds the hub's Message Bus table, spilled here once the catalog passed ten messages (11 on
2026-12-07, documentation-§3 Tier 2); [ARCHITECTURE.md](ARCHITECTURE.md) keeps a summary and a
pointer. The source of truth is `NS.MSG` in `core/Bus.lua`, whose comments name each sender and
payload; add a row here whenever a message is added there ([common-tasks.md](common-tasks.md)).

| Message | Sender | Payload | Subscribers |
|---|---|---|---|
| `TEST_MODE_CHANGED` (`Ka0s_TradeCraft_TestModeChanged`) | `core/TradeCraft.lua`, every test-mode edge | `on` (boolean) | `modules/ReagentBadges.lua` (repaints the recipe on screen: the sample prices and the `TEST` tag, the 2026-12-14 test-sim re-look's TS-2), `modules/Tooltip.lua` (forgets its memo), `modules/Tracker.lua` (repaints) |
| `HOLDINGS_CHANGED` (`Ka0s_TradeCraft_HoldingsChanged`) | `modules/Holdings.lua`, once per debounced change of the bank and alt counts (its data addon's callback, a change of data addon, a bag bump, the `list.elsewhere` switch; never while stood down) | the new generation (integer) | `modules/RecipeList.lua` (repaints the rows), `modules/Shopping.lua` (reconciles the list), `modules/TreeView.lua` (rebuilds the open trees), `modules/MatsBar.lua` (the account-wide mats bar scans again and recounts in place, or lays the bar again, as on a bag change; while the account mode is off only the header's switch is lit again, and an empty bar may show or hide with it) |
| `BAGS_CHANGED` (`Ka0s_TradeCraft_BagsChanged`) | `modules/Counts.lua`, once per debounced `BAG_UPDATE_DELAYED` | the new generation (integer) | `modules/Holdings.lua` (arms its bump), `modules/MatsBar.lua` (scans the bags again), `modules/RecipeList.lua` (repaints the rows), `modules/Shopping.lua` (reconciles the list), `modules/Tracker.lua` (rechecks), `modules/TreeView.lua` (rebuilds the open trees) |
| `KNOWN_CHANGED` (`Ka0s_TradeCraft_KnownChanged`) | `modules/Known.lua`, a refresh that changed a learned set | `parentSkillLineID` | `modules/RecipeFacts.lua` (drops its cache), `modules/RecipeList.lua` (repaints the rows), `modules/RecipeTaught.lua` (forgets its answers), `modules/Tooltip.lua` (forgets its memo), `modules/Tracker.lua` (rechecks), `modules/TreeView.lua` (rebuilds the open trees) |
| `RECIPE_SELECTED` (`Ka0s_TradeCraft_RecipeSelected`) | `modules/RecipeTree.lua`, from EventRegistry's `ProfessionsRecipeListMixin.Event.OnRecipeSelected` (M5) | `recipeID` | `modules/RecipeTree.lua` (follows it in both placements while not pinned) |
| `TRACK_CHANGED` (`Ka0s_TradeCraft_TrackChanged`) | `modules/Tracker.lua` (M7), on add, remove or a count change | none | none on the bus |
| `SHOP_CHANGED` (`Ka0s_TradeCraft_ShopChanged`) | `modules/Shopping.lua` (M7), on add, buy, remove or clear | none | `modules/ShoppingWindow.lua` (repaints) |
| `FDB_LOADED` (`Ka0s_TradeCraft_ForeverDBLoaded`) | `modules/Classify.lua`, a frame after a ForeverDB load this addon asked LibKa0s-ForeverDB-1.0's scheduler for (`RequestLoad`'s `onDone`; PL-R-TradeCraft SCHED) | `ok` (boolean), `reason`, `which` (`"base"` or `"full"`) | `modules/ReagentBadges.lua` (repaints the recipe on screen), `modules/RecipeCard.lua` (forgets its zones), `modules/RecipeTaught.lua` (forgets its answers), `modules/Shopping.lua` (lands the adds queued on the base load), `modules/Tooltip.lua` (forgets its memo), `modules/TreeView.lua` (rebuilds the open trees) |
| `TREE_TOGGLE` (`Ka0s_TradeCraft_TreeToggle`) | `modules/ReagentBadges.lua`, the schematic's "Recipe tree ›" button (M4; renamed from `TREE_OPEN` in v0.2.0's M2) | `recipeID` | `modules/RecipeTree.lua` (`RT.ToggleFromButton`: hides the tree when it is shown, following and on that recipe, else shows that recipe) |
| `SHOP_ADD` (`Ka0s_TradeCraft_ShopAdd`) | `modules/ReagentBadges.lua`, the schematic's "Add to shopping list" button (M4), the Recipe tree's action bar (M5; the footer until v0.2.0's M3), a Recipe tree row's menu (`modules/TreeNav.lua`, qty 1) and a recipe row's right-click menu in the Professions window (`modules/RecipeList.lua`, R9-TC1, qty 1) | `recipeID`, `qty` | `modules/Shopping.lua` (M7: adds, then the window opens) |
| `TRACK_ADD` (`Ka0s_TradeCraft_TrackAdd`) | `modules/TreeView.lua`, the Recipe tree action bar's "Add to tracker ×N" (M5; the footer until v0.2.0's M3); a Recipe tree row's menu (`modules/TreeNav.lua`, qty 1) and a recipe row's right-click menu in the Professions window (`modules/RecipeList.lua`, R9-TC1, qty 1) | `recipeID`, `qty` | `modules/Tracker.lua` (M7) |

The Subscribers cells are the `RegisterMessage(NS.MSG.…)` call sites (`tests/test_docs.lua` holds
them to the code).

The catalog is strict (LibKa0s-Bus-1.0's `Catalog`), so a misspelled name raises. `NS.Bus` is the
same table as `NS.MSG`, the spelling the plan's interfaces use. Besides its `KNOWN_CHANGED`
subscription, `modules/RecipeFacts.lua`'s cache is invalidated directly by `modules/Known.lua` when a
profession becomes readable. Round 3 R4 changed no message: the retired used-in window only ever subscribed
through `NS.TreeView`'s open-view refreshes.
