# Module map — Ka0s TradeCraft

Every non-vendored file the TOC loads, in load order, with its one responsibility. The TOC's `#`
section headers fix the folder order `libs → locales → core → defaults → modules → settings`
(layout-§1); inside `core/` the order is what each file resolves at load, and each load-bearing
position says so beside its TOC line (toc-file-§5).

| File | Responsibility | Load-order note |
|---|---|---|
| `locales/enUS.lua` | `NS.L` with its key-is-the-string fallback | creates `NS.L`, read at load by Namespace and every settings file |
| `core/Namespace.lua` | folder name, version fallback, `[TC]` chat tag, `NS.SLASH`, library-missing sentence | first core file: every file reads it |
| `core/MediaSetup.lua` | `NS.Icon`, `NS.MediaFont`, `RegisterLSM` (LibKa0s-Media-1.0) | before Constants, which resolves `FONT_MONO` from it |
| `core/Constants.lua` | brand, logo paths, monospace face, minimap path, `LAYERS`, the window's, the tree's, the docked panel's, the bar's, the shopping window's and the tracker's metrics, the category order | read at load by the setup files below |
| `core/State.lua` | session-only state: the debug flag, test mode | conventional |
| `core/EnvSetup.lua` | `NS.Meta`, `NS.Version` (LibKa0s-Env-1.0) | conventional |
| `core/CoreSetup.lua` | `NS.Print`, the SafeRegister family, the skin chrome, the `MakeCloseButton` wrapper (LibKa0s-Core-1.0) | before everything that prints |
| `core/SkinSetup.lua` | the skin owner and its pip, dim and badge tokens, `NS.Skin`, the stored choice, the picker, the `skin` verb (LibKa0s-Skin-1.0) | registers at load; `NS.DEFAULT_SKIN` read by defaults |
| `core/Compat.lua` | `NS.Compat`: the secret guard, combat lockdown, an item's icon, the probe's path reads, the bag count, an item's class, the trade-skill reads, the recipe list frame and its row initializer, `ContinueOnAddOnLoaded`, the SchematicForm and its two hooks, the pcall-guarded `Field` / `Call` / `Shown` reads, Auctionator's frame, the map reads, and the Mats tree's: item names and their load request, link parsing, modifier keys, the global post-hook, EventRegistry callbacks, ProfessionsFrame and the width of its right-edge side tabs, whether the merchant window is open, and the mats bar's: the bag scan (`BagItems`), an item's link and the chat link insert, and the extras': world positions (`MapWorldPos`, `PlayerWorldPos`) and the merchant (`MerchantNumItems`, `MerchantItemID`, `MerchantItem`, `BuyMerchantItem`) | read inside functions |
| `core/Format.lua` | `NS.Format`: money (`1g 2s 3c`), a drop chance as a percent and a gathered subtype's label, shared by the badges' detail line and the Mats tree's source list | read inside functions |
| `core/Bus.lua` | `NS.MSG` (and its alias `NS.Bus`): the test-mode edge, the data core's six messages, the badges' `TREE_OPEN` and `SHOP_ADD`, the tree's `TRACK_ADD`, the shopping list's `SHOP_CHANGED` and the tracker's `TRACK_CHANGED`; the bus record and targets (LibKa0s-Bus-1.0) | before any subscriber |
| `core/WidgetsSetup.lua` | `NS.Widgets` (LibKa0s-Widgets-1.0): TestStrip, HeaderButtons, DragHandle; `NS.Pool` (LibKa0s-Pool-1.0, or its documented local copy) | conventional (read at call time) |
| `core/LifecycleSetup.lua` | the stand-down latch, `NS.StoodDownRefusal` (LibKa0s-Lifecycle-1.0) | before PerfSetup, which hands it to Perf |
| `core/PerfSetup.lua` | `NS.Perf` with the `tree`, `bar`, `bags`, `known`, `rows`, `filter` and `badges` buckets, `NS.PerfParent`, `NS.PerfBracket(key, fn)` (the one bracket every module uses) (LibKa0s-Perf-1.0) | before any file taking `NS.Perf` as an upvalue |
| `core/DebugLogSetup.lua` | `NS.DebugLog`, `NS.Debug` and its gates (LibKa0s-DebugLog-1.0) | after Constants, State and CoreSetup |
| `core/TradeCraft.lua` | AceAddon registration, the event dispatcher (`NS.FEATURE_EVENTS`), `NS.STAND_DOWN` / `NS.STAND_UP`, `OnInitialize` / `OnEnable`, test mode | after CoreSetup: reclaims `NS.Print` from AceConsole; before every file that appends a row |
| `core/Database.lua` | AceDB store and the migration runner | conventional |
| `core/LauncherSetup.lua` | the launcher object with its Mats bar row (LibKa0s-Launcher-1.0), registered OnEnable | conventional |
| `core/ForeverDBSetup.lua` | `NS.ForeverDB` (LibKa0s-ForeverDB-1.0, or its all-absent stand-in) | read inside functions; nothing here loads ForeverDB |
| `core/RecipesSetup.lua` | `NS.Recipes` (LibKa0s-Recipes-1.0, or its empty stand-in) | read inside functions; the library builds on its first lookup |
| `core/WaypointSetup.lua` | `NS.Waypoint` (LibKa0s-WaypointArrow-1.0, or its stub): `Pick(src)`, the nearest ForeverDB spot of a source on the player's continent (Spots read only while ForeverDB is loaded), `To(src)` the arrow at it, `Clear` | conventional; appends a stand-down (suspend) and a stand-up (resume) step at load |
| `defaults/Profile.lua` | `NS.defaults`, the only place a default is written | read by the schema rows at load |
| `defaults/MatCategories_Forever.lua` | `NS.MAT_CATEGORIES` and `NS.MAT_SUBCLASS`, the mat-category seed (GENERATED by `tools/seeds/matcats.py`) | read by `modules/Classify.lua` at call time |
| `modules/Counts.lua` | `NS.Counts`: bag counts cached per generation, the debounced `BAG_UPDATE_DELAYED` bump, `BAGS_CHANGED` | appends an event row, a stand-down and a stand-up step at load |
| `modules/Known.lua` | `NS.Known`: the per-character learned-recipe cache, keyed by parent skill line, refreshed on a 0.2 s debounce, `KNOWN_CHANGED` | appends two event rows at load |
| `modules/RecipeFacts.lua` | `NS.RecipeFacts`: a recipe's reagents and yield, the live schematic first, LibKa0s-Recipes-1.0 after; `Version()` per invalidation | takes a bus target at load |
| `modules/Craftability.lua` | `NS.Craft`: craftable now, the pip state and the "+N" from known sub-recipes (a batched, bounded simulation), memoized | conventional |
| `modules/Classify.lua` | `NS.Classify`: an item's primary source badge, its source list, its vendors ranked best first (`RankVendors`, `BestVendor`) and its mat category (`Category`, and `MatCategory`, nil for an item that is no mat) | conventional; nothing here loads ForeverDB but `LoadSources` |
| `modules/RecipeList.lua` | `NS.RecipeList`: the mats pip on each recipe row (a ScrollBox init callback, latch-gated, state in a weak-keyed side table), the Have mats chip and its time-sliced full pass (run only while the list is shown, generation-guarded) | takes a bus target and appends an event row, a stand-down and a stand-up step at load |
| `modules/ReagentBadges.lua` | `NS.ReagentBadges`: the source badge on each Basic reagent slot of the SchematicForm (a `hooksecurefunc` on `Init` and the `AllocationsModified` callback, latch-gated, badges in a weak-keyed side table), its detail line, the "Mats tree" and "+ Shopping list" buttons, the first-use ForeverDB load (deferred out of combat); `AllocationsModified` coalesced, hook bodies pcall-guarded, repaints on `FDB_LOADED` and recolors on a skin switch | appends two event rows, a stand-down and a stand-up step at load |
| `modules/TestMode.lua` | test mode's sample mats and sample recipe (the tree's in `NS.TreeModel`'s node shape) | conventional |
| `modules/TreeModel.lua` | `NS.TreeModel`: `Build(root, qty)`, a recipe or item expanded into reagents and sub-recipes (madeMin batches, depth cap, cycle guard, bag stock handed out once from one pool, uncached placeholders requested once a session, failed loads marked), an item's "used in" root (`{ itemID, usedIn = true }`: the recipes taking it, known first), `Rollup(node)`, what is left to gather and buy, and `Leaves(node)`, every leaf's have and need (the tracker's progress) | conventional |
| `modules/TreeView.lua` | `NS.TreeView`: the tree view both hosts draw (pooled toggle + select rows, the selected node's sources, the footer's stepper, "Track xN" and "+ Shopping list"), the first open's ForeverDB loads | appends the `PLAYER_REGEN_ENABLED` and `ITEM_DATA_LOAD_RESULT` rows, handlers on `NS.addon`, a stand-down step and a bus target at load |
| `modules/TreeWindow.lua` | `NS.TreeWindow`, the standalone Mats tree window (`ShowRecipe`, `ShowItem(item[, "usedIn"])`); the item link's Alt+click post-hook; the Show window binding's button | publishes `NS.BINDINGS` for the General page; appends a stand-up step |
| `modules/TreePanel.lua` | `NS.TreePanel`: the tree docked on ProfessionsFrame's right edge (past other addons' side tabs) with its collapse tab; the `RECIPE_SELECTED` sender (an EventRegistry callback) and the `TREE_OPEN` subscriber | takes a bus target and appends stand-down and stand-up steps at load |
| `modules/MatsBar.lua` | `NS.MatsBar`, the mats bar HUD: the model (a bag scan by mat category, in `bar.order`, less `bar.hidden`, once per bag generation), the host frame and the Master controls, the three pools and the slot buttons both layouts draw, the clicks (used-in tree, chat link, hide), the hidden list and the category order, the `bar` verb's act | appends three event rows, two handlers on `NS.addon`, a stand-down step and a bus target (`BAGS_CHANGED`) at load |
| `modules/MatsBarBar.lua` | `NS.MatsBarBar`: the bar layout (one button per category) and the category's flyout (header, a five-wide grid, the hint; up or down by screen half, on hover or click) | conventional (called at call time) |
| `modules/MatsBarGrid.lua` | `NS.MatsBarGrid`: the grid layout, one row per category, sorted by count or by name | conventional (called at call time) |
| `modules/Tooltip.lua` | `NS.Tooltip`: the TradeCraft block on an item tooltip (`Lines(itemID, opts)`: brand, source badge and best source, Shift every source, "Used in N of your recipes", held and bar category) through LibKa0s-TooltipBlock-1.0's Item post call, else GameTooltip's `OnTooltipSetItem` (`Attach`, `Mode`); never loads ForeverDB, cheap lines only in combat | appends a stand-up (attach, once) and a stand-down step at load |
| `modules/Shopping.lua` | `NS.Shopping`: the per-character shopping list (`Add(recipeID, qty)`: the roll-up's vendor leaves, `Remove`, `Clear`, `List`, `Bought`), the merchant match (`OnMerchantShow`), the `shop` verb's act; the `SHOP_ADD` subscriber and `SHOP_CHANGED` sender | appends two event rows (`MERCHANT_SHOW`, `MERCHANT_CLOSED`), their handlers and a bus target at load |
| `modules/ShoppingWindow.lua` | `NS.ShoppingWindow`: "Buy missing mats" beside MerchantFrame (pooled rows with a checkbox each, "not sold here" grayed, the total, Later and Buy); `BuyMerchantItem` only in the Buy click, never in combat, once per ticked row, the merchant slot read again first | appends an event row (`ITEM_DATA_LOAD_RESULT`), its handler, a stand-down step and a bus target (`SHOP_CHANGED`) at load |
| `modules/Tracker.lua` | `NS.Tracker`: the per-character tracked recipes xN (`Add`, `Remove`, `List`, `Progress`: the tree's leaves), the movable, lockable list with a progress bar per leaf colored by kind, the one toast when craftable (LibKa0s-Toast-1.0), the `track` verb's act; the `TRACK_ADD` subscriber and `TRACK_CHANGED` sender | appends an event row (`ITEM_DATA_LOAD_RESULT`), its handler, stand-down and stand-up steps and a bus target (`TRACK_ADD`, `BAGS_CHANGED`, `KNOWN_CHANGED`) at load |
| `modules/Probe.lua` | `NS.Probe`, `/tc probe`'s report | conventional |
| `modules/Diagnostics.lua` | the diagnostics report's sections | read at run time |
| `settings/Schema.lua` | the schema and the single write seam (LibKa0s-Schema-1.0) | before Slash, OptionsSetup and the pages |
| `settings/Slash.lua` | `NS.COMMANDS` and the dispatcher (LibKa0s-Slash-1.0) | before the landing spec reads it |
| `settings/OptionsSetup.lua` | the panel descriptor, `NS.Helpers` (LibKa0s-Options-1.0) | before every page file |
| `settings/RowMakers.lua` | `NS.Settings`: the row makers and checks | before every page file |
| `settings/General.lua` | landing spec, Master controls, the Appearance and Keybindings tabs | first page registered |
| `settings/Pages.lua` | the five feature pages and their rows; the Mats bar page's own tab (the category order's up/down list and the Hidden mats list) | after General, before Profiles |
| `settings/Profiles.lua` | the AceDBOptions Profiles page | last page registered |

`Bindings.xml` sits at the root beside the TOC and is never a TOC line (launcher-§6).
`tools/seeds/matcats.py`, its rulings `tools/seeds/matcats_rulings.json` and its gate
`tools/seeds/test_matcats.py` generate the category seed ([validate-seeds.md](validate-seeds.md)); they
are never TOC lines.
`libs/LibKa0s/` and `tests/_kit/` are vendored from LibKa0s v1.125.0 + 46b24638 (pre-release) and
never edited.
