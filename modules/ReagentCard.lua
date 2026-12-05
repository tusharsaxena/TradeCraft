local _, NS = ...
-- modules/ReagentCard.lua — NS.ReagentCard, the pure model behind the reagent card's two list tabs
-- (round 3 R3, its spec decision 6). Nothing here draws: modules/TreeCardList.lua paints what these
-- answer, under modules/TreeCard.lua's icon header.
--
-- SOURCES (RCard.Sources) fold ForeverDB's rows (NS.Classify:Sources) into bands by kind, only the
-- kinds present, in this order:
--   Drops            `drop` rows, by chance, highest first;
--   Vendors          `vendor` rows in NS.Classify:RankVendors' order (unlimited, nearest, cheapest),
--                    each with its price (the Chance / Price column shows it) and RankVendors' zone;
--   Gathering nodes  `object` rows, by chance;
--   Crafted          the item's makers (NS.RecipeFacts:MakersOf, else the node's own recipe), each by
--                    its recipe's name, `known` telling the painter to mute "not learned";
--   Other            `skinning` and `container` rows by chance, and a fishing subtype's one line.
-- A source's zone (but a vendor's) is not worked out here: the painter asks NS.RecipeCard.ZoneOf for
-- the rows it paints only (Review Focus 3: a reagent with 200 drops looks up what is on screen).
-- `status` is "noFdb" while ForeverDB is not loaded (nothing here loads it) for an item that is not
-- crafted, and "none" when no row came back; the list then reads one line.
--
-- USED IN (RCard.UsedIn) is v0.2.0's used-in window's list moved here (round 3 R4 retired that
-- window): NS.TreeModel's used-in children in their own order (the known recipes first), each with how many a craft takes (`uses`, "?" when unknown),
-- whether it is known, how many the player can make of a known one (NS.Craft:Possible) and the item
-- it makes (an enchant's nil). The rows cost a used-in tree, so the card builds them only when its
-- Used in tab paints (R3 review); until then it holds RCard.UsedInCount, the counts alone
-- (LibKa0s-Recipes-1.0's ByReagent and the known ones, the same count UsedIn's rows make).
--
-- RATE (RCard.Rate) is a chance as text, "~" while only the base ForeverDB answered (moved here from
-- modules/TreeView.lua, which still calls it for its own source list).

NS.ReagentCard = NS.ReagentCard or {}
local RCard = NS.ReagentCard
local L = NS.L

--- A chance as text: "25%", "~25%" while the base ForeverDB answered it (not ForeverDB_Full); nil
--- with no chance.
--- @param chance number|nil
--- @return string|nil
function RCard.Rate(chance)
    local pct = NS.Format.Percent(chance)
    if not pct then return nil end
    if NS.ForeverDB.FullStatus() ~= "loaded" then return "~" .. pct end
    return pct
end

local function byChance(a, b) return (a.chance or 0) > (b.chance or 0) end

local function row(kind, s)
    return { name = s.name or L["Unknown"], kind = kind, src = s, chance = s.chance }
end

-- The rows of `src` whose kind is in `kinds`, as `kind` rows, by chance.
local function chanceRows(src, kinds, kind)
    local out = {}
    for _, s in ipairs(src or {}) do if kinds[s.kind] then out[#out + 1] = row(kind, s) end end
    table.sort(out, byChance)
    return out
end

local function vendorRows(src)
    local out = {}
    for _, v in ipairs(src and NS.Classify:RankVendors(src) or {}) do
        local r = row("vendor", v.src)
        r.chance, r.price, r.zone = nil, v.src.price, v.zone
        out[#out + 1] = r
    end
    return out
end

local function craftedRows(node)
    local makers = node.itemID and NS.RecipeFacts:MakersOf(node.itemID) or {}
    if #makers == 0 and node.recipeID then makers = { node.recipeID } end
    local out = {}
    for _, spell in ipairs(makers) do
        local facts = NS.RecipeFacts:Get(spell)
        out[#out + 1] = { name = facts and facts.name or L["Recipe %d"]:format(spell), kind = "crafted",
                          recipeID = spell, known = NS.Known:IsKnown(spell) == true }
    end
    return out
end

local function otherRows(node, src)
    local out = chanceRows(src, { skinning = true, container = true }, "other")
    if src and node.sub == "fishing" then out[#out + 1] = { name = L["Caught by fishing"], kind = "other" } end
    return out
end

local BANDS = {
    { kind = "drop", title = L["Drops"] },
    { kind = "vendor", title = L["Vendors"] },
    { kind = "node", title = L["Gathering nodes"] },
    { kind = "crafted", title = L["Crafted"] },
    { kind = "other", title = L["Other"] },
}

local function rowsOf(kind, node, src)
    if kind == "drop" then return chanceRows(src, { drop = true }, "drop") end
    if kind == "vendor" then return vendorRows(src) end
    if kind == "node" then return chanceRows(src, { object = true }, "node") end
    if kind == "crafted" then return craftedRows(node) end
    return otherRows(node, src)
end

--- `node`'s sources in bands (see the header): { itemID, name, bands = { { kind, title, rows } },
--- count, status }, each row { name, kind, src, chance, price, zone, recipeID, known } (a row's
--- `level` and `type` are its tooltip's, filled when it is shown).
--- @param node table a NS.TreeModel node
--- @return table
function RCard.Sources(node)
    local out = { itemID = node.itemID, name = node.name, bands = {}, count = 0 }
    local src = node.itemID and NS.Classify:Sources(node.itemID)
    for _, b in ipairs(BANDS) do
        local rows = rowsOf(b.kind, node, src or nil)
        if #rows > 0 then
            out.bands[#out.bands + 1] = { kind = b.kind, title = b.title, rows = rows }
            out.count = out.count + #rows
        end
    end
    if not src and node.kind ~= "crafted" then
        out.status = "noFdb"
    elseif out.count == 0 then
        out.status = "none"
    end
    return out
end

--- How many recipes use `itemID` and how many of them are known, without the rows: { itemID, count,
--- known } (no `rows`: the card fills them with RCard.UsedIn when its Used in tab paints).
--- @param itemID number|nil
--- @return table
function RCard.UsedInCount(itemID)
    local out = { itemID = itemID, count = 0, known = 0 }
    if type(itemID) ~= "number" then return out end
    local list = NS.Recipes.ByReagent(itemID) or {}
    out.count = #list
    for _, spell in ipairs(list) do
        if NS.Known:IsKnown(spell) then out.known = out.known + 1 end
    end
    return out
end

--- The recipes using `itemID` (see the header): { itemID, rows = { { recipeID, name, icon, uses,
--- known, can, madeID } }, count, known }.
--- @param itemID number|nil
--- @return table
function RCard.UsedIn(itemID)
    local out = { itemID = itemID, rows = {}, count = 0, known = 0 }
    local root = type(itemID) == "number" and NS.TreeModel:Build({ itemID = itemID, usedIn = true })
    for _, ch in ipairs(root and root.children or {}) do
        local known = ch.known == true
        out.rows[#out.rows + 1] = {
            recipeID = ch.recipeID, name = ch.name, icon = ch.icon, known = known, madeID = ch.itemID,
            uses = ch.unknownNeed and L["?"] or ch.need, can = known and (NS.Craft:Possible(ch.recipeID) or 0) or nil,
        }
        if known then out.known = out.known + 1 end
    end
    out.count = #out.rows
    return out
end

local CREATURE = { drop = true, vendor = true, skinning = true }

-- "Level 15", "Level 15-16", or nil with no level.
local function levelText(lo, hi)
    if type(lo) ~= "number" or lo <= 0 then return nil end
    if type(hi) == "number" and hi > lo then return L["Level %d-%d"]:format(lo, hi) end
    return L["Level %d"]:format(lo)
end

--- A creature source's tooltip facts from ForeverDB's NPC record (read only while it is loaded, as
--- Sources' rows are): its level text ("Level 15" or "Level 15-16") and its subname (the closest the
--- record comes to a type), each nil when the record carries none.
--- @param src table|nil
--- @return string|nil, string|nil
function RCard.CreatureFacts(src)
    if type(src) ~= "table" or not CREATURE[src.kind] then return nil end
    local F = NS.ForeverDB
    local rec = F.IsLoaded() and type(F.NPC) == "function" and F.NPC(src.id)
    if type(rec) ~= "table" then return nil end
    local sub = type(rec.subname) == "string" and rec.subname ~= "" and rec.subname or nil
    return levelText(rec.minLevel, rec.maxLevel), sub
end
