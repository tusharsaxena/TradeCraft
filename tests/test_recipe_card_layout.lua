-- tests/test_recipe_card_layout.lua — the window redo's R2: the recipe card in ItemTree's layout
-- (its spec decision 5): the section heads and their gaps, the four-band skill bar and its labels, the
-- chance's band color, the gathered lines, the cost table with coins and the reagent card's sections.
--
-- The fixture is tests/card_env.lua's. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local K = dofile("tests/card_env.lua")
local rowFor, PRICED, TAILOR, MIXED, setup, stubSkill = K.rowFor, K.PRICED, K.TAILOR, K.MIXED, K.setup, K.stubSkill
local stubPrices, UNITS, T100, lines, has, entries = K.stubPrices, K.UNITS, K.T100, K.lines, K.has, K.entries
local entryOf, headTexts, hexOf, stubUse, buttonOf, topOf = K.entryOf, K.headTexts, K.hexOf, K.stubUse, K.buttonOf, K.topOf
local I, F = K.I, K.F

test("recipe card: section heads Skill, Skill-up chance, Use, Gathered, Cost in the heading token, 12 px apart", function()
    -- red under: a section head in body text, the sections run together (no gap), a head missing
    -- or out of order, or the title not a size up in gold
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    stubSkill(NS, T100, 110)
    stubPrices(NS, UNITS, 30)
    stubUse(m, "Restores fixture health.")
    NS.Classify:LoadSources()
    local roles, text = {}, NS.Skin.Text
    NS.Skin.Text = function(fs, role)
        roles[fs] = role
        return text(fs, role)
    end
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local es = NS.TreeCard.Entries(view)
    assertEqual(table.concat(headTexts(es), ","),
        table.concat({ L["Skill"], L["Skill-up chance"], L["Use"], L["Gathered"], L["Cost"] }, ","), "the five heads in order")
    assertEqual(NS.Constants.CARD.SECTION_GAP, 12)
    for _, e in ipairs(es) do
        if e.head then
            assertEqual(e.role, "heading", e.text .. ": the heading token")
            assertEqual(e.font, "head", e.text .. ": the heading font")
            assertEqual(e.gap, 12, e.text .. ": 12 px above it")
        end
    end
    assertEqual(es[1].text, "Fixture Mixed")
    assertEqual(es[1].font, "title", "the title a size up")
    assertEqual(es[1].role, "heading", "in gold")
    assertEqual(es[2].role, "muted", "the craft counts muted")
    -- painted: each head sits 12 px under the line above it, in the heading role
    for _, h in ipairs({ L["Use"], L["Gathered"], L["Cost"] }) do
        local b, prev = buttonOf(view, (entryOf(es, h)))
        assertTrue(b ~= nil and prev ~= nil, h .. ": painted")
        local gapPx = (topOf(prev) - (prev.entry.h or NS.Constants.TREE.LINE_H)) - topOf(b)
        assertEqual(gapPx, 12, h .. ": 12 px from the line above")
        assertEqual(roles[b.Text], "heading", h .. ": painted in heading")
    end
    c.done()
end)

test("recipe card: the bar has four segments sized by orange..yellow..green..gray, a marker at the skill, the four thresholds and You: N under it, no text inside", function()
    -- red under: one fill instead of four bands, a band sized by anything but its own range, the
    -- marker anywhere but the skill, a threshold or the You label drawn inside the bar, or a label
    -- missing
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    local t = { orange = 40, yellow = 70, green = 90, gray = 110 }
    stubSkill(NS, t, 66)
    local model = NS.RecipeCard.SkillBar(t, 66)
    assertEqual(model.lo, 40, "the bar starts at orange")
    assertTrue(model.hi > 110, "a gray tail past gray")
    NS.RecipeTree.ShowRecipe(PRICED)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    assertTrue(bar ~= nil and bar:IsShown(), "the bar shows")
    bar:__setGeom(300, NS.Constants.CARD.BAR_H)
    NS.TreeCardBar.Layout(bar)
    local span = model.hi - model.lo
    local want = { { 40, 70, "tc.diffOrange" }, { 70, 90, "tc.diffYellow" }, { 90, 110, "tc.diffGreen" },
                   { 110, model.hi, "tc.diffGray" } }
    for i, w in ipairs(want) do
        local seg = bar.segs[i]
        assertTrue(math.abs(seg:GetWidth() - (w[2] - w[1]) / span * 300) < 0.01, w[3] .. ": sized by its range")
        local _, _, _, x = seg:GetPoint(1)
        assertTrue(math.abs(x - (w[1] - 40) / span * 300) < 0.01, w[3] .. ": starts at its threshold")
        local r, g, b = NS.SkinColor(w[3])
        local got = m.__paint(seg).color
        assertTrue(got[1] == r and got[2] == g and got[3] == b, w[3] .. ": in its token")
    end
    local _, _, _, mx = bar.marker:GetPoint(1)
    assertTrue(math.abs(mx - 26 / span * 300) < 0.01, "the marker at the skill")
    local texts_ = {}
    for i, fs in ipairs(bar.ticks) do
        texts_[i] = fs:GetText()
        local _, rel, relPoint, _, y = fs:GetPoint(1)
        assertTrue(rel == bar and relPoint:find("^BOTTOM") and y < 0, "threshold " .. i .. " under the bar")
    end
    assertEqual(table.concat(texts_, ","), "40,70,90,110", "the four thresholds")
    assertEqual(bar.you:GetText(), L["You: %d"]:format(66), "You: N")
    local _, rel, relPoint, yx, yy = bar.you:GetPoint(1)
    assertTrue(rel == bar and relPoint:find("^BOTTOM") and yy < 0, "You: N under the bar")
    assertTrue(math.abs(yx - 26 / span * 300) < 0.01, "under the marker")
    for _, r in ipairs({ bar:GetRegions() }) do
        if r:GetObjectType() == "FontString" then
            local _, rr, rp, _, y = r:GetPoint(1)
            assertTrue(rr == bar and rp:find("^BOTTOM") and y < 0, "no text inside the bar: " .. tostring(r:GetText()))
        end
    end
    c.done()
end)

