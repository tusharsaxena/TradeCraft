local _, NS = ...
-- modules/TestMode.lua — what test mode shows (preview-mode; the plan's M8): the design mockup's
-- sample values (https://claude.ai/artifact/7mfFNqBde7CF9E3W7fUKBd, its Mats bar, docked tree and
-- Extras boards) for the mats bar, the Recipe tree window, the tracker and three item tooltips, and
-- (the test-sim re-look, docs/test-sim/2026-12-09/) each reagent card's own lists and the shopping
-- window's list, and (docs/test-sim/2026-12-14/) the reagent badges' prices, so every surface can be seen, placed and skinned on a character with no profession,
-- no mats and no ForeverDB. The waypoint arrow's sample is the library's (core/WaypointSetup.lua).
--
-- The items, recipes and the one vendor are real game content (ids and names), so the client draws
-- their icons and links; every count, price and seller tally is the mockup's, INVENTED, never a
-- ForeverDB row (ForeverDB's data is GPL-3.0). No sample names a person (preview-mode, *Sample
-- characters*): the vendor and the trainers are game content, not sample characters. Nothing is stored, and nothing
-- here is read while test mode is off. Each surface draws its sample through its own render path:
-- the tree window through NS.TreeView (the plan's M5), the bar through the real bar (M6), the
-- tracker through its real lines (M7), the tooltip through the real block writer (M7) and the
-- shopping window through its real rows.
--
-- Where the mockup and the seed disagree the seed wins: Rough Stone is a Stone mat in
-- defaults/MatCategories_Forever.lua (the mockup's bar files it under Ore), and the mockup's Ruined
-- Pelt is no trade good, so the sample shows Ruined Leather Scraps in its place.

NS.TestMode = NS.TestMode or {}
local TMODE = NS.TestMode
local L = NS.L

-- ── the mats bar ─────────────────────────────────────────────────────────────────────────────

-- The mats bar's sample, in MatsBar:Model()'s shape (the plan's M6): held categories by key, each with
-- its items; totals and tops are worked out, and BarModel lays them in the player's category order
-- (the test-sim re-look's TS-3). Herb holds ten mats, so its flyout passes the default
-- flyColumnMax of 6 into rows (TS-4), the last of them Stranglekelp at 0 and grayed, as an Always show
-- mat none of is held draws; Linen Cloth's 1208 gives Cloth a four-digit count at the default icon
-- size (TS-9); Lesser Magic Essence is uncommon beside the common Strange Dust, so Slot border:
-- quality draws two colors (TS-10).
--
-- The account mode (MA-06, docs/superpowers/specs/2026-12-24-matsbar-account-design.md) is sampled
-- whatever the data source, so the second number and the away look can be seen and placed on a
-- character with no Loot History and no Syndicator; Count the whole account off (bar.account) still
-- turns it off, as it does the live bar, and the sample is then the bags-only one (no totals, ranks or
-- account sums, the away mats gone). An item's `n` is its bags count and its `at` what it holds in the
-- other locations, by C.LOCATIONS key (none when it gives none). Its total and rank are not constants
-- (the 2026-12-26 test-sim re-look's TS-1): BarModel weighs the holdings through the player's Locations
-- list with the live model's own rule (NS.MatsBar.Weigh), so unticking a location or dragging the
-- order changes the sample as it changes the live bar. Under the default list, Herb's Wild Steelbloom
-- is held only in this character's bank (rank 2) and its Kingsblood only in an alt's bags (rank 5,
-- Alts' bags), so the flyout shows two dimmed mats ranked after the bag mats, bank first; Linen's 1350
-- puts a four-digit total in the top corner.
local BAR = {
    { key = "Herb",      items = { { itemID = 2447, n = 14, at = { bank = 6 } }, { itemID = 765, n = 11 },
                                   { itemID = 2449, n = 6, at = { bank = 12 } }, { itemID = 2453, n = 5 },
                                   { itemID = 2450, n = 4, at = { mail = 5 } }, { itemID = 785, n = 3 }, { itemID = 2452, n = 2 },
                                   { itemID = 3355, n = 0, at = { bank = 6 } }, { itemID = 3356, n = 0, at = { altBags = 3 } },
                                   { itemID = 3820, n = 0, grayed = true } } },
    { key = "Ore",       items = { { itemID = 2770, n = 7, at = { altBank = 12 } }, { itemID = 2771, n = 1 } } },
    { key = "Bar",       items = { { itemID = 2840, n = 5 }, { itemID = 2841, n = 2, at = { bank = 8 } } } },
    { key = "Stone",     items = { { itemID = 2835, n = 4 } } },
    { key = "Cloth",     items = { { itemID = 2589, n = 1208, at = { altBank = 142 } }, { itemID = 2592, n = 8 } } },
    { key = "Leather",   items = { { itemID = 2318, n = 12 }, { itemID = 2934, n = 4 }, { itemID = 783, n = 2 } } },
    { key = "Meat",      items = { { itemID = 769, n = 4 }, { itemID = 2672, n = 3 }, { itemID = 3173, n = 2 },
                                   { itemID = 2674, n = 1 } } },
    { key = "Fish",      items = { { itemID = 6291, n = 5 }, { itemID = 6303, n = 1 } } },
    { key = "Egg",       items = { { itemID = 6889, n = 2 } } },
    { key = "Spice",     items = { { itemID = 2678, n = 4 } } },
    { key = "Elemental", items = { { itemID = 7067, n = 1 } } },
    { key = "Enchant",   items = { { itemID = 10940, n = 3 }, { itemID = 10938, n = 2 } } },
    { key = "Parts",     items = { { itemID = 4359, n = 5 } } },
}

-- A deep copy: a caller may sort or trim what it is handed.
local function copy(t)
    if type(t) ~= "table" then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = copy(v) end
    return out
end

-- One sample item in the account model's item shape ({ itemID, n, total, rank, away, grayed }), its
-- total and rank weighed against `locs` (MB.Locations) as MB.Model weighs a live row: a grayed mat
-- (held nowhere) carries no total and ranks after every location, and a mat held only in unticked
-- locations is nil, as the live model drops it. With the account mode off (`last` nil), the bags-only
-- shape ({ itemID, n, grayed }), and nil for an away mat, which the bags-only bar never shows.
local function accountItem(item, locs, last)
    local out = { itemID = item.itemID, n = item.n, grayed = item.grayed }
    if not last then
        if item.n == 0 and not item.grayed then return nil end
        return out
    end
    if item.grayed then
        out.rank = last
        return out
    end
    local row = copy(item.at or {})
    row.bags = item.n
    local _, total, rank = NS.MatsBar.Weigh(row, locs, last)
    if item.n == 0 and total == 0 then return nil end
    out.total, out.rank = total, rank
    out.away = (item.n == 0 and total > 0) or nil
    return out
end

--- The mats bar's sample model, in NS.MatsBar.Order()'s order (the keys it holds no sample for
--- skipped): each category's bags total, account total (nil with Count the whole account off) and
--- top item worked out from its items, weighed through the Locations list, its items in the live
--- model's rank order (NS.MatsBar.SortItems' "count").
--- @return table
function TMODE.BarModel()
    local byKey = {}
    for _, cat in ipairs(BAR) do byKey[cat.key] = cat end
    local acct = NS.GetSetting("bar.account") ~= false
    local locs = acct and NS.MatsBar.Locations() or nil
    local last = locs and #locs + 1 or nil
    local out = {}
    for _, key in ipairs(NS.MatsBar.Order()) do
        local cat = byKey[key]
        if cat then
            local total, account, top, items = 0, 0, nil, {}
            for _, item in ipairs(cat.items) do
                local it = accountItem(item, locs, last)
                if it then
                    items[#items + 1] = it
                    total = total + it.n
                    account = account + (it.total or 0)
                    if not top or it.n > top.n then top = it end
                end
            end
            out[#out + 1] = { key = cat.key, total = total, account = acct and account or nil, top = copy(top),
                items = NS.MatsBar.SortItems(items, "count") }
        end
    end
    return out
end

-- ── the Recipe tree ────────────────────────────────────────────────────────────────────────────

-- The mockup's docked tree board: Bronze Tube (recipe 3938) x3, in NS.TreeModel:Build's node shape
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
    if node.kind == "vendor" then node.note = L["Vendor · %s"]:format(NS.Format.Coins(node.price or 0)) end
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
    return L["%s · %s"]:format(L["To gather: %d"]:format(1), L["To buy: %d (%s)"]:format(3, NS.Format.Coins(6)))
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

-- Who teaches the sample's recipe (TradeCraft#8), in NS.RecipeTaught's shape: three of the game's own
-- engineering trainers, each with its zone by uiMapID and the English name it falls back to. The skill is
-- the sample's orange threshold. No row carries a source, so nothing is waypointed.
local TRAINERS = {
    { "Lilliam Sparkspindle", { 1453, "Stormwind City" } },
    { "Springspindle Fizzlegear", { 1455, "Ironforge" } },
    { "Buzzek Bracketswing", { 1446, "Tanaris" } },
}

local function taughtSample()
    local t = { kind = "trainer", profession = L["Engineering"], skill = CARD.thresholds.orange, rows = {} }
    for i, r in ipairs(TRAINERS) do
        t.rows[i] = { name = r[1], zone = NS.Compat.MapName(r[2][1]) or r[2][2], placed = false }
    end
    return t
end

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
    card.taught = taughtSample()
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

-- The reagent card's sample lists (round 3 R3; the test-sim re-look's TS-1), in NS.ReagentCard's
-- Sources and UsedIn shapes, one set per reagent of the tree sample, so each row's card lists its own:
-- Copper Ore's drop and two veins, Tin Ore's vein, each bar's smelt, and the recipes each item really
-- goes into (LibKa0s-Recipes-1.0's Forever table: Smelt Copper takes Copper Ore, Smelt Bronze Copper
-- and Tin Bar, Rough Copper Bomb Copper Bar, Bronze Tube Bronze Bar and Weak Flux). Weak Flux has no
-- source row: its vendor cannot be checked offline, so its card says no source is recorded. Bronze Tube,
-- the sample recipe, is not learned here either, as its own card says (docs/test-sim/2026-12-30/ TS-1). The
-- creature, the nodes, the zones and the recipes are game content; every chance and count is INVENTED.
-- A zone is the client's map name by uiMapID (TS-13; localization-§4), its English name the fallback
-- until the map is read (docs/smoke-tests.md LOC-1 reads them in game). No row carries a source
-- record, so nothing can be waypointed.
local ELWYNN, DUN_MOROGH, REDRIDGE = { 1429, "Elwynn Forest" }, { 1426, "Dun Morogh" }, { 1433, "Redridge Mountains" }

-- itemID -> { english, drops, nodes, crafted, used }. A drop or node row is { name, zone, chance }; a
-- crafted row { recipeID, name } (known, as the tree's smelts are); a Used in row { recipeID, madeID,
-- name, uses, known, can }.
local LISTS = {
    [2770] = { english = "Copper Ore",
               drops = { { "Kobold Tunneler", ELWYNN, 0.04 } },
               nodes = { { "Copper Vein", ELWYNN, 0.62 }, { "Copper Vein", DUN_MOROGH, 0.58 } },
               used = { { 2657, 2840, "Smelt Copper", 1, true, 7 } } },
    [2840] = { english = "Copper Bar", crafted = { { 2657, "Smelt Copper" } },
               used = { { 2659, 2841, "Smelt Bronze", 1, true, 0 }, { 3923, 4360, "Rough Copper Bomb", 1, false } } },
    [2771] = { english = "Tin Ore", nodes = { { "Tin Vein", REDRIDGE, 0.55 } },
               used = { { 3304, 3576, "Smelt Tin", 1, true, 1 } } },
    [3576] = { english = "Tin Bar", crafted = { { 3304, "Smelt Tin" } },
               used = { { 2659, 2841, "Smelt Bronze", 1, true, 0 } } },
    [2841] = { english = "Bronze Bar", crafted = { { 2659, "Smelt Bronze" } },
               used = { { 3938, 4371, "Bronze Tube", 2, false } } },
    [2880] = { english = "Weak Flux", used = { { 3938, 4371, "Bronze Tube", 1, false } } },
}

local function sampleRows(list, kind)
    local out = {}
    for _, r in ipairs(list or {}) do
        out[#out + 1] = { name = r[1], zone = NS.Compat.MapName(r[2][1]) or r[2][2], chance = r[3], kind = kind }
    end
    return out
end

local function craftedRows(list)
    local out = {}
    for _, r in ipairs(list or {}) do out[#out + 1] = { name = r[2], kind = "crafted", recipeID = r[1], known = true } end
    return out
end

--- The reagent card's sample lists for `itemID` (a fresh copy each call): { sources, usedIn }. An item
--- with no sample set gets empty lists (no source recorded, used in no recipe).
--- @param itemID number|nil
--- @return table
function TMODE.ReagentLists(itemID)
    local set = LISTS[itemID] or {}
    local sources = { itemID = itemID, name = NS.Compat.ItemName(itemID) or set.english, count = 0, bands = {} }
    for _, b in ipairs({
        { kind = "drop", title = L["Drops"], rows = sampleRows(set.drops, "drop") },
        { kind = "node", title = L["Gathering nodes"], rows = sampleRows(set.nodes, "node") },
        { kind = "crafted", title = L["Crafted"], rows = craftedRows(set.crafted) },
    }) do
        if #b.rows > 0 then
            sources.bands[#sources.bands + 1] = b
            sources.count = sources.count + #b.rows
        end
    end
    if sources.count == 0 then sources.status = "none" end
    local usedIn = { itemID = itemID, rows = {}, count = 0, known = 0 }
    for _, r in ipairs(set.used or {}) do
        usedIn.rows[#usedIn.rows + 1] = { recipeID = r[1], madeID = r[2], name = r[3], uses = r[4], known = r[5],
                                          can = r[6], icon = NS.Compat.ItemIcon(r[2]) or NS.TreeModel.PLACEHOLDER_ICON }
        if r[5] then usedIn.known = usedIn.known + 1 end
    end
    usedIn.count = #usedIn.rows
    return { sources = sources, usedIn = usedIn }
end

-- ── the tracker ──────────────────────────────────────────────────────────────────────────────

-- The mockup's Recipe tracker: Bronze Tube x3, its leaves Tin Ore 1/2, Weak Flux 0/3 and Copper Ore
-- (done), in NS.Tracker's entry shape with the leaves (NS.TreeModel:Leaves' shape) carried along. Its
-- `skill` (120, INVENTED) rides the Ready to craft preview, so the card draws its difficulty word and
-- skill-up chance on a character without Engineering: against Bronze Tube's real thresholds (yellow
-- 105, gray 155, LibKa0s-Recipes-1.0) it reads Yellow and a 70% skill-up (docs/test-sim/2026-12-26/ TS-2).
local TRACKER = {
    { recipeID = 3938, qty = 3, name = "Bronze Tube", skill = 120, leaves = {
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

-- ── the shopping window ──────────────────────────────────────────────────────────────────────

-- The shopping window's sample (the test-sim re-look's TS-5), in its own row shape (NS.ShoppingWindow's
-- entries), laid as the live list is, the sold rows first: the tree sample's vendor leaf, Weak Flux x3
-- at 2c each for Bronze Tube; Rune Thread x24 for Runecloth Bag, 12g 34s 56c, the three coins the Price
-- column is sized for (C.SHOP_WINDOW.COL_PRICE); and Coarse Thread x4 for Fine Leather Boots, a row the
-- vendor does not sell (docs/test-sim/2026-12-31/ TS-1). The items and the recipes that take them are
-- game content; the prices are INVENTED. No row carries a merchant slot, so nothing can be bought.
local SHOP = {
    { itemID = 2880, n = 3, need = 3, gross = 3, sold = true, checked = true, price = 2, ["for"] = { 3938 } },
    { itemID = 14341, n = 24, need = 24, gross = 24, sold = true, checked = true, price = 5144, ["for"] = { 18405 } },
    { itemID = 2320, n = 4, need = 4, gross = 4, sold = false, checked = false, ["for"] = { 2158 } },
}

--- The shopping window's sample rows (a fresh copy each call).
--- @return table
function TMODE.ShopRows()
    return copy(SHOP)
end

-- ── the reagent badges ───────────────────────────────────────────────────────────────────────

-- The reagent badges' sample prices (the 2026-12-14 test-sim re-look's TS-2), INVENTED constants in
-- copper: a gathered reagent's auction value, 1g 23s 45c (three coins, so BADGES-7's width check can be
-- read in test mode), and a vendor reagent's price, 2s 50c. The badge's kind and subtype stay the real
-- slot's (NS.Classify:Primary); no Auctionator or ForeverDB read is made for them.
local BADGE_PRICE = { gathered = 12345, vendor = 250 }

--- A reagent badge's sample price in copper for `kind` ("gathered" or "vendor"), nil for any other.
--- @param kind string
--- @return number|nil
function TMODE.BadgePrice(kind)
    return BADGE_PRICE[kind]
end

-- ── the item tooltip ─────────────────────────────────────────────────────────────────────────

-- The mockup's Item tooltips board: Mild Spices, from a vendor at 9c with 85 sellers, the nearest in
-- Goldshire, used in seven recipes. The vendor and the subzone stay English literals: the client has
-- no name read for an NPC by name, and Goldshire is a subzone with no uiMapID of its own
-- (docs/smoke-tests.md LOC-1 records both). The block is the live one's two lines since the window
-- redo's R3 (no brand, no recipe names, no held line). Copper Ore (gathered, from a Copper Vein in
-- Elwynn Forest, the zone by uiMapID as the reagent lists read it) and Copper Bar (crafted by Smelt
-- Copper) join it (the test-sim re-look's TS-8), both on the bar and in the tree sample, so each badge
-- color can be seen. Every count is INVENTED. Copper Ore's line ends " · AH <coins>" as the live one does
-- since R8-TC1, at the badges' sample price (BadgePrice), never read from Auctionator (TS-3 of the
-- 2026-12-16 test-sim re-look).
local TOOLTIP = {
    [2678] = { kind = "vendor", price = 9, sellers = 85, vendor = "Tharynn Bouden", zone = "Goldshire", usedIn = 7 },
    [2770] = { kind = "gathered", skill = 1, map = ELWYNN, usedIn = 4 },
    [2840] = { kind = "crafted", maker = "Smelt Copper", usedIn = 6 },
}

-- The block's first line for sample `s`, as NS.Tooltip writes it for its kind, and its token.
local function firstLine(s)
    if s.kind == "gathered" then
        local where = L["%s · %s"]:format(L["Mining node"], L["%s %d"]:format(L["Mining"], s.skill))
        where = L["%s · %s"]:format(where, NS.Compat.MapName(s.map[1]) or s.map[2])
        local text = L["Gathered · %s"]:format(where)
        local ah = NS.Prices.AHText(TMODE.BadgePrice("gathered"))
        return ah and L["%s · %s"]:format(text, ah) or text, "tc.badgeGathered"
    elseif s.kind == "crafted" then
        return L["%s · %s"]:format(L["Crafted"], L["Made by %s"]:format(s.maker)), "tc.badgeCrafted"
    end
    local badge = L["%s · %d sellers"]:format(L["Vendor · %s"]:format(NS.Format.Coins(s.price)), s.sellers)
    return L["%s · %s"]:format(badge, L["Nearest: %s, %s"]:format(s.vendor, s.zone)), "tc.badgeVendor"
end

--- The tooltip block's sample lines for `itemID`, in NS.Tooltip.Lines' row shape ({ text, token,
--- kind }), or nil for an item with no sample: the test marker (preview-mode: the block says it is
--- sample data), then the live block's two lines, each unless its argument is false (`tooltip.source` and
--- `tooltip.usedIn`).
--- @param itemID number
--- @param source boolean|nil
--- @param usedIn boolean|nil
--- @return table|nil
function TMODE.TooltipLines(itemID, source, usedIn)
    local s = TOOLTIP[itemID]
    if not s then return nil end
    local lines = { { text = L["Test mode: sample data"], token = "gtip.muted", role = "note" } }
    if source ~= false then
        local text, token = firstLine(s)
        lines[#lines + 1] = { text = text, token = token, kind = s.kind }
    end
    if usedIn ~= false then
        lines[#lines + 1] = { text = L["Used in %d of your recipes"]:format(s.usedIn), token = "gtip.body" }
    end
    return lines
end
