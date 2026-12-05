local _, NS = ...
-- modules/TestMode.lua — what test mode shows (preview-mode; the plan's M8): the design mockup's
-- sample values (https://claude.ai/artifact/7mfFNqBde7CF9E3W7fUKBd, its Mats bar, Docked mats tree
-- and Extras boards) for the mats bar, the Recipe tree window, the tracker and one item tooltip, so
-- every surface can be seen, placed and skinned on a character with no profession, no mats and no
-- ForeverDB.
--
-- The items, recipes and the one vendor are real game content (ids and names), so the client draws
-- their icons and links; every count, price and seller tally is the mockup's, INVENTED, never a
-- ForeverDB row (ForeverDB's data is GPL-3.0). No sample names a person (preview-mode, *Sample
-- characters*): the vendor is game content, not a sample character. Nothing is stored, and nothing
-- here is read while test mode is off. Each surface draws its sample through its own render path:
-- the tree window through NS.TreeView (the plan's M5), the bar through the real bar (M6), the
-- tracker through its real lines (M7) and the tooltip through the real block writer (M7).
--
-- Where the mockup and the seed disagree the seed wins: Rough Stone is a Stone mat in
-- defaults/MatCategories_Forever.lua (the mockup's bar files it under Ore), and the mockup's Ruined
-- Pelt is no trade good, so the sample shows Ruined Leather Scraps in its place.

NS.TestMode = NS.TestMode or {}
local TMODE = NS.TestMode
local L = NS.L

-- ── the mats bar ─────────────────────────────────────────────────────────────────────────────

-- The mats bar's sample, in MatsBar:Model()'s shape (the plan's M6): held categories in the default
-- order (core/Constants.lua C.CATEGORIES), each with its items; totals and tops are worked out.
local BAR = {
    { key = "Herb",      items = { { itemID = 2447, n = 14 }, { itemID = 765, n = 11 }, { itemID = 2449, n = 6 },
                                   { itemID = 785, n = 3 } } },
    { key = "Ore",       items = { { itemID = 2770, n = 7 }, { itemID = 2771, n = 1 } } },
    { key = "Bar",       items = { { itemID = 2840, n = 5 }, { itemID = 2841, n = 2 } } },
    { key = "Stone",     items = { { itemID = 2835, n = 4 } } },
    { key = "Cloth",     items = { { itemID = 2589, n = 32 }, { itemID = 2592, n = 8 } } },
    { key = "Leather",   items = { { itemID = 2318, n = 12 }, { itemID = 2934, n = 4 }, { itemID = 783, n = 2 } } },
    { key = "Meat",      items = { { itemID = 769, n = 4 }, { itemID = 2672, n = 3 }, { itemID = 3173, n = 2 },
                                   { itemID = 2674, n = 1 } } },
    { key = "Fish",      items = { { itemID = 6291, n = 5 }, { itemID = 6303, n = 1 } } },
    { key = "Egg",       items = { { itemID = 6889, n = 2 } } },
    { key = "Spice",     items = { { itemID = 2678, n = 4 } } },
    { key = "Elemental", items = { { itemID = 7067, n = 1 } } },
    { key = "Enchant",   items = { { itemID = 10940, n = 3 } } },
    { key = "Parts",     items = { { itemID = 4359, n = 5 } } },
}

-- A deep copy: a caller may sort or trim what it is handed.
local function copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end

--- The mats bar's sample model: each category's total and top item worked out from its items.
--- @return table
function TMODE.BarModel()
    local out = {}
    for i, cat in ipairs(BAR) do
        local total, top = 0, nil
        for _, item in ipairs(cat.items) do
            total = total + item.n
            if not top or item.n > top.n then top = item end
        end
        out[i] = { key = cat.key, total = total, top = copy(top), items = copy(cat.items) }
    end
    return out
end

-- ── the Recipe tree ────────────────────────────────────────────────────────────────────────────

-- The mockup's Docked mats tree: Bronze Tube (recipe 3938) x3, in NS.TreeModel:Build's node shape
-- (modules/TreeModel.lua). Bronze Bar 2/6 from Smelt Bronze (Copper Bar, held, and Tin Bar from Tin
-- Ore 1/2), Weak Flux 0/3 from a vendor. Icons and notes are filled at call time.
-- The English names stand in until the client has the item cached (a game-content name, never a
-- sample person's).
local function leaf(key, depth, item, have, need, kind, sub)
    return { key = key, depth = depth, itemID = item[1], english = item[2], have = have, need = need,
             satisfied = have >= need, kind = kind, sub = sub, cached = true, children = {} }
end

local function crafted(key, depth, item, recipe, have, need, children)
    return { key = key, depth = depth, itemID = item[1], english = item[2], have = have, need = need,
             satisfied = have >= need, kind = "crafted", known = true, maker = recipe, cached = true,
             children = children }
end

local function treeSample()
    local copper = crafted("r3938/i2841/i2840", 1, { 2840, "Copper Bar" }, "Smelt Copper", 5, 2,
        { leaf("r3938/i2841/i2840/i2770", 2, { 2770, "Copper Ore" }, 7, 2, "gathered", "mining") })
    local tin = crafted("r3938/i2841/i3576", 1, { 3576, "Tin Bar" }, "Smelt Tin", 0, 2,
        { leaf("r3938/i2841/i3576/i2771", 2, { 2771, "Tin Ore" }, 1, 2, "gathered", "mining") })
    local root = crafted("r3938", -1, { 4371, "Bronze Tube" }, "Bronze Tube", 0, 3, {
        crafted("r3938/i2841", 0, { 2841, "Bronze Bar" }, "Smelt Bronze", 2, 6, { copper, tin }),
        leaf("r3938/i2880", 0, { 2880, "Weak Flux" }, 0, 3, "vendor"),
    })
    root.root, root.recipeID = true, 3938
    root.children[2].price = 2   -- Weak Flux, 2c each (the mockup's)
    return root
end

-- Fill each node's name, icon (the client's, by id) and note (its kind's words, as the model writes
-- them).
local function dress(node)
    node.name = NS.Compat.ItemName(node.itemID) or node.english
    node.icon = NS.Compat.ItemIcon(node.itemID) or NS.TreeModel.PLACEHOLDER_ICON
    if node.kind == "gathered" then node.note = L["Gathered · %s"]:format(NS.Format.SubLabel(node.sub)) end
    if node.kind == "vendor" then node.note = L["Vendor · %s"]:format(NS.Format.Money(node.price or 0)) end
    if node.kind == "crafted" then node.note = L["Made by %s"]:format(node.maker) end
    for _, ch in ipairs(node.children or {}) do dress(ch) end
    return node
end

--- The Recipe tree's sample root (a fresh copy each call).
--- @return table
function TMODE.TreeRoot()
    return dress(treeSample())
end

--- The sample's status line, as the Footer shows a roll-up: Tin Ore short by 1 to gather, Weak Flux
--- 3 to buy at 2c each.
--- @return string
function TMODE.TreeStatus()
    return L["%s · %s"]:format(L["To gather: %d"]:format(1), L["To buy: %d (%s)"]:format(3, NS.Format.Money(6)))
end

-- ── the recipe card ──────────────────────────────────────────────────────────────────────────

-- The recipe card's sample (v0.2.0's M5), in NS.RecipeCard.Recipe's shape: one Bronze Tube (recipe
-- 3938) from two Bronze Bars at an auction price and one Weak Flux from a vendor, sold to a vendor and
-- on the auction house. The recipe and the items are game content; every threshold, skill and price is
-- INVENTED, never LibKa0s-Recipes-1.0's, ForeverDB's or Auctionator's.
local CARD = {
    recipeID = 3938, english = "Bronze Tube", made = 4371, madeMin = 1, craftNow = 0, afterSub = 1,
    thresholds = { orange = 105, yellow = 125, green = 145, gray = 165, source = "recipes" }, skill = 130,
    sources = {},
    costs = { rows = { { itemID = 2841, english = "Bronze Bar", count = 2, unit = 60, source = "auction", total = 120 },
                       { itemID = 2880, english = "Weak Flux", count = 1, unit = 2, source = "vendor", total = 2 } },
              total = 122, unpriced = 0, partial = false, auctionData = true },
}

local TIN_ORE = "Tin Ore"   -- the source line's English stand-in until item 2771 is cached

--- The recipe card's sample (a fresh copy each call), its name read off the client (English until the
--- item is cached), its chance and profits worked out.
--- @return table
function TMODE.CardSample()
    local card = copy(CARD)
    local RC = NS.RecipeCard
    local t = card.thresholds
    card.name = NS.Compat.ItemName(card.made) or card.english   -- the recipe is named for its item
    card.chance = RC.SkillUpChance(card.skill, t.yellow, t.gray)
    -- Tin Ore from a Tin Vein: Mining 65, the game's own figure (LibKa0s-Recipes-1.0's GatherNodes)
    card.sources[1] = { itemID = 2771, name = NS.Compat.ItemName(2771) or TIN_ORE,
                        where = L["%s · %s"]:format(L["Mining node"], L["%s %d"]:format(L["Mining"], 65)) }
    local k = card.costs
    for _, row in ipairs(k.rows) do row.name = NS.Compat.ItemName(row.itemID) or row.english end
    for key, unit in pairs({ sell = 30, auction = 150 }) do
        local value = key == "auction" and unit * (1 - NS.Constants.PRICES.AUCTION_CUT) or unit
        local profit = value - k.total
        k[key] = { unit = unit, value = value, profit = profit, perSkillUp = RC.ProfitPerSkillUp(profit, card.chance) }
    end
    return card
end

-- ── the reagent card's lists ────────────────────────────────────────────────────────────────

-- The reagent card's sample lists (round 3 R3), in NS.ReagentCard's Sources and UsedIn shapes, for
-- Copper Ore (2770): a Kobold Tunneler's drop and two Copper Veins, then Smelt Copper (2657, Copper Bar
-- 2840) known and Rough Copper Bomb (3923, item 4360) not learned. The creature, the node, the zones
-- and the recipes are game content (their English names stand in, as the recipes' do); every chance
-- and count is INVENTED. No row carries a source record, so nothing can be waypointed.
local LISTS = {
    drops = { { "Kobold Tunneler", "Elwynn Forest", 0.04 } },
    nodes = { { "Copper Vein", "Elwynn Forest", 0.62 }, { "Copper Vein", "Dun Morogh", 0.58 } },
    used = { { 2657, 2840, "Smelt Copper", 1, true, 7 }, { 3923, 4360, "Rough Copper Bomb", 1, false } },
}

local function sampleRows(list, kind)
    local out = {}
    for _, r in ipairs(list) do out[#out + 1] = { name = r[1], zone = r[2], chance = r[3], kind = kind } end
    return out
end

--- The reagent card's sample lists (a fresh copy each call): { sources, usedIn }.
--- @return table
function TMODE.ReagentLists()
    local sources = { itemID = 2770, name = NS.Compat.ItemName(2770) or "Copper Ore", count = 3, bands = {
        { kind = "drop", title = L["Drops"], rows = sampleRows(LISTS.drops, "drop") },
        { kind = "node", title = L["Gathering nodes"], rows = sampleRows(LISTS.nodes, "node") },
    } }
    local usedIn = { itemID = 2770, rows = {}, count = #LISTS.used, known = 0 }
    for _, r in ipairs(LISTS.used) do
        usedIn.rows[#usedIn.rows + 1] = { recipeID = r[1], madeID = r[2], name = r[3], uses = r[4], known = r[5],
                                          can = r[6], icon = NS.Compat.ItemIcon(r[2]) or NS.TreeModel.PLACEHOLDER_ICON }
        if r[5] then usedIn.known = usedIn.known + 1 end
    end
    return { sources = sources, usedIn = usedIn }
end

-- ── the Mats tree ────────────────────────────────────────────────────────────────────────────

-- The Mats tree's sample (v0.2.0's M4): Copper Bar (2840, 5 held, as the tree sample's) and four
-- recipes using it, in NS.TreeModel's used-in node shape: Smelt Bronze (2659, Bronze Bar 2841) and
-- Copper Tube (3924, item 4361) known, Rough Copper Bomb (3923, item 4360) and Copper Chain Pants
-- (2662, item 2852) not learned. The recipes are game content; every count is invented. The English
-- names stand in for the recipes (a recipe's name is no item read) and for the bar until it is cached.
local MATS = {
    { 2659, 2841, "Smelt Bronze", 1, true, 5 },
    { 3924, 4361, "Copper Tube", 2, true, 2 },
    { 3923, 4360, "Rough Copper Bomb", 1, false },
    { 2662, 2852, "Copper Chain Pants", 4, false },
}

local function matsRow(root, r)
    local per, known = r[4], r[5]
    local node = { key = root.key .. "/r" .. r[1], depth = 0, recipeID = r[1], itemID = r[2], name = r[3],
                   need = per, have = math.min(root.have, per), satisfied = root.have >= per, kind = "crafted",
                   known = known, can = r[6], cached = true, children = {} }
    node.icon = NS.Compat.ItemIcon(r[2]) or NS.TreeModel.PLACEHOLDER_ICON
    node.note = L["Uses %d"]:format(per)
    if not known then node.note = L["%s · not learned"]:format(node.note) end
    return node
end

--- The Mats tree's sample root (a fresh copy each call).
--- @return table
function TMODE.MatsRoot()
    local root = { key = "u2840", root = true, usedIn = true, itemID = 2840, depth = -1, need = 0, have = 5,
                   kind = "crafted", cached = true, children = {} }
    root.name = NS.Compat.ItemName(2840) or "Copper Bar"
    root.icon = NS.Compat.ItemIcon(2840) or NS.TreeModel.PLACEHOLDER_ICON
    for _, r in ipairs(MATS) do root.children[#root.children + 1] = matsRow(root, r) end
    root.note = L["Used in %d recipes"]:format(#root.children)
    return root
end

--- The Mats tree sample's status line, as the Footer shows a used-in count.
--- @return string
function TMODE.MatsStatus()
    return L["Used in %d recipes · %d known"]:format(#MATS, 2)
end

-- ── the tracker ──────────────────────────────────────────────────────────────────────────────

-- The mockup's Recipe tracker: Bronze Tube x3, its leaves Tin Ore 1/2, Weak Flux 0/3 and Copper Ore
-- (done), in NS.Tracker's entry shape with the leaves (NS.TreeModel:Leaves' shape) carried along.
local TRACKER = {
    { recipeID = 3938, qty = 3, name = "Bronze Tube", leaves = {
        { itemID = 2771, have = 1, need = 2, kind = "gathered" },
        { itemID = 2880, have = 0, need = 3, kind = "vendor" },
        { itemID = 2770, have = 7, need = 2, kind = "gathered" },
    } },
}

--- The tracker's sample entries (a fresh copy each call).
--- @return table
function TMODE.Tracked()
    return copy(TRACKER)
end

-- ── the item tooltip ─────────────────────────────────────────────────────────────────────────

-- The mockup's Item tooltips board: Mild Spices, from a vendor at 9c with 85 sellers, the nearest in
-- Goldshire, used in seven recipes. The vendor and the subzone stay English literals: the client has
-- no name read for an NPC by name, and Goldshire is a subzone with no uiMapID of its own
-- (docs/smoke-tests.md LOC-1 records both). The block is the live one's two lines since the window
-- redo's R3 (no brand, no recipe names, no held line).
local TOOLTIP = {
    [2678] = { price = 9, sellers = 85, vendor = "Tharynn Bouden", zone = "Goldshire", usedIn = 7 },
}

--- The tooltip block's sample lines for `itemID`, in NS.Tooltip.Lines' row shape ({ text, token,
--- kind }), or nil for an item with no sample: the test marker (preview-mode: the block says it is
--- sample data), then the live block's two lines.
--- @param itemID number
--- @return table|nil
function TMODE.TooltipLines(itemID)
    local s = TOOLTIP[itemID]
    if not s then return nil end
    local badge = L["%s · %d sellers"]:format(L["Vendor · %s"]:format(NS.Format.Money(s.price)), s.sellers)
    return {
        { text = L["Test mode: sample data"], token = "gtip.muted" },
        { text = L["%s · %s"]:format(badge, L["Nearest: %s, %s"]:format(s.vendor, s.zone)), token = "tc.badgeVendor",
          kind = "vendor" },
        { text = L["Used in %d of your recipes"]:format(s.usedIn), token = "gtip.body" },
    }
end
