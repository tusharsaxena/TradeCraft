-- tests/test_prices.lua — the card's prices (modules/Prices.lua, v0.2.0's M5, its spec 5): a vendor's
-- buy price from ForeverDB through NS.Classify:BestVendor (read only while ForeverDB is loaded, never
-- loading it, and the same function the Recipe tree's model prices with), the auction price from
-- Auctionator's public API (read only, nothing stored), a unit price vendor first, and an item's
-- sell price. Review Focus 4 (Auctionator absent, raising or unscanned) is here.
--
-- The fixture is tests/tree_env.lua's over the kit's invented recipes and ForeverDB rows. Every id is
-- invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local function setup(opts) return Env.setup(T, opts) end

-- A stable dump of a table (sorted keys), so a before and an after can be compared whole.
local function dump(v, seen)
    if type(v) ~= "table" then return tostring(v) end
    seen = seen or {}
    if seen[v] then return "<cycle>" end
    seen[v] = true
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local out = {}
    for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. dump(v[k], seen) end
    return "{" .. table.concat(out, ",") .. "}"
end

local function stored(NS)
    return dump({ profile = NS.db.profile, global = NS.db.global, char = NS.db.char })
end

-- Auctionator's public API as a case wants it: `price(caller, itemID)` answers the read.
local function auctionator(m, price)
    m.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = price } } }
end

test("prices: Auctionator absent, raising or unscanned reads nil; the card says no auction data and stores nothing", function()
    -- red under: an error out of a raising Auctionator, a zero or a nil read as a price, a card with
    -- no "No auction data" line, or a price written into the SavedVariables
    local cases = {
        { "absent", function(m) m.Auctionator = nil end },
        { "raising", function(m) auctionator(m, function() error("Auctionator exploded") end) end },
        { "unscanned", function(m) auctionator(m, function() return nil end) end },
    }
    for _, case in ipairs(cases) do
        local c = setup()
        local NS, L = c.NS, c.NS.L
        case[2](c.m)
        local before = stored(NS)
        assertTrue(NS.Prices.Auction(I.bar) == nil, case[1] .. ": no auction price")
        local card = NS.RecipeCard.Recipe(I.dagger)
        assertEqual(card.costs.auctionData, false, case[1] .. ": no auction data")
        assertTrue(card.costs.auction == nil, case[1] .. ": no auction line's figures")
        assertTrue(NS.RecipeTree.ShowRecipe(I.dagger), case[1] .. ": the tree opens")
        local text = Env.texts(NS.TreeCard.Lines(NS.RecipeTree.View()))
        assertTrue(text:find(L["No auction data"], 1, true) ~= nil, case[1] .. ": the card says so:\n" .. text)
        assertEqual(stored(NS), before, case[1] .. ": nothing stored")
        c.done()
    end
end)

