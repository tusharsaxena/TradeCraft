local addonName, NS = ...
-- core/Bus.lua — every message name, declared once (architecture-§4), and the bus record that
-- stands subscriptions down and back up with the addon (LibKa0s-Bus-1.0).
--
-- A misspelled literal is a message nobody receives and nothing goes red; through these constants
-- the same typo is a nil name, and the Catalog makes a publisher's typo raise too.

local Bus = LibStub and LibStub("LibKa0s-Bus-1.0", true)
if not Bus then
    -- Degrade, never error: a target stub with the library table's surface. It keeps its targets,
    -- so the stand-down still takes every event and message down (slash-commands-§7, review
    -- F-010); the degraded load re-registers nothing on stand-up (a /reload brings it back).
    Bus = {
        New = function(_, d)
            local targets = {}
            return {
                name = d and d.name,
                NewTarget = function()
                    local AceEvent = LibStub and LibStub("AceEvent-3.0", true)
                    if not AceEvent then return nil end
                    local t = {}
                    AceEvent:Embed(t)
                    targets[#targets + 1] = t
                    return t
                end,
                StandDown = function()
                    for _, t in ipairs(targets) do
                        t:UnregisterAllEvents()
                        t:UnregisterAllMessages()
                    end
                    return #targets
                end,
                StandUp   = function() return 0, {} end,
            }
        end,
        Catalog = function(_, messages) return messages end,
    }
end
NS.__busLib = Bus   -- the surface-parity case reads the stub through this

-- The one publisher target (SendMessage fans out to every receiver).
NS.bus = NS.bus or {}
LibStub("AceEvent-3.0"):Embed(NS.bus)

-- Every consumer registers on its OWN target from here (CallbackHandler keys by message+target).
NS.busRecord = Bus:New{ name = addonName, isDown = function() return NS.IsStoodDown() end }
function NS.NewBusTarget() return NS.busRecord:NewTarget() end
function NS.BusStandDown() return NS.busRecord:StandDown() end
function NS.BusStandUp()
    local replayed, rejected = NS.busRecord:StandUp()
    if #rejected > 0 and NS.State.debug then
        NS.Debug("Bus", "rejected on stand-up: %s", NS.DebugList(rejected))
    end
    return replayed
end

-- <Event> is PascalCase and names what happened (naming-cheatsheet). Senders and payloads:
NS.MSG = Bus.Catalog(addonName, {
    -- core/TradeCraft.lua NS.ToggleTestMode and the combat end of test mode. Payload: on (boolean).
    TEST_MODE_CHANGED = "Ka0s_TradeCraft_TestModeChanged",
    -- modules/Counts.lua, once per debounced BAG_UPDATE_DELAYED. Payload: the new generation (integer).
    BAGS_CHANGED      = "Ka0s_TradeCraft_BagsChanged",
    -- modules/Holdings.lua, once per debounced change of the bank and alt counts (its data addon's
    -- callback, a bag bump, the list.elsewhere switch). Payload: the new generation (integer).
    HOLDINGS_CHANGED  = "Ka0s_TradeCraft_HoldingsChanged",
    -- modules/Known.lua, when a refresh changed a profession's learned set. Payload: parentSkillLineID.
    KNOWN_CHANGED     = "Ka0s_TradeCraft_KnownChanged",
    -- modules/RecipeTree.lua, when the Professions window's recipe list selects a recipe
    -- (EventRegistry's ProfessionsRecipeListMixin.Event.OnRecipeSelected). Payload: recipeID.
    RECIPE_SELECTED   = "Ka0s_TradeCraft_RecipeSelected",
    -- modules/Tracker.lua (the plan's M7), when a tracked recipe or its count changes. No payload.
    TRACK_CHANGED     = "Ka0s_TradeCraft_TrackChanged",
    -- modules/Shopping.lua (the plan's M7), when an entry is added or removed, or the bags lowered
    -- what is left to buy; the shopping window repaints on it. No payload.
    SHOP_CHANGED      = "Ka0s_TradeCraft_ShopChanged",
    -- modules/Classify.lua, a frame after a ForeverDB load this addon asked LibKa0s-ForeverDB-1.0's
    -- scheduler for (RequestLoad's onDone). Payload: ok (boolean), reason, which ("base" | "full").
    FDB_LOADED        = "Ka0s_TradeCraft_ForeverDBLoaded",
    -- modules/ReagentBadges.lua, the schematic's "Recipe tree ›" button (the plan's M4); the Recipe tree
    -- (modules/RecipeTree.lua RT.ToggleFromButton) shows that recipe, or hides when it already
    -- follows it (v0.2.0's M2). Payload: recipeID.
    TREE_TOGGLE       = "Ka0s_TradeCraft_TreeToggle",
    -- modules/ReagentBadges.lua, the schematic's "Add to shopping list" button (the plan's M4), and the
    -- Recipe tree's footer (M5); modules/Shopping.lua (M7) adds the recipe's vendor mats.
    -- Payload: recipeID, qty (integer).
    SHOP_ADD          = "Ka0s_TradeCraft_ShopAdd",
    -- modules/TreeView.lua, the Recipe tree footer's "Add to tracker ×N" (the plan's M5); modules/Tracker.lua
    -- (M7) tracks the recipe. Payload: recipeID, qty (integer).
    TRACK_ADD         = "Ka0s_TradeCraft_TrackAdd",
})

-- The plan's spelling (its M2 interfaces read `NS.Bus.<NAME>`): the same catalog, one table.
NS.Bus = NS.MSG
