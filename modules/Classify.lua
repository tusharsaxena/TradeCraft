local _, NS = ...
-- modules/Classify.lua — NS.Classify: an item's primary source badge, every source ForeverDB names
-- for it, and its mat category (the plan's M2, the design's §6.2).
--
-- PRIMARY, first match wins (the owner's order: crafted > gathered > vendor):
--   1. a recipe makes it: "crafted" (LibKa0s-Recipes-1.0's ByMade);
--   2. a gathering profession: "gathered" with subtype herb or mining (an object source that
--      ForeverDB files as a node, LibKa0s#176, whose name is in the gathering-node list, or reads as a
--      mining vein: LibKa0s-Recipes-1.0's GatherNode and GatherKind, LibKa0s#144), skinning, fishing (the category seed says Fish), or, with no
--      such row, the item's category (Herb, Ore, Stone, Leather, Fish);
--   3. an UNLIMITED vendor: "vendor" (ForeverDB's vendorInfo entry with no `vlim` limit; from
--      ForeverDB minor 8 a purchase stack, `vendx`'s `s` or `vp`'s second field, is never a limit,
--      PL-TC-146 / LibKa0s#146);
--   4. a mob drop or a container: "gathered" with subtype drop / container;
--   5. a limited vendor and nothing else: "vendor" (it is the item's one source, so buying it is
--      still the way to get it; the shopping list caps it at the stock);
--   6. else "unknown".
-- Nearly every gathered mat is also sold somewhere in limited supply, and ForeverDB does not mark
-- every such listing limited, so no vendor outranks a gathering profession (the in-game report:
-- Earthroot, Peacebloom and Silverleaf badged "Vendor"). An unlimited vendor does outrank a mob drop
-- or a container, so a vendor good with a stray drop row (Empty Vial, Weak Flux) stays "Vendor".
--
-- NOTHING HERE LOADS ForeverDB. LibKa0s-ForeverDB-1.0's load scheduler does (performance-§14,
-- LibKa0s#150): Classify.Schedule, at every stand-up, asks for the idle load a few seconds after the
-- loading screen, out of combat, once a session shared with every other addon; Classify:RequestSources,
-- which the Recipe tree, the reagent badges and the shopping list's add call where the player asked
-- for sources, asks for the next safe frame. Neither loads in the caller's frame, and every load this
-- addon asked for is followed, a frame later, by one FDB_LOADED(ok, reason, which). Its sources are
-- read only once the base addon is loaded (by the scheduler or by another addon); until then, and
-- whenever ForeverDB is missing, fails to load or is reshaped, Primary falls back to the recipe
-- table and the item's category (Herb, Ore, Stone, Leather and Fish count as gathered) and Sources
-- answers nil. So a tooltip hover never loads it.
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
    return fdb().Readable()
end

-- ── the load scheduler (LibKa0s-ForeverDB-1.0 8.2.1, performance-§14) ─────────────────────────

local HOST = NS.Constants.BRAND
local asked = { base = false, full = false }   -- a request of ours is in flight, per load
-- A ForeverDB_Full load that failed: never asked for again this session, or every FDB_LOADED(false)
-- would redraw the open tree, which would ask again. Since LibKa0s#155 (ForeverDB 9) the library's
-- FullStatus() answers "failed" after it, whoever asked; `fullReason` keeps the reason our own ask
-- was told (the diagnostics line names it), and also stands for "failed" under a library older than 9.
local fullReason = nil

-- The load's one trace: asked for, held, loaded, failed, refused or withdrawn. A line per change of
-- answer, so a client without ForeverDB writes one however often the tree and the badges ask.
local NAME = { base = "ForeverDB", full = "ForeverDB_Full" }
local TRACE_KEY = { base = "fdbBase", full = "fdbFull" }
local function note(which, what, why)
    if why == nil then return NS.DebugChanged(TRACE_KEY[which], "Data", "%s %s", NAME[which], what) end
    NS.DebugChanged(TRACE_KEY[which], "Data", "%s %s: %s", NAME[which], what, why)
end

-- One FDB_LOADED per load this addon asked for, a frame after it (the scheduler's onDone).
local function told(which)
    return function(ok, reason)
        asked[which] = false
        if which == "full" and ok ~= true and reason ~= "combat" then fullReason = tostring(reason) end
        if ok == true then note(which, "loaded") else note(which, "load failed", reason or "no reason given") end
        if NS.bus then NS.bus:SendMessage(NS.MSG.FDB_LOADED, ok == true, reason, which) end
    end
end

--- This addon's wish (every stand-up; `false` at the stand-down): the base idle after the loading
--- screen, ForeverDB_Full only when the Recipe tree asks (the tree.fullDB setting decides whether it
--- asks). A stood-down addon withdraws it, so it never makes the idle load happen.
--- @param on boolean
function Classify.Schedule(on)
    local F = fdb()
    if type(F.ScheduleLoad) ~= "function" then return end
    if on then
        F.ScheduleLoad{ host = HOST, moment = "idle", full = "use" }
    else
        F.ScheduleLoad{ host = HOST, moment = "never", full = "never" }
    end
end

--- Whether ForeverDB_Full failed to load this session (FullStatus "failed", LibKa0s#155), and why when
--- our own ask was told: Full will not load, so nothing offers it again.
--- @return boolean, string|nil
function Classify:FullFailed()
    if fdb().FullStatus() == "failed" then return true, fullReason or "failed" end
    return fullReason ~= nil, fullReason
end

-- What RequestLoad answered: readable now, armed, waiting for combat's end, or refused and why.
local function noteAsk(which, ok, how)
    if not ok then return note(which, "not available", how) end
    if how == "loaded" then return note(which, "loaded") end
    note(which, "asked for", how == "combat" and "waits for combat to end" or "loads on a later frame")
end

--- Ask for the base ForeverDB (or, `full`, ForeverDB_Full) where the player asked for sources: never
--- in this frame. Answers whether that data can be read now; when it cannot, the scheduler loads it
--- on the next safe frame (out of combat) and FDB_LOADED follows a frame after the load.
--- @param full boolean|nil
--- @return boolean
function Classify:RequestSources(full)
    local F, which = fdb(), full and "full" or "base"
    if full then
        if F.FullStatus() == "loaded" then return true end
        if self:FullFailed() then   -- failed this session: never asked again
            if fullReason == nil then note(which, "not available", "it failed to load this session") end
            return false
        end
    elseif sourcesReady() then
        return true
    end
    if asked[which] or type(F.RequestLoad) ~= "function" then return false end
    local ok, how = F.RequestLoad{ host = HOST, full = full and true or nil, onDone = told(which) }
    asked[which] = ok == true and how ~= "loaded"
    noteAsk(which, ok, how)
    return ok == true and how == "loaded"
end

--- Whether a base load this addon asked for is on its way (armed for a later frame or waiting for
--- combat's end): the Recipe tree and the badges read "Loading sources…" meanwhile. Read per node
--- in a model build, so it reads this file's own flag, never LoadStats' fresh tables.
--- @return boolean
function Classify:SourcesLoading()
    return asked.base == true and not fdb().IsLoaded()
end

--- Whether a ForeverDB_Full load this addon asked for is on its way (armed, or waiting for combat's
--- end): the Recipe tree's loadPending (diagnostics) reads it with SourcesLoading.
--- @return boolean
function Classify:FullLoading()
    return asked.full == true and fdb().FullStatus() ~= "loaded"
end

--- The note a reagent with no source reads before ForeverDB is readable: "Loading sources…" while a
--- load is on its way, else "Source needs ForeverDB".
--- @return string
function Classify:NoSourcesNote()
    if self:SourcesLoading() then return NS.L["Loading sources…"] end
    return NS.L["Source needs ForeverDB"]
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
-- vendorInfo, counts every vendor as unlimited). `limited` is ForeverDB minor 8's: a `vlim` row
-- alone, never the purchase stack (PL-TC-146).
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

-- The gathering-node subtype of one object (`id`, `name`), or nil: ForeverDB's own node by the id, then
-- the curated list by the name (both GatherNode's, LibKa0s#176), then the library's name rule for a vein
-- neither has. Of that rule's answers mining alone counts (an herb is theirs to say, and a fishing pool
-- is no node: the category seed says Fish).
local function nodeOf(id, name)
    local node = NS.Recipes.GatherNode(name, id)
    if node and NODE_SUB[node.prof] then return NODE_SUB[node.prof] end
    return NS.Recipes.GatherKind(name) == "mining" and "mining" or nil
end

-- The gathering-node subtype of the item's object sources, or nil.
local function nodeSub(src)
    for _, o in ipairs(src.objects or {}) do
        local obj = fdb().Object(o.id)
        local sub = obj and nodeOf(o.id, obj.name)
        if sub then return sub end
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

-- The library's row kinds in this list's order, with this addon's name for each.
local ROW_KINDS = { { "npc", "drop" }, { "object", "object" }, { "item", "container" } }

-- The drop, object and container rows, a kind at a time, each by chance. The library's rules (LibKa0s#144)
-- name them: a nameless object and a creature or an object with a test name are left out, and the
-- objects that share a name are one row, its `ids` every one of them.
local function addRows(out, src)
    local rows = fdb().DescribeSources(src, { mergeObjects = true, dropTest = true })
    for _, k in ipairs(ROW_KINDS) do
        for _, r in ipairs(rows) do
            if r.kind == k[1] then
                add(out, k[2], r.id, r.name, r.chance)
                out[#out].ids = r.ids
            end
        end
    end
end

local function addVendors(out, src)
    local F = fdb()
    for _, v in ipairs(src.vendorInfo or {}) do
        out[#out + 1] = { kind = "vendor", id = v.id, name = nameOf(F.NPC(v.id)), price = v.price,
                          limited = v.limited == true, stock = v.stock, restock = v.restock,
                          stack = v.stack }
    end
end

--- Every source ForeverDB names for the item, { { kind, id, ids, name, chance, price, limited, stock,
--- restock, stack, zone }, ... } (a vendor's limited, stock and restock from ForeverDB's `vlim`,
--- its stack the purchase stack, minor 8; kind "drop" | "object" | "container" | "vendor" |
--- "skinning"; ids, on an object row alone, every object of that name when there is more than one,
--- LibKa0s#144; zone is the caller's to fill from Spots). {} when ForeverDB is readable and names
--- none; nil when it is not.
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

--- The stand-down's withdraw (LibKa0s#155, ForeverDB load 2): our pending RequestLoad waiters, base and
--- Full, come off the scheduler (WithdrawLoad under the host name they were asked under), so a load no
--- one else waits for is canceled and no FDB_LOADED reaches a stood-down addon. Nothing is told, so the
--- in-flight flags are cleared here; the stand-up asks afresh where it needs to. Answers whether a
--- request was withdrawn.
--- @return boolean
function Classify.Withdraw()
    local F = fdb()
    local had = asked.base or asked.full
    if asked.base then note("base", "request withdrawn") end
    if asked.full then note("full", "request withdrawn") end
    asked.base, asked.full = false, false
    if type(F.WithdrawLoad) ~= "function" then return had end
    local ok, withdrawn = pcall(F.WithdrawLoad, HOST)
    return ok and withdrawn == true or had
end

-- ── wiring: the wish at every stand-up, withdrawn (with any pending ask) at the stand-down ────────

NS.STAND_UP = NS.STAND_UP or {}
NS.STAND_UP[#NS.STAND_UP + 1] = function() Classify.Schedule(true) end
NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = function()
    Classify.Schedule(false)
    Classify.Withdraw()
end
