local _, NS = ...
-- modules/Classify.lua — NS.Classify: an item's primary source badge, every source ForeverDB names
-- for it, and its mat category (the plan's M2, the design's §6.2).
--
-- PRIMARY, first match wins (the owner's order: crafted > gathered > vendor):
--   1. a recipe makes it: "crafted" (LibKa0s-Recipes-1.0's ByMade);
--   2. a gathering profession: "gathered" with subtype herb or mining (an object source whose name
--      is in the gathering-node list), skinning, fishing (the category seed says Fish), or, with no
--      such row, the item's category (Herb, Ore, Stone, Leather, Fish);
--   3. an UNLIMITED vendor: "vendor" (ForeverDB's vendorInfo entry with no `vendx` stock);
--   4. a mob drop or a container: "gathered" with subtype drop / container;
--   5. a limited vendor and nothing else: "vendor" (it is the item's one source, so buying it is
--      still the way to get it; the shopping list caps it at the stock);
--   6. else "unknown".
-- Nearly every gathered mat is also sold somewhere in limited supply, and ForeverDB does not mark
-- every such listing limited, so no vendor outranks a gathering profession (the in-game report:
-- Earthroot, Peacebloom and Silverleaf badged "Vendor"). An unlimited vendor does outrank a mob drop
-- or a container, so a vendor good with a stray drop row (Empty Vial, Weak Flux) stays "Vendor".
--
-- NOTHING HERE LOADS ForeverDB. Its sources are read only once the base addon is loaded (by
-- Classify:LoadSources, which the Recipe tree and the reagent badges call where the player asked for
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

--- An item's mat category when it is a mat at all (in the seed, or a trade good), else nil: what
--- the mats bar keeps from a bag scan (the plan's M6).
--- @param itemID number
--- @return string|nil
function Classify:MatCategory(itemID)
    if type(itemID) ~= "number" then return nil end
    local seeded = NS.MAT_CATEGORIES and NS.MAT_CATEGORIES[itemID]
    if seeded then return seeded end
    local classID, subclassID = NS.Compat.ItemClass(itemID)
    if classID ~= TRADE_GOODS then return nil end
    return NS.MAT_SUBCLASS and NS.MAT_SUBCLASS[subclassID] or "Other"
end

--- An item's mat category: one of the fourteen keys of core/Constants.lua C.CATEGORIES ("Other"
--- for an item that is no mat).
--- @param itemID number
--- @return string
function Classify:Category(itemID)
    return self:MatCategory(itemID) or "Other"
end

-- Whether `src` names a vendor without a stock limit (a pre-minor-5 shape, vendors without
-- vendorInfo, counts every vendor as unlimited).
local function unlimitedVendor(src)
    local info = src.vendorInfo
    if type(info) ~= "table" then return #(src.vendors or {}) > 0 end
    for _, v in ipairs(info) do
        if not v.limited then return true end
    end
    return false
end

local function anyVendor(src)
    return #(src.vendors or {}) > 0 or #(src.vendorInfo or {}) > 0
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

-- The gathering-profession subtype from ForeverDB's rows, else the item's category (src may be
-- nil: no source rows at all).
local function professionSub(itemID, src)
    local sub = src and nodeSub(src)
    if sub then return sub end
    if #fdb().SkinnedFrom(itemID) > 0 then return "skinning" end
    return GATHERED_BY_CATEGORY[Classify:Category(itemID)]
end

-- The drop / container subtype from ForeverDB's rows, or nil.
local function lootSub(src)
    if #(src.creatures or {}) > 0 then return "drop" end
    if #(src.items or {}) > 0 then return "container" end
    return nil
end

local function crafted(itemID)
    return #NS.Recipes.ByMade(itemID) > 0
end

-- Primary with ForeverDB readable, in the header's order.
local function primaryWithSources(itemID)
    if crafted(itemID) then return "crafted", nil end
    local src = fdb().ItemSources(itemID)
    local sub = professionSub(itemID, src)
    if sub then return "gathered", sub end
    if not src then return "unknown", nil end
    if unlimitedVendor(src) then return "vendor", nil end
    sub = lootSub(src)
    if sub then return "gathered", sub end
    if anyVendor(src) then return "vendor", nil end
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

-- ── the best vendor (the reagent badges' price and detail line, the Recipe tree's source order) ──

-- The squared distance from (px, py) to the nearest of `pts` ({ x, y } on 0..1); math.huge when the
-- position or every point is unknown.
local function nearest(pts, px, py)
    local best = math.huge
    if not px then return best end
    for _, p in ipairs(pts) do
        if type(p) == "table" and type(p.x) == "number" and type(p.y) == "number" then
            local dx, dy = p.x - px, p.y - py
            best = math.min(best, dx * dx + dy * dy)
        end
    end
    return best
end

-- A vendor's spots (ForeverDB's Spots, read only while it is loaded): its maps, lowest id first, and
-- its squared distance to the player on map `here` (nil when it has no spot there).
local function vendorPlace(id, here, px, py)
    local spots = fdb().Spots("npc", id)
    local maps, dist = {}, nil
    if type(spots) ~= "table" then return maps, nil end
    for map, pts in pairs(spots) do
        if type(map) == "number" then maps[#maps + 1] = map end
        if map == here and type(pts) == "table" then dist = nearest(pts, px, py) end
    end
    table.sort(maps)
    return maps, dist
end

-- Whether `v` beats `best`: one on the player's map first, then the nearer, then the cheaper.
local function better(v, best)
    if not best then return true end
    if (v.dist ~= nil) ~= (best.dist ~= nil) then return v.dist ~= nil end
    if v.dist and v.dist ~= best.dist then return v.dist < best.dist end
    return (v.price or math.huge) < (best.price or math.huge)
end

--- The vendors among `src` (Sources' answer), ranked best first: unlimited ones before limited ones,
--- then the one nearest the player on the player's map (any on that map when the position is
--- unknown), then the cheapest. Each entry is { src, zone } (zone the player's map's name for one on
--- it, else the vendor's lowest map's, nil when unplaced).
--- @param src table
--- @return table
function Classify:RankVendors(src)
    local here = NS.Compat.PlayerMap()
    local px, py = NS.Compat.PlayerMapPosition(here)
    local ranked = {}
    for _, s in ipairs(src or {}) do
        if s.kind == "vendor" then
            local maps, dist = vendorPlace(s.id, here, px, py)
            ranked[#ranked + 1] = { src = s, price = s.price, maps = maps, dist = dist,
                                    limited = s.limited == true, at = #ranked + 1 }
        end
    end
    table.sort(ranked, function(a, b)
        if a.limited ~= b.limited then return not a.limited end
        if better(a, b) then return true end
        if better(b, a) then return false end
        return a.at < b.at   -- a tie keeps ForeverDB's order
    end)
    local out = {}
    for i, v in ipairs(ranked) do
        local zone = v.dist and here or v.maps[1]
        out[i] = { src = v.src, zone = zone and NS.Compat.MapName(zone) or nil }
    end
    return out
end

--- The best vendor among `src`: unlimited ones only (any if none is), ranked as RankVendors. Answers
--- the source and its zone name (nil when unplaced), or nil.
--- @param src table
--- @return table|nil, string|nil
function Classify:BestVendor(src)
    local first = self:RankVendors(src)[1]
    if not first then return nil end
    return first.src, first.zone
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
