-- tests/test_reagent_card.lua — round 3 R3 (its spec decision 6): the reagent card's Sources and Used
-- in tabs. The pure model (modules/ReagentCard.lua: the source kinds and their order, the drops by
-- chance, a vendor's price, the recipes using the reagent in the used-in tree's order) and its painter
-- (modules/TreeCardList.lua under modules/TreeCard.lua's icon header: the tabs and their counts, the
-- SortHeaderBar column header, the 24 px striped rows, the folding bands, the scroll, the footer, the
-- row tooltips and clicks). Review Focus 3 (extreme source lists) and 4 (the tab across selections,
-- rebuilds and the fold) are here.
--
-- The fixture is tests/card_env.lua's (over tests/tree_env.lua, the kit's invented recipes and
-- ForeverDB rows). Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local K = dofile("tests/card_env.lua")
local rowFor, MIXED, setup, I, F = K.rowFor, K.MIXED, K.setup, K.I, K.F

-- `n` invented drop rows, the first `n` chances counting down from 0.99.
local function drops(n)
    local out = {}
    for i = 1, n do
        out[i] = { kind = "drop", id = 990700 + i, name = "Fixture Creature " .. i, chance = 1 - i / 100 }
    end
    return out
end

-- The Recipe tree on MIXED with the blade's row selected: the reagent card is up. `sources` (a
-- Classify:Sources answer) stands in for ForeverDB's rows when given.
local function onBlade(c, sources)
    local NS = c.NS
    if sources then NS.Classify.Sources = function() return sources end end
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(480, 400)
    rowFor(view, F.blade).select:__fire("OnClick")
    return view, view.cardList
end

