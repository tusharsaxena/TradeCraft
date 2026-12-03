local _, NS = ...
-- core/Compat.lua — NS.Compat, every client call Ka0s TradeCraft makes outside the library's majors
-- (compat). The ForeverDB reads are LibKa0s-ForeverDB-1.0's (core/ForeverDBSetup.lua); what is
-- left is here. The scaffold needs four: the secret guard, the combat lockdown, an item's icon (the
-- mats bar's sample) and the probe's presence check. Each later milestone adds its own reads here (bags, the trade-skill API, links).
--
-- THE RULES: globals read bare at call time, a value that may be secret meets nothing but IsSecret
-- first, a missing API answers its documented absent value and never raises.
--
-- WoW Forever only (clients-§9): nothing here branches on the client.

NS.Compat = NS.Compat or {}
local Compat = NS.Compat

local CompatLib = LibStub and LibStub("LibKa0s-Compat-1.0", true)

--- True when `v` is a 12.0 secret value. Exactly one boolean. The library's answer, or the same
--- one-rung body: for a GUARD "the library is absent" is not "the client has no secrets".
Compat.IsSecret = CompatLib and CompatLib.IsSecret or function(v)
    return issecretvalue ~= nil and issecretvalue(v) and true or false
end

--- InCombatLockdown() as a plain boolean (false without the API).
--- @return boolean
function Compat.InCombatLockdown()
    return InCombatLockdown ~= nil and InCombatLockdown() == true
end

--- An item's icon texture (C_Item.GetItemIconByID, which needs no item cache), or nil.
--- @param itemID number
--- @return number|string|nil
function Compat.ItemIcon(itemID)
    if type(itemID) ~= "number" or not (C_Item and C_Item.GetItemIconByID) then return nil end
    local icon = C_Item.GetItemIconByID(itemID)
    if Compat.IsSecret(icon) then return nil end
    return icon
end

--- What a dotted global path holds on this client, by type: "function", "table", "number" and so
--- on, or "missing" when any step is absent. `/tc probe` reads it; nothing is called.
--- @param path string e.g. "C_TradeSkillUI.OpenRecipe"
--- @return string
function Compat.PathType(path)
    local node = _G
    for part in tostring(path):gmatch("[^%.]+") do
        if type(node) ~= "table" then return "missing" end
        node = node[part]
        if node == nil then return "missing" end
    end
    return type(node)
end
