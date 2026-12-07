# Message bus — Ka0s TradeCraft

Every message TradeCraft sends on its bus: who sends it, what it carries and who listens. This page
holds the hub's Message Bus table, spilled here once the catalog passed ten messages (11 on
2026-12-07, documentation-§3 Tier 2); [ARCHITECTURE.md](ARCHITECTURE.md) keeps a summary and a
pointer. The source of truth is `NS.MSG` in `core/Bus.lua`, whose comments name each sender and
payload; add a row here whenever a message is added there ([common-tasks.md](common-tasks.md)).

| Message | Sender | Payload |
|---|---|---|
| `TEST_MODE_CHANGED` (`Ka0s_TradeCraft_TestModeChanged`) | `core/TradeCraft.lua`, every test-mode edge | `on` (boolean) |
| `HOLDINGS_CHANGED` (`Ka0s_TradeCraft_HoldingsChanged`) | `modules/Holdings.lua`, once per debounced change of the bank and alt counts (its data addon's callback, a change of data addon, a bag bump, the `list.elsewhere` switch; never while stood down); the recipe list repaints, the open trees rebuild and the shopping list reconciles on it | the new generation (integer) |
| `BAGS_CHANGED` (`Ka0s_TradeCraft_BagsChanged`) | `modules/Counts.lua`, once per debounced `BAG_UPDATE_DELAYED`; the open trees rebuild and the mats bar scans the bags again on it | the new generation (integer) |
| `KNOWN_CHANGED` (`Ka0s_TradeCraft_KnownChanged`) | `modules/Known.lua`, a refresh that changed a learned set | `parentSkillLineID` |
| `RECIPE_SELECTED` (`Ka0s_TradeCraft_RecipeSelected`) | `modules/RecipeTree.lua`, from EventRegistry's `ProfessionsRecipeListMixin.Event.OnRecipeSelected` (M5); the Recipe tree follows it in both placements while it is not pinned | `recipeID` |
| `TRACK_CHANGED` (`Ka0s_TradeCraft_TrackChanged`) | `modules/Tracker.lua` (M7), on add, remove or a count change | none |
| `SHOP_CHANGED` (`Ka0s_TradeCraft_ShopChanged`) | `modules/Shopping.lua` (M7), on add, buy, remove or clear; the shopping window repaints | none |
| `FDB_LOADED` (`Ka0s_TradeCraft_ForeverDBLoaded`) | `modules/TreeView.lua` after the first open's `LoadFull()` (M5); `modules/ReagentBadges.lua` repaints the recipe on screen on it and every open tree rebuilds | `ok` (boolean), `reason` |
| `TREE_TOGGLE` (`Ka0s_TradeCraft_TreeToggle`) | `modules/ReagentBadges.lua`, the schematic's "Recipe tree ›" button (M4; renamed from `TREE_OPEN` in v0.2.0's M2); `modules/RecipeTree.lua` `RT.ToggleFromButton` hides the tree when it is shown, following and on that recipe, else shows that recipe | `recipeID` |
| `SHOP_ADD` (`Ka0s_TradeCraft_ShopAdd`) | `modules/ReagentBadges.lua`, the schematic's "+ Shopping list" button (M4), and the Recipe tree's action bar (M5; the footer until v0.2.0's M3); `modules/Shopping.lua` subscribes (M7) | `recipeID`, `qty` |
| `TRACK_ADD` (`Ka0s_TradeCraft_TrackAdd`) | `modules/TreeView.lua`, the Recipe tree action bar's "Track xN" (M5; the footer until v0.2.0's M3); `modules/Tracker.lua` subscribes (M7) | `recipeID`, `qty` |

The catalog is strict (LibKa0s-Bus-1.0's `Catalog`), so a misspelled name raises. `NS.Bus` is the
same table as `NS.MSG`, the spelling the plan's interfaces use. `modules/RecipeFacts.lua` subscribes
to `KNOWN_CHANGED` (its cache); `modules/Known.lua` also invalidates it directly when a profession
becomes readable. Round 3 R4 changed no message: the retired used-in window only ever subscribed
through `NS.TreeView`'s open-view refreshes.