local function rowTexts(list, NS)
    local out = {}
    for _, r in ipairs(NS.TreeCardList.Rows(list)) do out[#out + 1] = r.text end
    return out
end

local function bandRow(list, NS, text)
    for _, r in ipairs(NS.TreeCardList.Rows(list)) do if r.band and r.text == text then return r end end
    return nil
end

local function plainRows(list, NS)
    local out = {}
    for _, r in ipairs(NS.TreeCardList.Rows(list)) do if not r.band and not r.message then out[#out + 1] = r end end
    return out
end

local function wheel(list, delta) list.body:__fire("OnMouseWheel", delta) end

test("reagent card model: sources fold into Drops, Vendors, Gathering nodes, Crafted and Other, only the kinds present, in that order, drops by chance highest first", function()
    -- red under: a band for a kind with no rows, the kinds out of order, drops in ForeverDB's order,
    -- or a vendor's price read as a chance
    local c = setup()
    local NS = c.NS
    NS.Classify.Sources = function()
        return {
            { kind = "drop", id = 990711, name = "Fixture A", chance = 0.30 },
            { kind = "vendor", id = 990714, name = "Fixture Seller", price = 38 },
            { kind = "drop", id = 990712, name = "Fixture B", chance = 0.72 },
            { kind = "object", id = 990715, name = "Fixture Node", chance = 1 },
            { kind = "drop", id = 990713, name = "Fixture C", chance = 0.05 },
        }
    end
    NS.Classify.RankVendors = function(_, src)
        local out = {}
        for _, s in ipairs(src) do if s.kind == "vendor" then out[#out + 1] = { src = s, zone = "Fixture Vale" } end end
        return out
    end
    NS.RecipeFacts.MakersOf = function() return { I.dagger } end
    local m = NS.ReagentCard.Sources({ itemID = F.blade, kind = "gathered", name = "Fixture blade" })
    local kinds = {}
    for i, b in ipairs(m.bands) do kinds[i] = b.kind end
    assertEqual(table.concat(kinds, ","), "drop,vendor,node,crafted", "the kinds present, in order")
    local d = m.bands[1].rows
    assertEqual(d[1].chance .. "," .. d[2].chance .. "," .. d[3].chance, "0.72,0.3,0.05", "drops by chance, highest first")
    local v = m.bands[2].rows[1]
    assertEqual(v.price, 38, "the vendor's price")
    assertTrue(v.chance == nil, "and no chance")
    assertEqual(v.zone, "Fixture Vale", "RankVendors' zone")
    local cr = m.bands[4].rows[1]
    assertEqual(cr.recipeID, I.dagger, "the maker")
    assertEqual(cr.name, "Fixture Dagger", "by its recipe's name")
    assertEqual(m.count, 6, "every row counted")
    assertTrue(m.status == nil, "no status with rows")
    assertEqual(NS.ReagentCard.Rate(0.5), "~50%", "the base ForeverDB's rate carries ~")
    c.done()
end)

test("reagent card: the card is the icon header, then Sources and Used in tabs with their counts; Sources is the default on each new reagent", function()
    -- red under: no tabs, a count missing, the Used in tab kept on the next reagent, or the tabs left
    -- up on the recipe card
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local used = {}
    for i = 1, 5 do used[i] = { recipeID = 990800 + i, name = "Fixture Recipe " .. i, uses = 1, known = false } end
    NS.ReagentCard.UsedIn = function() return { rows = used, count = 5, known = 0 } end
    NS.ReagentCard.UsedInCount = function() return { count = 5, known = 0 } end
    local view, list = onBlade(c, drops(24))
    assertTrue(NS.TreeCard.Head(view):IsShown(), "the icon header")
    assertTrue(list ~= nil and list:IsShown(), "the list under it")
    assertEqual(NS.TreeCard.Tab(view), "sources", "Sources by default")
    local tabs = NS.TreeCardList.Tabs(list)
    assertEqual(tabs.sources.label:GetText(), L["Sources"])
    assertEqual(tabs.sources.count:GetText(), "24")
    assertEqual(tabs.usedIn.label:GetText(), L["Used in"])
    assertEqual(tabs.usedIn.count:GetText(), "5")
    tabs.usedIn:__fire("OnClick")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "a click on Used in opens it")
    rowFor(view, F.leather).select:__fire("OnClick")
    assertEqual(NS.TreeCard.Tab(view), "sources", "another reagent: Sources again")
    view:Rows()[1].select:__fire("OnClick")
    assertTrue(NS.TreeCard.Tab(view) == nil, "the recipe card has no tab")
    assertFalse(list:IsShown(), "and no list")
    c.done()
end)

test("reagent card: Sources rows show Source, Zone and Chance / Price under a SortHeaderBar header, 24 px high, striped, with a folding band per kind and its count", function()
    -- red under: a header the skin does not paint, rows of another height, a stripe on a band or on
    -- odd rows, a band that does not fold, a vendor's price missing from Chance / Price, a column titled Chance alone over a price (round 4), or a blank chance
    -- drawn as "0%"
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local headers, washes = {}, {}
    local sort, listRow = NS.Skin.SortHeaderBar, NS.Skin.ListRow
    NS.Skin.SortHeaderBar = function(bar, opts)
        headers[#headers + 1] = bar
        return sort(bar, opts)
    end
    NS.Skin.ListRow = function(row, state)
        washes[row] = state
        return listRow(row, state)
    end
    c.m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    local src = drops(3)
    src[3].chance = nil
    src[4] = { kind = "vendor", id = 990750, name = "Fixture Seller", price = 38 }
    local _, list = onBlade(c, src)
    local hit = false
    for _, h in ipairs(headers) do if h == list.header then hit = true end end
    assertTrue(hit, "SortHeaderBar painted the column header")
    local heads = {}
    for _, fs in ipairs(list.headTexts) do if fs:IsShown() then heads[#heads + 1] = fs:GetText() end end
    assertEqual(table.concat(heads, ","), table.concat({ L["Source"], L["Zone"], L["Chance / Price"] }, ","), "the columns")
    local band = bandRow(list, NS, L["Drops"])
    assertTrue(band ~= nil, "the Drops band:\n" .. table.concat(rowTexts(list, NS), "\n"))
    assertEqual(band.count, "3", "with its count")
    local second = NS.TreeCardList.Rows(list)[2].button
    assertEqual(select(5, second:GetPoint(1)), -NS.Constants.CARD_LIST.ROW_H, "24 px rows")
    assertEqual(NS.Constants.CARD_LIST.ROW_H, 24)
    local plain = plainRows(list, NS)
    for i, r in ipairs(plain) do
        local w = washes[r.button]
        assertEqual(type(w) == "table" and w.stripe == true, i % 2 == 0, "row " .. i .. ": a stripe on even rows only")
    end
    local bw = washes[band.button]
    assertFalse(type(bw) == "table" and bw.stripe == true, "no stripe on a band")
    local blank = plain[3]
    assertEqual(blank.cells[2], "", "a row with no chance leaves the column blank")
    local seller
    for _, r in ipairs(plain) do if r.text:find("Fixture Seller", 1, true) then seller = r end end
    assertEqual(seller.cells[2], "<coins 38>", "a vendor's price in the Chance / Price column")
    band.button:__fire("OnClick", "LeftButton")
    assertEqual(#plainRows(list, NS), 1, "the folded band hides its rows")
    bandRow(list, NS, L["Drops"]).button:__fire("OnClick", "LeftButton")
    assertEqual(#plainRows(list, NS), 4, "a second click shows them")
    c.done()
end)

test("reagent card: Used in rows show Recipe, Uses, Status and Can in the used-in tree's order (known first), Known in sem.good and Not learned in text.muted", function()
    -- red under: a sort of its own, Status in one color, a Can count for a recipe not learned, or a
    -- footer that does not count
    local c = setup({ unlearned = true })   -- the two learned below alone
    local NS, L = c.NS, c.NS.L
    c.learn(I.dagger, I.potion)
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(480, 900)
    rowFor(view, I.herb).select:__fire("OnClick")
    NS.TreeCard.SetTab(view, "usedIn")
    local list = view.cardList
    local want = {}
    for _, ch in ipairs(NS.TreeModel:Build({ itemID = I.herb, usedIn = true }).children) do want[#want + 1] = ch.name end
    local rows = plainRows(list, NS)
    assertEqual(table.concat(rowTexts(list, NS), "|"), table.concat(want, "|"), "the used-in tree's order")
    local heads = {}
    for _, fs in ipairs(list.headTexts) do if fs:IsShown() then heads[#heads + 1] = fs:GetText() end end
    assertEqual(table.concat(heads, ","), table.concat({ L["Recipe"], L["Uses"], L["Status"], L["Can"] }, ","))
    local known, unknown
    for _, r in ipairs(rows) do
        if r.cells[2] == L["Known"] then known = r elseif r.cells[2] == L["Not learned"] then unknown = r end
    end
    assertTrue(known ~= nil and unknown ~= nil, "both kinds of recipe")
    assertEqual(known.tokens[2], "sem.good", "Known in the good color")
    assertEqual(unknown.tokens[2], "text.muted", "Not learned muted")
    assertEqual(unknown.cells[3], L["-"], "no Can count for a recipe not learned")
    assertEqual(known.tokens[3], "text.heading", "Can in gold, the mockup's")
    local CL = NS.Constants.CARD_LIST
    assertEqual(list.headTexts[3]:GetWidth(), CL.STATUS - CL.PAD - CL.STATUS_INSET, "Status kept clear of Uses")
    assertEqual(known.button.cells[2]:GetWidth(), CL.STATUS - CL.PAD - CL.STATUS_INSET, "on its rows too")
    local m = NS.ReagentCard.UsedIn(I.herb)
    assertEqual(list.foot:GetText(), L["Used in %d recipes · %d known · click one to open it"]:format(m.count, m.known))
    assertEqual(m.known, 2, "two known")
    c.done()
end)

-- A GameTooltip that records its owner and lines, and the Ka0s line tooltip spied.
local function spyTips(c)
    local spy = { lines = {}, items = {} }
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local show = Tip.ShowLines
    Tip.ShowLines = function(el, title, lines, kind, opts)
        spy.lines[#spy.lines + 1] = { el = el, title = title, lines = lines }
        return show(el, title, lines, kind, opts)
    end
    local item = c.NS.Tooltip.ShowItem
    c.NS.Tooltip.ShowItem = function(el, id, extras, group)
        spy.items[#spy.items + 1] = { el = el, id = id, extras = extras and extras() or {} }
        return item(el, id, extras, group)
    end
    function spy.restore() Tip.ShowLines = show end
    return spy
end

local function leftOf(line) return type(line) == "table" and line.left or line end

test("reagent card: a source row's tooltip names the source, its type, level and zone, the chance or price, the nearest spot, then the hint; a click sets a waypoint where a spot is known and Shift-click links", function()
    -- red under: a tooltip without the creature's facts or the chance, a waypoint asked for a source
    -- with no spot, or a Shift-click that sets a waypoint
    local c = setup()
    local NS, L, P = c.NS, c.NS.L, c.P
    local spy = spyTips(c)
    local to, links = {}, {}
    NS.Waypoint.To = function(_, src) to[#to + 1] = src return true end
    NS.Waypoint.Pick = function(_, src)
        if src.id == 990701 then return { mapID = 990901, x = 0.52, y = 0.31 } end
        return nil
    end
    NS.Compat.MapName = function(id) return id == 990901 and "Fixture Vale" or nil end
    NS.ForeverDB.NPC = function(id)
        if id == 990701 then return { id = id, name = "Fixture Creature 1", subname = "Fixture Kind", minLevel = 15, maxLevel = 16 } end
    end
    NS.TreeNav.LinkItem = function(id) links[#links + 1] = id return true end
    local view, list = onBlade(c, drops(2))
    local rows = plainRows(list, NS)
    rows[1].button:__fire("OnEnter")
    local got = spy.lines[#spy.lines]
    assertTrue(got ~= nil and got.el == rows[1].button, "the Ka0s line tooltip on the row")
    assertEqual(got.title, "Fixture Creature 1", "the source's name")
    local texts = {}
    for _, l in ipairs(got.lines) do texts[#texts + 1] = leftOf(l) end
    local all = table.concat(texts, "\n")
    assertTrue(all:find(L["Level %d-%d"]:format(15, 16), 1, true) ~= nil, "its level:\n" .. all)
    assertTrue(all:find("Fixture Kind", 1, true) ~= nil and all:find("Fixture Vale", 1, true) ~= nil, "type and zone:\n" .. all)
    local item = view:SelectedNode().name
    assertTrue(all:find(L["%s: %s"]:format(L["Drops %s"]:format(item), NS.ReagentCard.Rate(0.99)), 1, true) ~= nil, "the chance:\n" .. all)
    assertTrue(all:find(L["Nearest: %d, %d (%s)"]:format(52, 31, "Fixture Vale"), 1, true) ~= nil, "the spot:\n" .. all)
    assertEqual(texts[#texts], L["Click: waypoint · Shift-click: link"], "then the hint")
    rows[1].button:__fire("OnLeave")
    rows[1].button:__fire("OnClick", "LeftButton")
    assertEqual(#to, 1, "a waypoint")
    assertTrue(to[1] == list.model.sources.bands[1].rows[1].src, "to that row's source")
    rows[2].button:__fire("OnEnter")
    local second = spy.lines[#spy.lines].lines
    assertEqual(leftOf(second[#second]), L["Shift-click: link"], "no spot: the link hint alone")
    rows[2].button:__fire("OnClick", "LeftButton")
    assertEqual(#to, 1, "no spot: no waypoint")
    P.shift = true
    rows[1].button:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(#to, 1, "Shift-click sets no waypoint")
    assertEqual(links[1], F.blade, "it links the reagent")
    spy.restore()
    c.done()
end)

test("reagent card: a Used in row's tooltip is the crafted item's game tooltip with the need line and a hint; a click opens that recipe in the tree, pinned; Shift-click links", function()
    -- red under: the reagent's tooltip on the recipe's row, no need line, a click that follows the
    -- selection again, or a Shift-click that opens the recipe
    local c = setup()
    local NS, L, P = c.NS, c.NS.L, c.P
    local spy = spyTips(c)
    local links = {}
    NS.TreeNav.LinkItem = function(id) links[#links + 1] = id return true end
    c.learn(I.dagger)
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(480, 900)
    rowFor(view, I.herb).select:__fire("OnClick")
    NS.TreeCard.SetTab(view, "usedIn")
    local list = view.cardList
    local row, entry
    for _, r in ipairs(plainRows(list, NS)) do
        if r.entry.recipeID == I.potion then row, entry = r, r.entry end
    end
    assertTrue(row ~= nil, "the potion's row")
    row.button:__fire("OnEnter")
    local got = spy.items[#spy.items]
    assertTrue(got ~= nil and got.el == row.button, "the game's item tooltip on the row")
    assertEqual(got.id, I.potionItem, "for the crafted item")
    local texts = {}
    for _, l in ipairs(got.extras) do texts[#texts + 1] = leftOf(l) end
    assertEqual(texts[1], L["Not learned"], "the status line")
    assertEqual(texts[2], L["Uses %s %s"]:format(entry.uses, view:SelectedNode().name), "the need line")
    assertEqual(texts[3], L["Click: open it in the tree · Shift-click: link"], "the hint")
    row.button:__fire("OnLeave")
    P.shift = true
    row.button:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(links[1], I.potionItem, "Shift-click links the crafted item")
    assertEqual(NS.RecipeTree.Current(), I.dagger, "and opens nothing")
    row.button:__fire("OnClick", "LeftButton")
    assertEqual(NS.RecipeTree.Current(), I.potion, "a click opens the recipe")
    assertFalse(NS.RecipeTree.IsFollowing(), "pinned")
    spy.restore()
    c.done()
end)

test("reagent card: 200 drops scroll inside the pane, the wheel stops at both ends, and only painted rows look up a zone", function()
    -- red under: every row painted (or looked up) whatever fits, a wheel that runs past either end,
    -- or a list drawn past the pane
    local c = setup()
    local NS = c.NS
    local calls, zoneOf = 0, NS.RecipeCard.ZoneOf
    NS.RecipeCard.ZoneOf = function(src)
        calls = calls + 1
        return zoneOf(src)
    end
    local view, list = onBlade(c, drops(200))
    calls = 0
    view:PaintDetail()
    local shown = #NS.TreeCardList.Rows(list)
    assertTrue(shown < 201, "the rows that fit, not all 201: " .. shown)
    assertTrue(calls <= shown, ("zone lookups %d for %d rows on screen"):format(calls, shown))
    for _ = 1, 400 do wheel(list, -1) end
    local max = NS.TreeCardList.Offset(view)
    assertEqual(max, 201 - shown, "the wheel stops at the end")
    wheel(list, -1)
    assertEqual(NS.TreeCardList.Offset(view), max, "and stays there")
    local texts = rowTexts(list, NS)
    assertTrue(texts[#texts]:find("Fixture Creature 200", 1, true) ~= nil, "the last row in view: " .. texts[#texts])
    for _ = 1, 400 do wheel(list, 1) end
    assertEqual(NS.TreeCardList.Offset(view), 0, "the wheel stops at the start")
    c.done()
end)

test("reagent card: a reagent with no sources reads one line in the list and its tab reads Sources 0; before ForeverDB loads it reads Source needs ForeverDB", function()
    -- red under: an empty list with no word, a tab that hides at 0, or "No source recorded" before
    -- ForeverDB could say
    local c = setup()
    local NS, L = c.NS, c.NS.L
    NS.RecipeFacts.MakersOf = function() return {} end
    local view, list = onBlade(c, {})
    local tabs = NS.TreeCardList.Tabs(list)
    assertEqual(tabs.sources.count:GetText(), "0", "Sources 0")
    assertTrue(tabs.sources:IsShown(), "the tab still shows")
    local rows = NS.TreeCardList.Rows(list)
    assertEqual(#rows, 1, "one line")
    assertEqual(rows[1].text, L["No source recorded"])
    NS.Classify.Sources = function() return nil end
    view:Refresh()
    rows = NS.TreeCardList.Rows(list)
    assertEqual(#rows, 1, "one line")
    assertEqual(rows[1].text, L["Source needs ForeverDB"])
    tabs.usedIn:__fire("OnClick")
    tabs.sources:__fire("OnClick")
    assertEqual(NS.TreeCard.Tab(view), "sources", "it still opens")
    c.done()
end)

test("reagent card: a rebuild keeps the tab and the scroll for the same reagent; folding and unfolding the pane keeps the tab", function()
    -- red under: a rebuild (bags, known recipes, ForeverDB) putting the card back on Sources or the
    -- list back at the top, or the fold dropping the tab
    local c = setup()
    local NS = c.NS
    local used = {}
    for i = 1, 40 do used[i] = { recipeID = 990800 + i, name = "Fixture Recipe " .. i, uses = 1, known = false } end
    NS.ReagentCard.UsedIn = function() return { rows = used, count = 40, known = 0 } end
    local view, list = onBlade(c, drops(3))
    NS.TreeCard.SetTab(view, "usedIn")
    for _ = 1, 3 do wheel(list, -1) end
    assertEqual(NS.TreeCardList.Offset(view), 3, "scrolled three rows")
    NS.bus:SendMessage(NS.MSG.BAGS_CHANGED)
    NS.bus:SendMessage(NS.MSG.KNOWN_CHANGED)
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "still Used in after the rebuilds")
    assertEqual(NS.TreeCardList.Offset(view), 3, "and still scrolled")
    NS.RecipeTree.Fold(true)
    NS.RecipeTree.Fold(false)
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "the fold keeps the tab")
    assertTrue(list:IsShown(), "the list back with the pane")
    c.done()
end)

test("reagent card: on Sources only the Used in count is read; its rows are built when the tab opens, not on each rebuild", function()
    -- red under: a full used-in tree (facts and craft counts per user) built on every card build and
    -- every bag or known-recipe rebuild while the Sources tab shows
    local c = setup()
    local NS = c.NS
    c.learn(I.dagger, I.potion)
    local builds, build = 0, NS.TreeModel.Build
    NS.TreeModel.Build = function(self, root, qty)
        if type(root) == "table" and root.usedIn then builds = builds + 1 end
        return build(self, root, qty)
    end
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(480, 900)
    rowFor(view, I.herb).select:__fire("OnClick")
    NS.bus:SendMessage(NS.MSG.BAGS_CHANGED)
    NS.bus:SendMessage(NS.MSG.KNOWN_CHANGED)
    assertEqual(builds, 0, "no used-in build while Sources shows")
    local list = view.cardList
    local want = NS.ReagentCard.UsedIn(I.herb)
    builds = 0
    assertEqual(NS.TreeCardList.Tabs(list).usedIn.count:GetText(), tostring(want.count), "the tab still counts its users")
    NS.TreeCard.SetTab(view, "usedIn")
    assertEqual(builds, 1, "the rows built once the tab opens")
    assertEqual(#plainRows(list, NS), want.count, "every user listed")
    assertEqual(list.foot:GetText(), NS.L["Used in %d recipes · %d known · click one to open it"]:format(want.count, want.known))
    c.done()
end)

test("reagent card: a repaint shows a row's tooltip only while the pointer is over it", function()
    -- red under: a pooled row keeping its hover flag through a scroll and putting a tooltip up for the
    -- row painted into it when the pointer is elsewhere
    local c = setup()
    local NS = c.NS
    local spy = spyTips(c)
    local view, list = onBlade(c, drops(40))
    local band = NS.TreeCardList.Rows(list)[1].button
    band:__fire("OnEnter")
    rawset(band, "IsMouseOver", function() return false end)
    local before = #spy.lines
    wheel(list, -1)
    assertEqual(#spy.lines, before, "no tooltip for the row scrolled under a pointer that left")
    assertFalse(band.hover == true, "the stale hover is cleared")
    rawset(band, "IsMouseOver", function() return true end)
    view:PaintDetail()
    assertEqual(#spy.lines, before + 1, "under the pointer, the repaint shows the row's tooltip")
    spy.restore()
    c.done()
end)

test("reagent card: the Sources footer offers a waypoint only when a row can set one, the link alone for crafted rows, and nothing under a message", function()
    -- red under: the waypoint hint under a list of crafted rows or under "No source recorded"
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local view, list = onBlade(c, drops(2))
    assertEqual(list.foot:GetText(), L["Click a source for a waypoint · Shift-click to link"], "rows with a place")
    NS.Classify.Sources = function() return {} end
    NS.RecipeFacts.MakersOf = function() return { I.dagger } end
    view:Refresh()
    assertEqual(list.foot:GetText(), L["Shift-click a source to link"], "crafted rows: the link alone")
    NS.RecipeFacts.MakersOf = function() return {} end
    view:Refresh()
    assertEqual(list.foot:GetText(), "", "a message alone: no hint")
    c.done()
end)

test("reagent card: the Chance / Price column fits a gold, silver and copper price, and the zone gives it the room", function()
    -- red under: a column 64 px wide, which cuts "1 g 25 s 30 c" (about 80 px) to an ellipsis
    local c = setup()
    local CL = c.NS.Constants.CARD_LIST
    assertTrue(CL.CHANCE_W - CL.PAD >= 80, "room for three coin groups: " .. (CL.CHANCE_W - CL.PAD))
    assertEqual(CL.ZONE_W + CL.CHANCE_W, 188, "taken from Zone, the row's fixed columns as wide as before")
    c.done()
end)

test("reagent card: without the library a tab marks its selection with an underline in an owner token", function()
    -- red under: the underline painted in a library token the fallback facade cannot resolve, so it
    -- never draws
    local c = setup()
    local NS = c.NS
    local tok = NS.SKIN_TOKENS["tc.tabLine"]
    assertTrue(tok ~= nil and tok.default ~= nil, "an owner token with a default the facade answers")
    assertEqual(tok.follow, "tab.onLine", "following the library's selected-tab line")
    NS.Skin.IsEnabled = function() return false end
    local _, list = onBlade(c, drops(2))
    local tab = NS.TreeCardList.Tabs(list).sources
    assertTrue(tab.underline ~= nil, "the fallback underline")
    local got, want = rawget(tab.underline, "__color"), { NS.SkinColor("tc.tabLine") }
    assertTrue(type(got) == "table" and got[1] == want[1] and got[2] == want[2] and got[3] == want[3], "colored in tc.tabLine")
    assertTrue(tab.underline:IsShown(), "under the selected tab")
    c.done()
end)

test("reagent card: the list has an always-shown scroll bar whose thumb follows the scroll and moves it", function()
    -- red under: no scroll bar on the Sources list (round 5d, the owner: "add a scrollbar (always
    -- show)"), one hidden while everything fits, a thumb that does not follow the wheel, or rows drawn
    -- under the bar
    local c = setup()
    local NS = c.NS
    local CL = NS.Constants.CARD_LIST
    local _, list = onBlade(c, drops(3))
    local sb = list.scroll
    assertTrue(sb ~= nil and sb:IsShown(), "shown with everything fitting")
    local th = NS.TreeCardList.Thumb(list)
    assertEqual(th.frac, 1, "the thumb fills the bar while everything fits")
    local _, _, _, x = list.body:GetPoint(2)
    assertEqual(x, -(CL.SCROLL_W + CL.SCROLL_GAP), "the rows stop short of the bar")
    local view
    view, list = onBlade(c, drops(60))
    th = NS.TreeCardList.Thumb(list)
    assertTrue(th.frac < 1, "a shorter thumb with more rows than fit")
    assertEqual(th.pos, 0, "at the top")
    wheel(list, -1)
    assertTrue(NS.TreeCardList.Thumb(list).pos > 0, "the thumb follows the wheel")
    NS.TreeCardList.ScrollTo(view, list, 1)
    assertEqual(NS.TreeCardList.Thumb(list).pos, 1, "a drag to the end scrolls to the last row")
    assertTrue(view.cardScroll > 0, "the list scrolled")
    NS.TreeCardList.ScrollTo(view, list, 0)
    assertEqual(view.cardScroll, 0, "and back to the top")
    c.done()
end)

test("reagent card: a scroll-bar drag that leaves the offset where it is repaints nothing", function()
    -- red under: TCL.ScrollTo's unconditional PaintDetail, run every frame of a held drag by the
    -- bar's OnUpdate even while the pointer rests (2026-12-08 TC-32)
    local c = setup()
    local NS = c.NS
    local view, list = onBlade(c, drops(60))
    local paint, paints = view.PaintDetail, 0
    view.PaintDetail = function(...) paints = paints + 1 return paint(...) end
    NS.TreeCardList.ScrollTo(view, list, 0.5)
    assertEqual(paints, 1, "a move repaints once")
    local at = view.cardScroll
    NS.TreeCardList.ScrollTo(view, list, 0.5)
    assertEqual(paints, 1, "the same fraction again: no repaint")
    assertEqual(view.cardScroll, at, "and the offset stays")
    NS.TreeCardList.ScrollTo(view, list, 1)
    assertEqual(paints, 2, "a new offset repaints")
    view.PaintDetail = paint
    c.done()
end)

test("reagent card: the Sources and Used in tabs explain themselves on hover", function()
    -- red under: a tab with no tooltip (round 5d, the owner: tooltips on the card's elements)
    local c = setup()
    local NS = c.NS
    local _, list = onBlade(c, drops(3))
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, {}
    Tip.ShowLines = function(owner, title) seen[owner] = title end
    local tabs = NS.TreeCardList.Tabs(list)
    tabs.sources:__fire("OnEnter")
    tabs.usedIn:__fire("OnEnter")
    assertEqual(seen[tabs.sources], NS.L["Sources"])
    assertEqual(seen[tabs.usedIn], NS.L["Used in"])
    Tip.ShowLines = real
    c.done()
end)