test("recipe card: Skill range starts at N", function()
    -- red under: no range line, or one that names anything but the orange threshold
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubSkill(NS, { orange = 40, yellow = 70, green = 90, gray = 110 }, 66)
    NS.RecipeTree.ShowRecipe(PRICED)
    local es = entries(NS)
    local _, at = entryOf(es, L["Skill"])
    assertTrue(at ~= nil, "the Skill section")
    assertEqual(es[at + 1].text, L["Skill range starts at %d"]:format(40), "the range line under the head")
    assertEqual(es[at + 1].role, "muted", "muted")
    assertTrue(es[at + 2].bar ~= nil, "the bar under it")
    c.done()
end)

test("recipe card: the chance takes the band color (100% orange, then yellow, green, gray at 0%)", function()
    -- red under: the chance in one color whatever the band, or a band boundary on the wrong side
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RC = NS.RecipeCard
    assertEqual(RC.BandOf(90, T100), "orange")
    assertEqual(RC.BandOf(100, T100), "yellow", "yellow from yellow")
    assertEqual(RC.BandOf(125, T100), "green", "green from green")
    assertEqual(RC.BandOf(150, T100), "gray", "gray from gray")
    assertEqual(RC.BandOf(200, T100), "gray")
    local roles, text = {}, NS.Skin.Text
    NS.Skin.Text = function(fs, role)
        roles[fs] = role
        return text(fs, role)
    end
    for _, case in ipairs({ { 90, "100%", "tc.diffOrange" }, { 110, "80%", "tc.diffYellow" },
                            { 130, "40%", "tc.diffGreen" } }) do
        stubSkill(NS, T100, case[1])
        NS.RecipeTree.ShowRecipe(PRICED)
        local view = NS.RecipeTree.View()
        view:Refresh()
        local e = entryOf(entries(NS), L["Skill-up chance"])
        assertEqual(e.right, case[2], case[1] .. ": the value at the right")
        assertEqual(e.rightRole, case[3], case[1] .. ": in its band's token")
        local b = buttonOf(view, e)
        local painted
        for fs, role in pairs(roles) do
            if fs:GetParent() == b and fs:IsShown() and fs:GetText() == case[2] then painted = role end
        end
        assertEqual(painted, case[3], case[1] .. ": painted in it")
    end
    stubSkill(NS, T100, 150)
    NS.RecipeTree.View():Refresh()
    local e = entryOf(entries(NS), L["Skill-up chance"])
    assertEqual(e.right, "0%", "gray: 0%")
    assertEqual(e.rightRole, "tc.diffGray", "in gray")
    c.done()
end)

test("recipe card: a gathered line names where the herb comes from, never the item twice", function()
    -- red under: v0.2.0's "Mageroyal: Mageroyal" (the herb node's name is the herb's), no node kind,
    -- no skill, or no zone
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RC = NS.RecipeCard
    NS.Classify.Primary = function(_, id) if id == I.herb then return "gathered", "herb" end return "vendor" end
    NS.Classify.Sources = function(_, id)
        if id == I.herb then return { { kind = "object", id = 990801, name = "Fixture herb", chance = 1 } } end
        return {}
    end
    NS.Recipes.GatherNode = function(name) if name == "Fixture herb" then return { prof = "herbalism", skill = 50 } end end
    NS.Waypoint.Pick = function(_, src) if src.id == 990801 then return { mapID = 990901 } end end
    NS.Compat.MapName = function(id) return id == 990901 and "Fixture Vale" or nil end
    local where = RC.Gathered(I.herb)
    assertEqual(where, L["%s · %s"]:format(L["%s · %s"]:format(L["Herb node"], L["%s %d"]:format(L["Herbalism"], 50)),
        "Fixture Vale"), "the node kind, its skill and the nearest zone")
    assertFalse(has(where, "Fixture herb"), "never the item's own name")
    NS.RecipeTree.ShowRecipe(TAILOR)
    local e = entryOf(entries(NS), "Fixture herb")
    assertTrue(e ~= nil, "the reagent's line:\n" .. lines(NS))
    assertEqual(e.right, where, "where it comes from at the right")
    local line = e.text .. " " .. e.right
    local _, n = line:gsub("Fixture herb", "")
    assertEqual(n, 1, "the item named once: " .. line)
    -- no gathering row: the subtype alone; no GatherNode answer: no skill
    NS.Recipes.GatherNode = function() return nil end
    NS.Waypoint.Pick = function() return nil end
    assertEqual(RC.Gathered(I.herb), L["Herb node"], "the kind alone")
    c.done()
end)

