local _, NS = ...
-- modules/Classify.lua — NS.Classify: an item's primary source badge, every source ForeverDB names
-- for it, and its mat category (the plan's M2, the design's §6.2).
--
-- PRIMARY, first match wins: an unlimited vendor ("vendor"); a recipe makes it ("crafted", from
-- LibKa0s-Recipes-1.0's ByMade); gathered, with a subtype: a herb or mining node (an object source
-- whose name is in the gathering-node list), skinning, fishing (the category seed says Fish), a mob
-- drop, a container; else "unknown".
--
-- NOTHING HERE LOADS ForeverDB. Its sources are read only once the base addon is loaded (by
-- Classify:LoadSources, which the Mats tree and the reagent badges call where the player asked for
-- them, or by another addon); until then, and whenever ForeverDB is missing, fails to load or is
-- reshaped, Primary falls back to the recipe table and the item's category (Herb, Ore, Stone,
-- Leather and Fish count as gathered) and Sources answers nil. So a tooltip hover never loads it.
-- The same category fallback closes the ForeverDB path too: an item its rows do not place (no
-- curated node, no rows at all) still answers by its category, so loading ForeverDB never turns a
-- herb badge into "unknown".
--
-- CATEGORY: the generated seed (defaults/MatCategories_Forever.lua NS.MAT_CATEGORIES) first, then
-- the item's trade-goods subclass (NS.MAT_SUBCLASS), then "Other".

NS.Classify = NS.Classify or {}
local Classify = NS.Classify

-- The category fallback's gathered subtypes (the design: Herb / Metal & Stone / Leather, plus Fish).
local GATHERED_BY_CATEGORY = { Herb = "herb", Ore = "mining", Stone = "mining", Leather = "skinning", Fish = "fishing" }
local NODE_SUB = { herbalism = "herb", mining = "mining" }
local TRADE_GOODS = 7

local function fdb() return NS.ForeverDB end

-- Whether ForeverDB's lookups may be read now without loading anything.
local function sourcesReady()
    local F = fdb()
    if not F.IsLoaded() then return false end
    return (F.Available()) == true
end

--- Load the base ForeverDB addon (its first lookup), where the player asked for sources. Refused in
--- combat (the load is a 12 MB hitch); answers whether sources can be read now.
--- @return boolean
function Classify:LoadSources()
    if NS.Compat.InCombatLockdown() then return false end
    return (fdb().Available()) == true
end

--- An item's mat category: one of the fourteen keys of core/Constants.lua C.CATEGORIES.
--- @param itemID number
--- @return string
function Classify:Category(itemID)
    if type(itemID) ~= "number" then return "Other" end
    local seeded = NS.MAT_CATEGORIES and NS.MAT_CATEGORIES[itemID]
    if seeded then return seeded end
    local classID, subclassID = NS.Compat.ItemClass(itemID)
    if classID == TRADE_GOODS and NS.MAT_SUBCLASS then
        return NS.MAT_SUBCLASS[subclassID] or "Other"
    end
    return "Other"
end

local function unlimitedVendor(src)
    local info = src.vendorInfo
    if type(info) ~= "table" then return #(src.vendors or {}) > 0 end
    for _, v in ipairs(info) do
        if not v.limited then return true end
    end
    return false
end

-- The gathering-node subtype of the item's object sources, or nil.
local function nodeSub(src)
    for _, o in ipairs(src.objects or {}) do
        local obj = fdb().Object(o.id)
        local node = obj and NS.Recipes.GatherNode(obj.name)
        if node and NODE_SUB[node.prof] then return NODE_SUB[node.prof] end
    end
    return nil
end

-- The gathered subtype from ForeverDB's rows (src may be nil: no source rows at all).
local function gatheredSub(itemID, src)
    local sub = src and nodeSub(src)
    if sub then return sub end
    if #fdb().SkinnedFrom(itemID) > 0 then return "skinning" end
    if Classify:Category(itemID) == "Fish" then return "fishing" end
    if src and #(src.creatures or {}) > 0 then return "drop" end
    if src and #(src.items or {}) > 0 then return "container" end
    return nil
end

local function crafted(itemID)
    return #NS.Recipes.ByMade(itemID) > 0
end

-- Primary with ForeverDB readable.
local function primaryWithSources(itemID)
    local src = fdb().ItemSources(itemID)
    if src and unlimitedVendor(src) then return "vendor", nil end
    if crafted(itemID) then return "crafted", nil end
    local sub = gatheredSub(itemID, src) or GATHERED_BY_CATEGORY[Classify:Category(itemID)]
    if sub then return "gathered", sub end
    return "unknown", nil
end

--- An item's primary source: kind "vendor" | "crafted" | "gathered" | "unknown", and for gathered a
--- subtype "herb" | "mining" | "skinning" | "fishing" | "drop" | "container".
--- @param itemID number
--- @return string kind, string|nil sub
function Classify:Primary(itemID)
    if type(itemID) ~= "number" then return "unknown", nil end
    if sourcesReady() then return primaryWithSources(itemID) end
    if crafted(itemID) then return "crafted", nil end
    local sub = GATHERED_BY_CATEGORY[Classify:Category(itemID)]
    if sub then return "gathered", sub end
    return "unknown", nil
end

local function add(out, kind, id, name, chance)
    out[#out + 1] = { kind = kind, id = id, name = name, chance = chance }
end

local function nameOf(rec) return rec and rec.name or nil end

-- The drop, object and container rows; a nameless object is left out (ForeverDB's docs: the host's).
local function addRows(out, src)
    local F = fdb()
    for _, c in ipairs(src.creatures or {}) do add(out, "drop", c.id, nameOf(F.NPC(c.id)), c.chance) end
    for _, o in ipairs(src.objects or {}) do
        local name = nameOf(F.Object(o.id))
        if name then add(out, "object", o.id, name, o.chance) end
    end
    for _, i in ipairs(src.items or {}) do add(out, "container", i.id, nameOf(F.Item(i.id)), i.chance) end
end

local function addVendors(out, src)
    local F = fdb()
    for _, v in ipairs(src.vendorInfo or {}) do
        out[#out + 1] = { kind = "vendor", id = v.id, name = nameOf(F.NPC(v.id)), price = v.price,
                          limited = v.limited == true, stock = v.stock }
    end
end

--- Every source ForeverDB names for the item, { { kind, id, name, chance, price, limited, stock,
--- zone }, ... } (kind "drop" | "object" | "container" | "vendor" | "skinning"; zone is the Mats
--- tree's to fill from Spots). {} when ForeverDB is readable and names none; nil when it is not.
--- @param itemID number
--- @return table|nil
function Classify:Sources(itemID)
    if type(itemID) ~= "number" or not sourcesReady() then return nil end
    local out, src = {}, fdb().ItemSources(itemID)
    if src then
        addRows(out, src)
        addVendors(out, src)
    end
    for _, s in ipairs(fdb().SkinnedFrom(itemID)) do add(out, "skinning", s.id, s.name, s.chance) end
    return out
end
