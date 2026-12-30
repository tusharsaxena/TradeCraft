std = "lua51"
max_line_length = false
codes = true

-- Only vendored and frozen trees are out of scope; the test tree is linted (lint).
exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }

globals = {
  "TradeCraftDB",                -- the SavedVariables write target
  "TradeCraftPerfDB",            -- the perf capture ring (core/PerfSetup.lua, performance-§5)
  "StaticPopupDialogs",          -- the reset confirmations (settings/General.lua, settings/Pages.lua)
  "BINDING_HEADER_TRADECRAFT",   -- the key binding's category title (modules/RecipeTree.lua)
  "UISpecialFrames",             -- Escape closes the Recipe tree window (modules/RecipeTree.lua)
  "EllesmereUIDB",               -- EllesmereUI's Profession Tabs option, the profile's choice (R9-TC4, Compat.SetEllesmereTabs)
}

read_globals = {
  "_G", "LibStub",
  "CreateFrame", "CreateFont", "UIParent", "tinsert", "date", "time",
  "InCombatLockdown",
  "C_AddOns",
  "debugprofilestop",            -- the perf bracket's clock (performance-§2)
  "Settings", "StaticPopup_Show", "YES", "NO",
  -- TradeCraft's reads (core/Compat.lua)
  "STANDARD_TEXT_FONT", "issecretvalue", "C_Item", "C_TradeSkillUI", "Enum",
  "ProfessionsFrame", "ScrollUtil", "EventUtil",
  "ScrollBoxListMixin",          -- the row initializer's event, for its stand-down unregister
  "Menu",                        -- the recipe row's right-click entries (R9-TC1, Compat.ModifyMenu)
  -- EllesmereUI's profession restyle, read only (R9-TC3, Compat.EllesmereProfessions)
  "EllesmereUI", "EUI_CLIENT_BLOCKED",
  -- the reload the Profession Tabs change waits for (R9-TC4, Compat.ReloadUI)
  "ReloadUI",
  -- the reagent badges (the plan's M4): the post-hook, the form's callback event, Auctionator's
  -- frame under the reagents (read, never written) and the detail line's map reads
  "hooksecurefunc", "EventRegistry", "IsAltKeyDown", "IsShiftKeyDown", "IsControlKeyDown",
  "ProfessionsRecipeSchematicFormMixin", "AuctionatorCraftingInfoProfessionsFrame", "C_Map",
  -- the Recipe tree (the plan's M5): the Alt+click hook leaves the merchant's own buttons alone
  "MerchantFrame",
  -- Shift-click into the open auction house's search box (Compat.AuctionSearch, 2026-12-18): the
  -- modern AH and the legacy one, read and their own search started, never hooked
  "AuctionHouseFrame", "AuctionFrame", "BrowseName", "AuctionFrameBrowse_Search",
  -- the Recipe tree (v0.2.0's M2): the Escape rule's frame time (core/Compat.lua Compat.FrameTime)
  "GetTime",
  -- the mats bar (the plan's M6): the bag scan and the Shift+click chat link
  "C_Container", "ChatEdit_InsertLink", "ChatFrameUtil",
  -- the extras (the plan's M7): the waypoint's world positions, the merchant (core/CompatMerchant.lua:
  -- BuyMerchantItem only in the shopping window's Buy click, and its money check) and the tooltip hook's fallback
  "CreateVector2D", "GetMerchantNumItems", "GetMerchantItemID", "C_MerchantFrame", "GetMerchantItemMaxStack",
  "BuyMerchantItem", "GetMoney", "GameTooltip",
  -- the recipe card (v0.2.0's M5): the Use text's spell and its late load, and Auctionator's public
  -- price API (read only, under pcall)
  "C_Spell", "Spell", "Auctionator",
  -- the bank and alt counts' data addons (TradeCraft #1, #3; core/Compat.lua): their public APIs only
  "LootHistory", "Syndicator",
  -- a source's waypoint through TomTom when it is loaded (R8-TC3; core/Compat.lua): its AddWaypoint only
  "TomTom",
  -- the reagent card list's scroll bar drag (round 5d, modules/TreeCardList.lua)
  "GetCursorPosition",
  -- the recipe row's hover poll: the mouse focus (core/Compat.lua Compat.MouseFocusWithin, TC-37 review)
  "GetMouseFoci",
  -- the recipe card's coins (the window redo's R2, core/Compat.lua Compat.CoinText)
  "C_CurrencyInfo", "GetCoinTextureString",
  -- the mats bar's quality sort and slot border (the window redo's R5, core/Compat.lua Compat.QualityColor)
  "ITEM_QUALITY_COLORS",
  -- the skill bar's gloss (round 3 R1, core/Compat.lua Compat.SetGradient: guarded, the older
  -- SetGradientAlpha without it)
  "CreateColor",
  -- who teaches a recipe (TB-01, core/Compat.lua Compat.PlayerFaction): the other faction's trainers
  "UnitFactionGroup",
}

-- The harness global is declared here, not in read_globals, so addon source cannot reach it (lint).
files["tests/"] = {
  globals = { "_G.TC_TEST", "_G.TradeCraftDB", "_G.TradeCraftPerfDB" },
}

-- ---------------------------------------------------------------------------
-- The narrowed 212s (lint: no top-level ignore, v2.127.0; audit TC-25)
-- ---------------------------------------------------------------------------
-- `ignore = { "212/self", "212/event" }` sat at the top level until 2026-12-08. Removed, it reported
-- 89 warnings, every one W212: two unused `event` arguments (fixed in the source: Counts drops the
-- parameter, TreeView names it `_`) and 87 unused `self`. Each stanza below names ONE file whose
-- receiver the CALL SITE decides, not the body: either an AceAddon/AceEvent handler on `NS.addon`
-- (`addon:OnInitialize()`, `addon:OnEnable()`, and every `NS.addon:On<Feature>` the dispatcher in
-- core/TradeCraft.lua calls as `self[method](self, event, ...)`), or a published
-- `NS.<Module>:Method(...)` surface every caller invokes with a colon, whose body reaches its own
-- module through the file's upvalue (`local SH = NS.Shopping`, ...). Dropping the receiver would
-- rewrite every call site of a surface tests/test_surface_parity.lua pins by name. An unused `self`
-- in any other file, and an unused argument under any other name anywhere, still reports.
-- tests/test_lintconfig.lua keeps it that way.

-- NS:InitDB / NS:RunMigrations, called with a colon from OnInitialize and the profile reload
files["core/Database.lua"]        = { ignore = { "212/self" } }
-- the AceAddon lifecycle hooks (OnInitialize, OnEnable) and OnEnterCombat, a dispatched handler
files["core/TradeCraft.lua"]      = { ignore = { "212/self" } }
-- NS.Waypoint:Pick / :Rank / :Arrow / :Clear, a published colon surface
files["core/WaypointSetup.lua"]   = { ignore = { "212/self" } }
-- NS.Classify:LoadSources / :MatCategory / :Primary / :RankVendors / :Sources
files["modules/Classify.lua"]     = { ignore = { "212/self" } }
-- NS.Counts:Have / :Generation, and the dispatched OnCountsBagUpdate
files["modules/Counts.lua"]       = { ignore = { "212/self" } }
-- NS.Craft:Simulate / :Evaluate / :Possible / :Owned
files["modules/Craftability.lua"] = { ignore = { "212/self" } }
-- NS.Holdings:Source / :Active / :Elsewhere / :Owned / :Generation / :Changed / :Hook / :Unhook
files["modules/Holdings.lua"]     = { ignore = { "212/self" } }
-- NS.Known:Refresh / :IsKnown / :Professions / :Version / :Touch, and the dispatched OnKnownRefresh
files["modules/Known.lua"]        = { ignore = { "212/self" } }
-- the dispatched OnMatsBarCombat and OnMatsBarItemData
files["modules/MatsBar.lua"]      = { ignore = { "212/self" } }
-- the dispatched OnMatsBarSlotItemInfo
files["modules/MatsBarSlot.lua"]  = { ignore = { "212/self" } }
-- NS.ReagentBadges:Refresh / :Hook / :Attach / :IsAttached, and two dispatched handlers
files["modules/ReagentBadges.lua"] = { ignore = { "212/self" } }
-- the dispatched OnCardZoneChanged and OnCardSourceChanged
files["modules/RecipeCard.lua"]   = { ignore = { "212/self" } }
-- the dispatched OnTaughtZoneChanged
files["modules/RecipeTaught.lua"] = { ignore = { "212/self" } }
-- the dispatched OnChoiceRegen
files["modules/ProfessionChoice.lua"] = { ignore = { "212/self" } }
-- NS.RecipeFacts:Get / :MakersOf / :Invalidate / :Version
files["modules/RecipeFacts.lua"]  = { ignore = { "212/self" } }
-- NS.RecipeList:Hook / :Attach / :IsAttached / :Repaint / :SetFilter / :IsFilterOn, and OnRecipeListSource
files["modules/RecipeList.lua"]   = { ignore = { "212/self" } }
-- NS.Shopping:Add / :Remove / :SetNeed / :Clear / :List / :OnMerchantShow, and four dispatched handlers
files["modules/Shopping.lua"]     = { ignore = { "212/self" } }
-- the dispatched OnShoppingItemData
files["modules/ShoppingWindow.lua"] = { ignore = { "212/self" } }
-- NS.Tooltip:Attach, and the dispatched OnTooltipZoneChanged
files["modules/Tooltip.lua"]      = { ignore = { "212/self" } }
-- NS.Tracker:ToastObject / :Progress / :Add / :Remove / :List, and the dispatched OnTrackerItemData
files["modules/Tracker.lua"]      = { ignore = { "212/self" } }
-- NS.TreeChrome:BodyWidth / :HeaderRise, a published colon surface
files["modules/TreeChrome.lua"]   = { ignore = { "212/self" } }
-- NS.TreeModel:MarkFailed / :IsFailed / :Request / :ResetRequests / :Build / :Rollup / :Leaves
files["modules/TreeModel.lua"]    = { ignore = { "212/self" } }
-- NS.TreeView:Create, and the dispatched OnTreeRegen and OnTreeItemData
files["modules/TreeView.lua"]     = { ignore = { "212/self" } }
