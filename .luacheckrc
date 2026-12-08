std = "lua51"
max_line_length = false
codes = true

-- Only vendored and frozen trees are out of scope; the test tree is linted (lint).
exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "docs/revendor/", "_dev/", "tests/_kit/" }
ignore = { "212/self", "212/event" }

globals = {
  "TradeCraftDB",                -- the SavedVariables write target
  "TradeCraftPerfDB",            -- the perf capture ring (core/PerfSetup.lua, performance-§5)
  "StaticPopupDialogs",          -- the reset confirmation (settings/General.lua)
  "BINDING_HEADER_TRADECRAFT",   -- the key binding's category title (modules/RecipeTree.lua)
  "UISpecialFrames",             -- Escape closes the Recipe tree window (modules/RecipeTree.lua)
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
  -- the reagent badges (the plan's M4): the post-hook, the form's callback event, Auctionator's
  -- frame under the reagents (read, never written) and the detail line's map reads
  "hooksecurefunc", "EventRegistry", "IsAltKeyDown", "IsShiftKeyDown", "IsControlKeyDown",
  "ProfessionsRecipeSchematicFormMixin", "AuctionatorCraftingInfoProfessionsFrame", "C_Map",
  -- the Recipe tree (the plan's M5): the Alt+click hook leaves the merchant's own buttons alone
  "MerchantFrame",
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
  -- the reagent card list's scroll bar drag (round 5d, modules/TreeCardList.lua)
  "GetCursorPosition",
  -- the recipe card's coins (the window redo's R2, core/Compat.lua Compat.CoinText)
  "C_CurrencyInfo", "GetCoinTextureString",
  -- the mats bar's quality sort and slot border (the window redo's R5, core/Compat.lua Compat.QualityColor)
  "ITEM_QUALITY_COLORS",
  -- the skill bar's gloss (round 3 R1, core/Compat.lua Compat.SetGradient: guarded, the older
  -- SetGradientAlpha without it)
  "CreateColor",
}

-- The harness global is declared here, not in read_globals, so addon source cannot reach it (lint).
files["tests/"] = {
  globals = { "_G.TC_TEST", "_G.TradeCraftDB", "_G.TradeCraftPerfDB" },
}