test("recipe card: the cost table right-aligns prices with coins, the source small and muted, and Reagents, Vendor sell price and Auction price in gold, a loss in sem.danger", function()
    -- red under: a price inline with the name (not right-aligned), the plain "1g 2s 3c" while the
    -- client draws coins, the price source in body text, a total in body, or a loss not in danger
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    local Card = NS.TreeCard
    assertEqual(Card.Coins(74), NS.Format.Money(74), "no coin API: the plain money text")
    m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    assertEqual(Card.Coins(74), "<coins 74>", "the game's coin icons")
    assertEqual(Card.Coins(-28), L["-%s"]:format("<coins 28>"), "a loss carries its sign")
    stubPrices(NS, UNITS, 30, 45)
    stubSkill(NS, T100, 125)
    NS.RecipeTree.ShowRecipe(PRICED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local es = NS.TreeCard.Entries(view)
    local ore = entryOf(es, L["%s ×%d"]:format(NS.Compat.ItemName(I.ore), 2))
    assertTrue(ore ~= nil, "the reagent reads name ×n:\n" .. lines(NS))
    assertEqual(ore.right, "<coins 24>", "its price at the right")
    assertEqual(ore.note, L["vendor"], "its source")
    local b = buttonOf(view, ore)
    local right, note
    for _, fs in ipairs({ b:GetRegions() }) do
        if fs:GetObjectType() == "FontString" and fs:IsShown() then
            if fs:GetText() == "<coins 24>" then right = fs elseif fs:GetText() == L["vendor"] then note = fs end
        end
    end
    assertTrue(right ~= nil and note ~= nil, "both painted")
    local p, rel, rp = right:GetPoint(1)
    assertTrue(p == "RIGHT" and rel == b and rp == "RIGHT", "the price right-aligned")
    assertEqual(right:GetJustifyH(), "RIGHT")
    assertEqual(rawget(note, "__template"), "GameFontHighlightSmall", "the source small")
    local _, nrel = note:GetPoint(1)
    assertTrue(nrel == right, "the source just before the price")
    -- Review Focus 2: the name is bounded by the source, so a long one truncates
    local _, lrel, lrp = b.Text:GetPoint(2)
    assertTrue(lrel == note and lrp == "LEFT", "the name runs up to the source")
    for _, name in ipairs({ L["Reagents"], L["Vendor sell price"], L["Auction price"] }) do
        local e = entryOf(es, name)
        assertTrue(e ~= nil, name .. ": a line")
        assertEqual(e.role, "heading", name .. ": in gold")
    end
    assertEqual(entryOf(es, L["Reagents"]).right, "<coins 74>", "the total")
    local sell = entryOf(es, L["Vendor sell price"]).right
    assertTrue(has(sell, "<coins 60>"), "the sell value: " .. sell)
    assertTrue(has(sell, hexOf(NS, "sem.danger") .. L["-%s"]:format("<coins 28>")), "the loss per skill-up in danger: " .. sell)
    assertTrue(has(lines(NS), L["profit per skill-up"]), "the caption")
    c.done()
end)

test("reagent card: the same section style", function()
    -- red under: the reagent card still a flat list (no title, no gold heads, no gaps), or its price
    -- not right-aligned
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.learn(I.dagger)
    NS.Classify:LoadSources()
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    rowFor(view, F.blade).select:__fire("OnClick")
    local es = NS.TreeCard.Entries(view)
    assertEqual(es[1].font, "title", "the name a size up")
    assertEqual(es[1].role, "heading", "in gold")
    assertEqual(table.concat(headTexts(es), ","), table.concat({ L["Sources"], L["Price"], L["Recipes"] }, ","), "its heads")
    for _, e in ipairs(es) do
        if e.head then
            assertEqual(e.role, "heading", e.text .. ": the heading token")
            assertEqual(e.gap, 12, e.text .. ": 12 px above it")
        end
    end
    local price = entryOf(es, L["Price"])
    local card = NS.RecipeCard.Reagent(view:SelectedNode())
    assertEqual(price.right, NS.TreeCard.Coins(card.unit), "the price at the right")
    assertEqual(price.note, L["vendor"], "its source")
    c.done()
end)