test("prices: the auction read asks Auctionator.API.v1.GetAuctionPriceByItemID with the caller id TradeCraft", function()
    -- red under: another caller id, the read not made under the public API, or a zero taken as a price
    local c = setup()
    local NS = c.NS
    local asked = {}
    auctionator(c.m, function(caller, id)
        asked[#asked + 1] = { caller = caller, id = id }
        if id == I.bar then return 125 end
        return 0
    end)
    assertTrue(NS.Compat.AuctionatorLoaded(), "loaded")
    assertEqual(NS.Prices.Auction(I.bar), 125)
    assertEqual(asked[1].caller, "TradeCraft", "the caller id")
    assertEqual(asked[1].caller, NS.Constants.PRICES.AUCTION_CALLER, "from the constant")
    assertEqual(asked[1].id, I.bar)
    assertTrue(NS.Prices.Auction(I.herb) == nil, "a zero is no price")
    c.m.Auctionator = nil
    assertTrue(not NS.Compat.AuctionatorLoaded(), "absent")
    c.done()
end)

test("prices: Unit prefers the best vendor, then the auction price", function()
    -- red under: the auction price winning over a vendor, or no fallback to the auction price
    local c = setup()
    local NS = c.NS
    NS.Classify:LoadSources()
    auctionator(c.m, function(_, id) return id == F.blade and 999 or (id == I.herb and 40 or nil) end)
    local vendor = NS.Prices.Vendor(F.blade)
    assertTrue(type(vendor) == "number" and vendor > 0, "the blade has a vendor price")
    local unit, source = NS.Prices.Unit(F.blade)
    assertEqual(unit, vendor, "the vendor's price first")
    assertEqual(source, "vendor")
    unit, source = NS.Prices.Unit(I.herb)
    assertEqual(unit, 40, "no vendor: the auction price")
    assertEqual(source, "auction")
    unit, source = NS.Prices.Unit(F.pebble)
    assertTrue(unit == nil and source == nil, "neither: no price")
    c.done()
end)

test("prices: Vendor reads ForeverDB's sources through Classify:BestVendor, only while ForeverDB is loaded, and TreeModel uses the same function", function()
    -- red under: BestVendor handed an item id, ForeverDB loaded by a price read, or the tree's model
    -- pricing a vendor through a copy of its own
    local c = setup()
    local NS = c.NS
    local handed = {}
    local real = NS.Classify.BestVendor
    NS.Classify.BestVendor = function(self, src)
        handed[#handed + 1] = src
        return real(self, src)
    end
    assertTrue(NS.Prices.Vendor(F.blade) == nil, "ForeverDB not loaded: no price")
    assertEqual(c.fdb.loads, 0, "and nothing loaded it")
    NS.Classify:LoadSources()
    local price = NS.Prices.Vendor(F.blade)
    assertTrue(type(price) == "number", "loaded: the best vendor's price")
    assertTrue(#handed >= 1, "through BestVendor")
    for _, src in ipairs(handed) do assertEqual(type(src), "table", "a sources table, never an id") end
    local calls = 0
    local vendor = NS.Prices.Vendor
    NS.Prices.Vendor = function(id)
        calls = calls + 1
        return vendor(id)
    end
    local node = NS.TreeModel:Build({ itemID = F.blade }, 1)
    NS.TreeModel:Rollup(node)
    assertTrue(calls >= 1, "the tree's model prices through NS.Prices.Vendor")
    c.done()
end)

test("prices: the sell price is nil for an uncached item or a raising read", function()
    -- red under: an uncached item's sell price read as 0, or a secret taken as a price
    local c = setup()
    local NS = c.NS
    local cached = { [I.bar] = 30, [I.herb] = 0 }
    c.m.C_Item.GetItemInfo = function(id)
        local sell = cached[id]
        if sell == nil then return nil end
        return "Fixture", "|Hitem:" .. id .. "|h", 1, 1, 1, "Trade Goods", "Parts", 20, "", 134400, sell
    end
    assertEqual(NS.Compat.ItemSellPrice(I.bar), 30)
    assertEqual(NS.Compat.ItemSellPrice(I.herb), 0, "cached, sells for nothing")
    assertTrue(NS.Compat.ItemSellPrice(I.ore) == nil, "uncached: nil")
    assertEqual(NS.Prices.Sell(I.bar), 30)
    assertTrue(NS.Prices.Sell(I.ore) == nil, "uncached: no sell price")
    assertTrue(NS.Prices.Sell(I.herb) == nil, "nothing to a vendor is no sell price")
    cached[I.ore] = T.secret(5)
    assertTrue(NS.Compat.ItemSellPrice(I.ore) == nil, "a secret is no price")
    c.m.C_Item.GetItemInfo = function() error("fixture raise") end
    assertTrue(NS.Compat.ItemSellPrice(I.bar) == nil, "a raising item read is no price, never an error")
    c.done()
end)

test("prices: SourceText words a reagent's source with its price: gathered as AH coins, vendor never AH, test mode's sample with no Auctionator read (R8-TC1)", function()
    -- red under: a gathered price with no "AH" mark, an auction price on a vendor reagent, a placeholder
    -- where Auctionator has no scan, a sample price read from Auctionator, or a kind in the wrong token
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    local reads = 0
    auctionator(c.m, function(_, id)
        reads = reads + 1
        return (id == I.herb and 89) or (id == F.blade and 999) or nil
    end)
    NS.Classify:LoadSources()
    local herb = L["Gathered · %s"]:format(L["Herb"])
    local text, token = NS.Prices.SourceText("gathered", "herb", I.herb)
    assertEqual(text, L["%s · %s"]:format(herb, L["AH %s"]:format("<coins 89>")), "gathered: Gathered · Herb · AH <coins>")
    assertEqual(token, "tc.badgeGathered")
    assertEqual((NS.Prices.SourceText("gathered", "herb", F.pebble)), herb, "no scan: no AH part, no placeholder")
    local vendor = NS.Prices.Vendor(F.blade)
    text, token = NS.Prices.SourceText("vendor", nil, F.blade)
    assertEqual(text, L["Vendor · %s"]:format("<coins " .. vendor .. ">"), "vendor: the best vendor's price, never the AH's")
    assertEqual(token, "tc.badgeVendor")
    assertEqual((NS.Prices.SourceText("crafted", nil, I.bar)), L["Crafted"])
    assertEqual((NS.Prices.SourceText("crafted", nil, I.bar, { note = "Made by X" })), "Made by X", "the row's note")
    text, token = NS.Prices.SourceText(nil, nil, I.bar)
    assertEqual(text, L["Unknown"])
    assertEqual(token, "tc.badgeUnknown")
    reads = 0
    text = NS.Prices.SourceText("gathered", "herb", I.herb, { sample = true })
    assertEqual(text, L["%s · %s"]:format(herb, L["AH %s"]:format("<coins " .. NS.TestMode.BadgePrice("gathered") .. ">")), "the sample price")
    assertEqual((NS.Prices.SourceText("vendor", nil, F.blade, { sample = true })),
        L["Vendor · %s"]:format("<coins " .. NS.TestMode.BadgePrice("vendor") .. ">"))
    assertEqual((NS.Prices.SourceText("vendor", nil, F.blade, { sample = true, price = 2 })),
        L["Vendor · %s"]:format("<coins 2>"), "opts.price wins over the sample's and the live price (TS-2)")
    assertEqual(reads, 0, "a sample never reads Auctionator")
    assertEqual((NS.Prices.SourceText("gathered", "herb", I.herb, { money = NS.Format.Money })),
        L["%s · %s"]:format(herb, L["AH %s"]:format(NS.Format.Money(89))), "opts.money formats the price")
    c.done()
end)
