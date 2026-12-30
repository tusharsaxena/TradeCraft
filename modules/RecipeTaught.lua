local _, NS = ...
-- modules/RecipeTaught.lua — NS.RecipeTaught, who teaches a recipe this character has not learned, and
-- where (TradeCraft#8, TB-01; docs/superpowers/specs/2026-12-30-matsbar-header-trainers-design.md). Pure:
-- the recipe card paints it.
--
-- Get(recipeID) answers nil for a recipe the character knows (NS.Known) and for one neither
-- LibKa0s-Recipes-1.0 nor ForeverDB has a row for, else
--   { kind, itemID, profession, skill, status, rows, others }
--   kind        "trainer", or "item" for a recipe only an item teaches (a pattern, a plan, a formula).
--   itemID      for "item": the item that teaches it, the one with the best row when several do.
--   profession  the profession's name, nil when the client names none; `skill` the skill it needs, nil
--               when ForeverDB does not record it.
--   status      "loading" (ForeverDB is not readable: nothing here loads it), "none" (no trainer this
--               character can use, or no source of the item it can use, is recorded), or nil.
--   rows        { { name, zone, src, how, placed, itemID }, ... }, best first: the trainers, or the item's
--               sources, its vendors before the rest; nearest first (NS.Waypoint:Rank). `src` is what
--               NS.Waypoint:To takes, `placed` whether it has a map position, `how` "vendor", "drop",
--               "quest" or nil.
--   others      the items that teach it too, when a trainer does.
-- An answer is shared: a caller never edits it.
--
-- FACTION. A trainer or a vendor of the other faction alone is left out; one of both, or of none ForeverDB
-- records, stays. So is a quest only the other faction can take, or one marked gone
-- or unobtainable.
--
-- A PATTERN'S SOURCES. ForeverDB lists some vendors in its drop table too, at chance 0: a creature is one
-- source, and the vendor wins. Quests that reward the item are named only when nothing sells or drops it;
-- they have no position.
--
-- COST (Review Focus 4). A recipe has up to 25 trainers, and ranking one reads all its map positions, so
-- an answer is kept per recipe until something it rests on moves: the learned recipes, a ForeverDB load,
-- the zone or the stand-down. Of an item's drops the C.TAUGHT.RANK_MAX likeliest are ranked and the rest
-- follow unplaced: a world drop has hundreds. "Known" is read on every call, never kept, and the kept
-- answers drop on their own when ForeverDB's state differs from the one they were built under, so
-- neither depends on the order a message reaches its subscribers in.

NS.RecipeTaught = NS.RecipeTaught or {}
local Taught = NS.RecipeTaught
local Compat = NS.Compat

local HOW = { vendor = "vendor", drop = "drop" }

local memo, memoFull = {}, nil   -- recipeID -> answer or false; ForeverDB_Full's state they rest on

--- Drop the kept answers.
function Taught.Forget() memo = {} end

-- Append each number of `list` to `out` once (`seen` is the ids already there).
local function addIds(out, seen, list)
    for _, id in ipairs(list or {}) do
        if type(id) == "number" and not seen[id] then
            seen[id] = true
            out[#out + 1] = id
        end
    end
    return out
end

-- The items that teach the recipe: LibKa0s-Recipes-1.0's, then any other ForeverDB lists.
local function itemsOf(rec, fdb)
    local out, seen = {}, {}
    if rec then addIds(out, seen, rec.taughtBy or { rec.taught }) end
    return addIds(out, seen, fdb and fdb.items)
end

-- Whether this character can use a creature of `faction` (FACTION).
local function usable(faction)
    local mine = Compat.PlayerFaction()
    return not (mine and faction) or faction:find(mine, 1, true) ~= nil
end

-- `srcs` as rows, nearest first. `itemOf[src]` is the item a source gives.
local function placedRows(srcs, itemOf)
    local out = {}
    for _, r in ipairs(NS.Waypoint:Rank(srcs)) do
        local src, spot = r.src, r.spot
        out[#out + 1] = { name = src.name, zone = spot and Compat.MapName(spot.mapID) or nil, src = src,
                          how = HOW[src.kind], placed = spot ~= nil, itemID = itemOf and itemOf[src] or nil }
    end
    return out
end

local function trainerRows(trainers)
    local srcs = {}
    for _, t in ipairs(trainers) do
        if usable(t.faction) then
            srcs[#srcs + 1] = { kind = "trainer", id = t.id, name = t.name }
        end
    end
    return placedRows(srcs)
end

-- The kinds that are creatures: one id is one source among them.
local CREATURE = { vendor = true, drop = true, skinning = true }

-- Every named source of `items`, each once: the vendors this character can use, the rest, and the item
-- each one gives.
local function sourcesOf(items)
    local vendors, rest, itemOf, seen = {}, {}, {}, {}
    local listed = {}
    for i, itemID in ipairs(items) do listed[i] = NS.Classify:Sources(itemID) or {} end
    local function take(wantVendors, list)
        for i, itemID in ipairs(items) do
            for _, s in ipairs(listed[i]) do
                local key = (CREATURE[s.kind] and "npc" or tostring(s.kind)) .. ":" .. tostring(s.id)
                if s.name and (s.kind == "vendor") == wantVendors and not seen[key] then
                    seen[key], itemOf[s] = true, itemID
                    list[#list + 1] = s
                end
            end
        end
    end
    take(true, vendors)   -- first, so a vendor's drop row is not a second source
    take(false, rest)
    local mine = {}
    for _, s in ipairs(vendors) do
        local npc = NS.ForeverDB.NPC(s.id)
        if usable(npc and npc.faction) then mine[#mine + 1] = s end
    end
    return mine, rest, itemOf
end

-- Whether this character can take the quest: not marked gone or unobtainable, nor the other faction's alone.
local function questUsable(questID)
    local info = NS.ForeverDB.QuestInfo(questID)
    local f = info and info.flags or {}
    if f.gone or f.unobtainable then return false end
    return usable(f.allianceOnly and "A" or f.hordeOnly and "H" or nil)
end

-- The quests that reward `items`, each once, in ForeverDB's order.
local function questRows(items)
    local out, seen = {}, {}
    for _, itemID in ipairs(items) do
        for _, q in ipairs(NS.ForeverDB.RewardFrom(itemID)) do
            if q.title and not seen[q.id] and questUsable(q.id) then
                seen[q.id] = true
                out[#out + 1] = { name = q.title, src = { kind = "quest", id = q.id, name = q.title },
                                  how = "quest", placed = false, itemID = itemID }
            end
        end
    end
    return out
end

-- Split `list` into its RANK_MAX likeliest sources and the others, a tie in the given order.
local function likeliest(list)
    local max = NS.Constants.TAUGHT.RANK_MAX
    if #list <= max then return list, {} end
    local at, top, others = {}, {}, {}
    for i, s in ipairs(list) do at[s] = i end
    table.sort(list, function(a, b)
        local ca, cb = a.chance or 0, b.chance or 0
        if ca ~= cb then return ca > cb end
        return at[a] < at[b]
    end)
    for i, s in ipairs(list) do
        local t = i <= max and top or others
        t[#t + 1] = s
    end
    return top, others
end

local function itemRows(items)
    local vendors, rest, itemOf = sourcesOf(items)
    local out = placedRows(vendors, itemOf)
    local top, others = likeliest(rest)
    for _, r in ipairs(placedRows(top, itemOf)) do out[#out + 1] = r end
    for _, s in ipairs(others) do
        out[#out + 1] = { name = s.name, src = s, how = HOW[s.kind], placed = false, itemID = itemOf[s] }
    end
    return #out > 0 and out or questRows(items)
end

-- The answer's facts that need no source: the kind, the item, the profession and the skill.
local function base(recipeID, rec, fdb, kind, itemID)
    local line = fdb and fdb.skillLine or rec and rec.skillLine
    return { kind = kind, itemID = itemID, profession = Compat.ProfessionName(recipeID, line),
             skill = fdb and fdb.skill or nil, rows = {} }
end

-- The answer while ForeverDB is readable, or nil when nothing has a row for the recipe.
local function build(recipeID, rec)
    local fdb = NS.ForeverDB.RecipeTaught(recipeID)
    if not (rec or fdb) then return nil end
    local items = itemsOf(rec, fdb)
    local rows = trainerRows(fdb and fdb.trainers or {})
    local out
    if #rows == 0 and #items > 0 then
        rows = itemRows(items)
        out = base(recipeID, rec, fdb, "item", rows[1] and rows[1].itemID or items[1])
    else
        out = base(recipeID, rec, fdb, "trainer")
        out.others = items[1] and items or nil
    end
    out.rows = rows
    out.status = #rows == 0 and "none" or nil
    return out
end

-- The answer before ForeverDB is readable: what LibKa0s-Recipes-1.0 alone says.
local function loading(recipeID, rec)
    if not rec then return nil end
    local item = itemsOf(rec)[1]
    local out = base(recipeID, rec, nil, item and "item" or "trainer", item)
    out.status = "loading"
    return out
end

--- Who teaches `recipeID` (see the header), or nil for a recipe this character knows.
--- @param recipeID number
--- @return table|nil
function Taught.Get(recipeID)
    if type(recipeID) ~= "number" or NS.Known:IsKnown(recipeID) then return nil end
    if not NS.ForeverDB.Readable() then return loading(recipeID, NS.Recipes.Get(recipeID)) end
    local full = NS.ForeverDB.FullStatus()
    if full ~= memoFull then memo, memoFull = {}, full end
    local hit = memo[recipeID]
    if hit == nil then
        hit = build(recipeID, NS.Recipes.Get(recipeID)) or false
        memo[recipeID] = hit
    end
    return hit or nil
end

local target = NS.NewBusTarget()
if target then
    target:RegisterMessage(NS.MSG.KNOWN_CHANGED, Taught.Forget)
    target:RegisterMessage(NS.MSG.FDB_LOADED, Taught.Forget)
end

NS.FEATURE_EVENTS = NS.FEATURE_EVENTS or {}
NS.FEATURE_EVENTS[#NS.FEATURE_EVENTS + 1] = { "ZONE_CHANGED_NEW_AREA", "OnTaughtZoneChanged" }

-- An open card keeps its lines, so the ones that name a teacher are built again (next frame).
function NS.addon:OnTaughtZoneChanged()
    Taught.Forget()
    NS.TreeView.QueueTaught()
end

NS.STAND_DOWN = NS.STAND_DOWN or {}
NS.STAND_DOWN[#NS.STAND_DOWN + 1] = Taught.Forget
