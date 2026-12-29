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

test("recipe card: section heads Skill, Skill-up chance, Use, Gathered, Cost are header bands in the heading token, 8 px apart", function()
    -- red under: a section head in body text or with no band (round 4: the card list's header pattern),
    -- the sections run together (no gap), a head missing or out of order, or the title not a size up in gold
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    stubSkill(NS, T100, 110)
    stubPrices(NS, UNITS, 30)
    stubUse(m, "Restores fixture health.")
    NS.ForeverDB.Available()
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
        table.concat({ L["Skill"], L["Skill-up chance"], L["Gathered"], L["Cost"], L["Profit / Loss"] }, ","),
        "the five heads in order (round 5b: Profit / Loss; round 5c: no Use)")
    local CARD = NS.Constants.CARD
    assertEqual(CARD.SECTION_GAP, 8)
    for _, e in ipairs(es) do
        if e.head then
            assertEqual(e.role, "heading", e.text .. ": the heading token")
            assertEqual(e.font, "head", e.text .. ": the heading font")
            assertEqual(e.gap, 8, e.text .. ": 8 px above it")
            assertTrue(e.band == true and e.h == CARD.BAND_H, e.text .. ": a header band C.CARD.BAND_H high")
        end
        assertEqual(e.pad, CARD.PAD, (e.text or "") .. ": C.CARD.PAD px clear at both ends")
    end
    -- round 3 R1: the title and the craft counts are the icon header's, the list opens on Skill
    local head = NS.TreeCard.HeadLines(view)
    assertEqual(head[1], "Fixture Mixed")
    assertEqual(roles[NS.TreeCard.Head(view).title], "heading", "the title in gold")
    assertEqual(roles[NS.TreeCard.Head(view).sub[1]], "muted", "the craft counts muted")
    assertEqual(es[1].text, L["Skill"], "the line list opens on the first section")
    -- painted: each head sits 8 px under the line above it, in the heading role, on its band fill
    for _, h in ipairs({ L["Gathered"], L["Cost"], L["Profit / Loss"] }) do
        local b, prev = buttonOf(view, (entryOf(es, h)))
        assertTrue(b ~= nil and prev ~= nil, h .. ": painted")
        local gapPx = (topOf(prev) - (prev.entry.h or NS.Constants.TREE.LINE_H)) - topOf(b)
        assertEqual(gapPx, 8, h .. ": 8 px from the line above")
        assertEqual(roles[b.Text], "heading", h .. ": painted in heading")
        assertTrue(b.bandBg:IsShown(), h .. ": its band fill shows")
        assertTrue(rawget(b.bandBg, "__color") ~= nil, h .. ": painted in tc.headerBg")
    end
    c.done()
end)

test("recipe card: a section's rows stripe every other row as the card list's, the first plain; the bar takes none", function()
    -- red under: the card's rows unstriped (round 4, the owner: "the same header and alternating row
    -- pattern" as the Sources list), a stripe that runs on across sections, or a striped skill bar line
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    stubSkill(NS, T100, 110)
    stubPrices(NS, UNITS, 30)
    stubUse(m, "Restores fixture health.")
    NS.ForeverDB.Available()
    local rows = {}
    local listRow = NS.Skin.ListRow
    NS.Skin.ListRow = function(b, state, ...)
        rows[b] = state
        return listRow(b, state, ...)
    end
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local es = NS.TreeCard.Entries(view)
    local n
    for _, e in ipairs(es) do
        if e.head then n = 0 end
        if e.row then
            n = n + 1
            assertEqual(e.stripe, n % 2 == 0, e.text .. ": striped by its place in the section")
            assertEqual(e.h, NS.Constants.CARD.ROW_H, e.text .. ": a row's height")
        elseif not e.head then
            assertFalse(e.stripe == true, (e.text or "") .. ": no stripe off a section row")
        end
    end
    local cost = entryOf(es, L["Cost"])
    assertTrue(cost ~= nil, "the Cost section")
    local striped = 0
    for _, b in ipairs(view:LineButtons()) do
        if b.entry and b.entry.stripe then
            striped = striped + 1
            assertTrue(type(rows[b]) == "table" and rows[b].stripe == true, (b.entry.text or "") .. ": ListRow paints the stripe")
        end
    end
    assertTrue(striped > 0, "some row is striped")
    NS.Skin.ListRow = listRow
    c.done()
end)

-- the four segments' widths, starts and tokens on a 300 px bar
local function assertSegments(NS, m, bar, model)
    local span = model.hi - model.lo
    local want = { { 40, 70, "tc.diffOrange" }, { 70, 90, "tc.diffYellow" }, { 90, 110, "tc.diffGreen" },
                   { 110, model.hi, "tc.diffGray" } }
    for i, w in ipairs(want) do
        local seg = bar.segs[i]
        local gap = i > 1 and 1 or 0   -- round 3 R1: 1 px of the backing between two segments
        -- within a pixel: round 3 R1 rounds every edge to a whole pixel
        assertTrue(math.abs(seg:GetWidth() - ((w[2] - w[1]) / span * 300 - gap)) < 1, w[3] .. ": sized by its range")
        local _, _, _, x = seg:GetPoint(1)
        assertTrue(math.abs(x - ((w[1] - 40) / span * 300 + gap)) <= 0.5, w[3] .. ": starts at its threshold (rounded)")
        local r, g, b = NS.SkinColor(w[3])
        local got = m.__paint(seg).color
        assertTrue(got[1] == r and got[2] == g and got[3] == b, w[3] .. ": in its token")
    end
end

-- every font string on the bar sits under it, never inside
local function assertNoTextInside(bar)
    for _, r in ipairs({ bar:GetRegions() }) do
        if r:GetObjectType() == "FontString" then
            local _, rr, rp, _, y = r:GetPoint(1)
            assertTrue(rr == bar and rp:find("^BOTTOM") and y < 0, "no text inside the bar: " .. tostring(r:GetText()))
        end
    end
end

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
    assertSegments(NS, m, bar, model)
    local _, _, _, mx = bar.marker:GetPoint(1)
    assertTrue(math.abs(mx - 26 / span * 300) <= 1, "the marker at the skill (on whole pixels)")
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
    assertNoTextInside(bar)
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
    RC.ForgetZones()   -- the zone is kept until the player changes zone
    assertEqual(RC.Gathered(I.herb), L["Herb node"], "the kind alone")
    c.done()
end)

test("recipe card: a node's skill is ForeverDB's by the object's id, and one nobody knows is left out, never 0 (LibKa0s#176)", function()
    -- red under: GatherNode asked with the name alone, or a nil skill formatted
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local live, name = {}, "Invented Sprout"
    c.m.ForeverDBAPI = { GetGatherNode = function(id) return live[id] end }
    NS.Classify.Primary = function(_, id) if id == I.herb then return "gathered", "herb" end return "vendor" end
    NS.Classify.Sources = function(_, id)
        if id == I.herb then return { { kind = "object", id = 990801, name = name, chance = 1 } } end
        return {}
    end
    NS.Waypoint.Pick = function() return nil end
    local function skill(n) return L["%s · %s"]:format(L["Herb node"], L["%s %d"]:format(L["Herbalism"], n)) end
    assertEqual(NS.RecipeCard.Gathered(I.herb), L["Herb node"], "neither source knows it: the kind alone")
    live[990801] = { kind = "h", skill = 45 }
    assertEqual(NS.RecipeCard.Gathered(I.herb), skill(45), "a name the curated list lacks")
    live[990801] = { kind = "h" }
    assertEqual(NS.RecipeCard.Gathered(I.herb), L["Herb node"], "no known skill: the kind alone")
    live[990801] = { kind = "h", skill = 0 }
    assertEqual(NS.RecipeCard.Gathered(I.herb), L["Herb node"], "0 is no skill")
    -- the kit's curated Fixture Bloom (Herbalism 1)
    name = "Fixture Bloom"
    live[990801] = { kind = "h" }
    assertEqual(NS.RecipeCard.Gathered(I.herb), skill(1), "the list lends its skill by name")
    live[990801] = { kind = "h", skill = 45 }
    assertEqual(NS.RecipeCard.Gathered(I.herb), skill(45), "ForeverDB's comes first")
    c.done()
end)

test("recipe card: the cost table right-aligns prices with coins, the source small and muted, and Total and the profits in gold, a loss in sem.danger", function()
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
    for _, name in ipairs({ L["Total"], L["Vendor profit"], L["Auction profit"] }) do
        local e = entryOf(es, name)
        assertTrue(e ~= nil, name .. ": a line")
        assertEqual(e.role, "heading", name .. ": in gold")
    end
    assertEqual(entryOf(es, L["Total"]).right, "<coins 74>", "the total")
    assertEqual(entryOf(es, L["Vendor sell price"]).right, "<coins 60>", "the sell value alone (round 5b)")
    local loss = entryOf(es, L["Vendor profit"]).right
    assertTrue(has(loss, hexOf(NS, "sem.danger") .. L["-%s"]:format("<coins 14>")), "the loss per craft in danger: " .. loss)
    c.done()
end)

test("reagent card: the icon header, then the Sources and Used in tabs, with no line sections", function()
    -- red under: the old Sources, Price and Recipes line sections still drawn under the header, or the
    -- list not starting under it (round 3 R3)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    c.learn(I.dagger)
    NS.ForeverDB.Available()
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    rowFor(view, F.blade).select:__fire("OnClick")
    assertEqual(NS.TreeCard.HeadLines(view)[1], view:SelectedNode().name, "the name heads the card (round 3 R1)")
    assertEqual(#headTexts(NS.TreeCard.Entries(view)), 0, "no line sections")
    assertEqual(#view:LineButtons(), 0, "no line buttons")
    local list = view.cardList
    assertTrue(list:IsShown(), "the list")
    local p = { list:GetPoint(1) }
    assertTrue(p[2] == view.srcPane and p[5] == -NS.TreeCard.HeadInset(view), "under the header")
    local tabs = NS.TreeCardList.Tabs(list)
    assertEqual(tabs.sources.label:GetText() .. "," .. tabs.usedIn.label:GetText(), L["Sources"] .. "," .. L["Used in"])
    c.done()
end)

-- ── the R2 review fixes ─────────────────────────────────────────────────────────────────────

-- Measured text for the kit (which measures every string as 0): 7 px a character.
local function measure(fs)
    rawset(fs, "GetUnboundedStringWidth", function(self) return #(self:GetText() or "") * 7 end)
    rawset(fs, "GetStringWidth", function(self) return #(self:GetText() or "") * 7 end)
end

-- The shown tick labels' spans { left, right, text } on a laid-out bar.
local function tickSpans(bar)
    local out = {}
    for _, fs in ipairs(bar.ticks) do
        if fs:IsShown() then
            local _, _, _, x = fs:GetPoint(1)
            out[#out + 1] = { x, x + fs:GetUnboundedStringWidth(), fs:GetText() }
        end
    end
    return out
end

local function overlapping(spans)
    for i = 1, #spans do
        for j = i + 1, #spans do
            if spans[i][1] < spans[j][2] and spans[j][1] < spans[i][2] then return spans[i][3], spans[j][3] end
        end
    end
    return nil
end

test("recipe card: a real-shaped record (min 1, yellow 275, green 295, gray 315) opens the bar near yellow, its numbers never overlap and no range line reads 1", function()
    -- red under: LibKa0s-Recipes' min (MinSkillLineRank, 1 for nearly every recipe) taken as the
    -- orange threshold, so the orange band fills the bar and the other numbers pile up at its right
    -- end over each other, and the card reads "Skill range starts at 1"
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local t = { orange = 1, yellow = 275, green = 295, gray = 315, source = "recipes" }
    local model = NS.RecipeCard.SkillBar(t, 280)
    assertTrue(model.open, "an orange of 1 is no learn rank: the orange band is open-ended")
    assertEqual(model.lo, 235, "the scale starts yellow - (gray - yellow) below yellow")
    stubSkill(NS, t, 280)
    NS.RecipeTree.ShowRecipe(PRICED)
    assertFalse(has(lines(NS), (L["Skill range starts at %d"]:match("^(.-)%%"))), "no range line:\n" .. lines(NS))
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    for _, fs in ipairs(bar.ticks) do measure(fs) end
    bar:__setGeom(360, NS.Constants.CARD.BAR_H)
    NS.TreeCardBar.Layout(bar)
    local spans = tickSpans(bar)
    assertEqual(#spans, 4, "four numbers on a 360 px bar")
    assertEqual(spans[1][3], L["<%d"]:format(235), "the first number reads open-ended")
    assertTrue(overlapping(spans) == nil, "no two numbers overlap")
    -- squeezed thresholds: the gray number and the first stay, a middle one that would collide hides
    NS.TreeCardBar.Set(bar, NS.RecipeCard.SkillBar({ orange = 40, yellow = 40, green = 42, gray = 110 }, 41))
    spans = tickSpans(bar)
    assertTrue(overlapping(spans) == nil, "no overlap when two thresholds are equal")
    assertEqual(bar.ticks[4]:IsShown(), true, "the gray number kept")
    assertEqual(bar.ticks[1]:IsShown(), true, "the first number kept")
    assertTrue(not (bar.ticks[2]:IsShown() and bar.ticks[3]:IsShown()), "a colliding middle number hides")
    -- a real orange (the mockup's 40/70/90/110) keeps its range line and a plain first number
    stubSkill(NS, { orange = 40, yellow = 70, green = 90, gray = 110 }, 66)
    NS.RecipeTree.View():Refresh()
    assertTrue(has(lines(NS), L["Skill range starts at %d"]:format(40)), "the range line for a real orange")
    assertEqual(bar.ticks[1]:GetText(), "40")
    c.done()
end)

test("recipe card: a tick number measured secret (the bar on a recipe tip, inside a tooltip) lays out by its character count, with no error", function()
    -- red under: TreeCardBar's textW compared the client's width with <= 0, and a string drawn inside
    -- a tooltip measures secret while execution is tainted ("attempt to compare local 'w' (a secret
    -- number value)", TreeCardBar.lua:170, 2026-12-11)
    local c = setup()
    local restore = T.installSecretValue(c.m)
    local NS = c.NS
    local t = { orange = 40, yellow = 70, green = 90, gray = 110 }
    stubSkill(NS, t, 66)
    NS.RecipeTree.ShowRecipe(PRICED)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    for _, fs in ipairs(bar.ticks) do
        rawset(fs, "GetUnboundedStringWidth", function() return T.secret(21) end)
        rawset(fs, "GetStringWidth", function() return T.secret(21) end)
    end
    bar:__setGeom(360, NS.Constants.CARD.BAR_H)
    local ok, err = pcall(NS.TreeCardBar.Layout, bar)
    restore()
    assertTrue(ok, "no error on a secret width: " .. tostring(err))
    local shown = 0
    for _, fs in ipairs(bar.ticks) do if fs:IsShown() then shown = shown + 1 end end
    assertEqual(shown, 4, "all four numbers placed by their character count")
    assertEqual(NS.Compat.TextWidth(bar.ticks[1]), nil, "a secret width reads as no measure")
    c.done()
end)

test("recipe card: thresholds out of order draw no bar and the bar's scale is never empty", function()
    -- red under: the client's thresholds trusted as given, so gray below orange makes the scale's
    -- span 0 and the layout divides by it (NaN offsets to SetPoint)
    local c = setup()
    local NS = c.NS
    local RC = NS.RecipeCard
    assertTrue(RC.SkillBar({ orange = 120, yellow = 100, green = 125, gray = 150 }, 110) == nil, "orange past yellow")
    assertTrue(RC.SkillBar({ orange = 100, yellow = 100, green = 100, gray = 99 }, 110) == nil, "gray under green")
    assertTrue(RC.SkillBar({ orange = 100, yellow = "x", green = 100, gray = 99 }, 110) == nil, "a non-number")
    local m = RC.SkillBar({ orange = 100, yellow = 100, green = 100, gray = 100 }, 100)
    assertTrue(m ~= nil and m.hi > m.lo, "four equal thresholds still span a scale")
    stubSkill(NS, { orange = 100, yellow = 100, green = 100, gray = 99 }, 110)
    NS.RecipeTree.ShowRecipe(PRICED)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    assertTrue(bar == nil or not bar:IsShown(), "no bar")
    assertTrue(entryOf(entries(NS), NS.L["Skill"]) == nil, "no Skill section")
    c.done()
end)

test("recipe card: the bar's edge keeps its token's alpha", function()
    -- red under: every bar texture painted fully opaque whatever the skin's border alpha
    local c = setup()
    local NS, m = c.NS, c.m
    local skinColor = NS.SkinColor
    NS.SkinColor = function(token)
        if token == "tc.barEdge" then return 0.1, 0.2, 0.3, 0.5 end
        return skinColor(token)
    end
    stubSkill(NS, { orange = 40, yellow = 70, green = 90, gray = 110 }, 66)
    NS.RecipeTree.ShowRecipe(PRICED)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    assertEqual(m.__paint(bar.edge).color[4], 0.5, "the edge's alpha")
    c.done()
end)

test("recipe card: a long right-hand value is cut before the name is lost, and a gathered line's where is small and muted", function()
    -- red under: the right-hand string with no width bound, so a long gathered "where" runs past the
    -- pane's left edge and the name, bounded by it, gets no room at all (Review Focus 2)
    local c = setup()
    local NS = c.NS
    local long = ("Herb node · Herbalism 285 · Western Plaguelands, the far side "):rep(2)
    NS.RecipeCard.Gathered = function(id) if id == I.herb then return long, nil end end
    stubSkill(NS, T100, 110)
    NS.RecipeTree.ShowRecipe(TAILOR)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local e = entryOf(entries(NS), NS.Compat.ItemName(I.herb))
    assertTrue(e ~= nil and e.right == long, "the gathered line:\n" .. lines(NS))
    assertEqual(e.rightRole, "muted", "where in muted")
    assertEqual(e.rightFont, "small", "where in the small font, as the mockup's second column")
    local b = buttonOf(view, e)
    for _, fs in ipairs({ b:GetRegions() }) do if fs:GetObjectType() == "FontString" then measure(fs) end end
    view:PaintDetail()
    b = buttonOf(view, e)
    local right
    for _, fs in ipairs({ b:GetRegions() }) do
        if fs:GetObjectType() == "FontString" and fs:IsShown() and fs:GetText() == long then right = fs end
    end
    assertTrue(right ~= nil, "the where painted")
    local room = 390 - NS.Constants.TREE.NAME_MIN_W
    assertTrue(right:GetWidth() > 0 and right:GetWidth() <= room,
        "the where is cut to leave the name its room: " .. tostring(right:GetWidth()))
    c.done()
end)

test("recipe card: a gathered reagent found only far away names no zone, and the zone is looked up once per zone change", function()
    -- red under: Waypoint:Pick's far fallback (the first spot on the lowest map id) printed as the
    -- nearest zone, or the spot scan run again on every card build
    local c = setup()
    local NS, m = c.NS, c.m
    local RC = NS.RecipeCard
    NS.Classify.Primary = function(_, id) if id == I.herb then return "gathered", "herb" end return "vendor" end
    NS.Classify.Sources = function(_, id)
        if id == I.herb then return { { kind = "object", id = 990801, name = "Fixture herb", chance = 1 } } end
        return {}
    end
    NS.Recipes.GatherNode = function() return nil end
    local picks, far = 0, true
    NS.Waypoint.Pick = function()
        picks = picks + 1
        return { mapID = 990901, far = far }
    end
    NS.Compat.MapName = function(id) return id == 990901 and "Fixture Vale" or nil end
    RC.ForgetZones()
    assertEqual(RC.Gathered(I.herb), NS.L["Herb node"], "no zone for a far spot")
    far = false
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    assertTrue(has(RC.Gathered(I.herb), "Fixture Vale"), "the zone once a spot is near")
    local before = picks
    RC.Gathered(I.herb)
    RC.Gathered(I.herb)
    assertEqual(picks, before, "no new spot scan while the zone holds")
    m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    RC.Gathered(I.herb)
    assertEqual(picks, before + 1, "a zone change looks again")
    c.done()
end)

test("recipe card: a single reagent reads its name alone, the auction source reads AH, the chance goes through locales and every missing price is muted", function()
    -- red under: "Peacebloom ×1", the source read as "auction", a raw "%d%%" format, or the vendor
    -- sell "no price" in body text while every other missing price is muted
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubPrices(NS, UNITS, nil, nil)
    NS.Prices.Sell = function() return nil end
    stubSkill(NS, T100, 110)
    NS.RecipeTree.ShowRecipe(PRICED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local es = entries(NS)
    local vial = entryOf(es, NS.Compat.ItemName(I.vial))
    assertTrue(vial ~= nil, "one vial reads its name alone:\n" .. lines(NS))
    assertEqual(vial.note, L["AH"], "the auction source, AH (R8-TC1)")
    local tipText = {}
    for _, l in ipairs(vial.tip.lines) do tipText[#tipText + 1] = type(l) == "table" and (l.left .. "=" .. l.right) or l end
    tipText = table.concat(tipText, "\n")
    assertTrue(tipText:find(L["Price from"] .. "=" .. L["AH"], 1, true) ~= nil, "Price from: AH")
    assertTrue(tipText:find(L["The AH price is Auctionator's last scan of the auction house."], 1, true) ~= nil,
        "the tooltip says the AH price is Auctionator's:\n" .. tipText)
    assertTrue(entryOf(es, L["%s ×%d"]:format(NS.Compat.ItemName(I.ore), 2)) ~= nil, "two ore keep ×2")
    local sell = entryOf(es, L["Vendor sell price"])
    assertEqual(sell.right, L["no price"])
    assertEqual(sell.rightRole, "muted", "no price muted")
    assertEqual(entryOf(es, L["Skill-up chance"]).right, L["%d%%"]:format(80), "the chance through its key")
    c.done()
end)

-- ── round 3 R1: the ItemTree skill bar and the icon header ──────────────────────────────────

-- `t`'s r, g, b, a against `token`'s (an opaque token answers no alpha: 1).
local function sameColor(NS, got, token)
    local r, g, b, a = NS.SkinColor(token)
    if not (got and r) then return false end
    local function near(x, y) return math.abs((x or 1) - (y or 1)) < 1e-6 end
    return near(got[1] or got.r, r) and near(got[2] or got.g, g) and near(got[3] or got.b, b)
        and near(got[4] or got.a, a or 1)
end

-- A laid-out 300 px bar for the mockup's thresholds (40/70/90/110, skill 66) on the priced recipe.
local function laidBar(c)
    local NS = c.NS
    stubSkill(NS, { orange = 40, yellow = 70, green = 90, gray = 110 }, 66)
    NS.RecipeTree.ShowRecipe(PRICED)
    local bar = NS.TreeCard.Bar(NS.RecipeTree.View())
    assertTrue(bar ~= nil and bar:IsShown(), "the bar shows")
    bar:__setGeom(300, NS.Constants.CARD.BAR_H)
    NS.TreeCardBar.Layout(bar)
    return bar
end

test("recipe card: the skill bar has an outer edge in tc.barOuter, a dark border, a 1 px gap between segments, and a gloss over each segment from tc.barGlossHi to tc.barGlossLo", function()
    -- red under: today's bar (one 1 px edge, segments touching, flat fills), or a gloss whose top and
    -- bottom are swapped
    local c = setup()
    local NS, m = c.NS, c.m
    local bar = laidBar(c)
    assertEqual(NS.Constants.CARD.BAR_H, 16, "the bar is 16 px")
    local p1 = { bar.outer:GetPoint(1) }
    local p2 = { bar.outer:GetPoint(2) }
    assertTrue(p1[2] == bar and p1[1] == "TOPLEFT" and p1[4] == -2 and p1[5] == 2, "the outer edge 2 px out at the top left")
    assertTrue(p2[2] == bar and p2[1] == "BOTTOMRIGHT" and p2[4] == 2 and p2[5] == -2, "and at the bottom right")
    assertTrue(sameColor(NS, m.__paint(bar.outer).color, "tc.barOuter"), "the outer edge in tc.barOuter")
    local e1 = { bar.edge:GetPoint(1) }
    assertTrue(e1[4] == -1 and e1[5] == 1, "the dark border 1 px out")
    assertTrue(sameColor(NS, m.__paint(bar.edge).color, "tc.barEdge"), "the border in tc.barEdge")
    assertTrue(sameColor(NS, m.__paint(bar.backing).color, "tc.barTrough"), "the backing in tc.barTrough")
    for i = 1, 3 do
        local a, b = bar.segs[i], bar.segs[i + 1]
        local ax = select(4, a:GetPoint(1))
        local bx = select(4, b:GetPoint(1))
        assertTrue(math.abs(bx - (ax + a:GetWidth() + 1)) < 0.01, ("segment %d starts 1 px past segment %d"):format(i + 1, i))
    end
    assertEqual(#bar.gloss, 4, "a gloss per segment")
    assertEqual(#bar.shade, 4, "a shade per segment")
    for i, g in ipairs(bar.gloss) do
        -- the light fades out by the segment's middle and the shade fades in from it, so the middle
        -- keeps the band's own color (a single light-to-shade gradient grays every band)
        local grad = m.__paint(g).gradient
        assertTrue(grad ~= nil and grad.orientation == "VERTICAL", "gloss " .. i .. ": a vertical gradient")
        assertTrue(sameColor(NS, grad.max, "tc.barGlossHi"), "gloss " .. i .. ": tc.barGlossHi at the top")
        assertEqual(grad.min.a, 0, "gloss " .. i .. ": clear at the middle")
        local sh = m.__paint(bar.shade[i]).gradient
        assertTrue(sh ~= nil and sh.orientation == "VERTICAL", "shade " .. i .. ": a vertical gradient")
        assertTrue(sameColor(NS, sh.min, "tc.barGlossLo"), "shade " .. i .. ": tc.barGlossLo at the bottom")
        assertEqual(sh.max.a, 0, "shade " .. i .. ": clear at the middle")
        local gb = { g:GetPoint(2) }
        local st = { bar.shade[i]:GetPoint(1) }
        assertTrue(gb[2] == bar.segs[i] and gb[3] == "RIGHT", "gloss " .. i .. ": the top half")
        assertTrue(st[2] == bar.segs[i] and st[3] == "LEFT", "shade " .. i .. ": the bottom half")
        assertEqual(g:IsShown(), bar.segs[i]:IsShown(), "gloss " .. i .. ": shown with its segment")
        assertEqual(bar.shade[i]:IsShown(), bar.segs[i]:IsShown(), "shade " .. i .. ": shown with its segment")
        local x0 = select(4, bar.segs[i]:GetPoint(1))
        assertEqual(x0, math.floor(x0), "segment " .. i .. ": on a whole pixel")
    end
    c.done()
end)

test("recipe card: a client that draws no gradient hides the gloss rather than covering the bands in white", function()
    -- red under: the gloss's white base left opaque over every segment when Compat.SetGradient draws
    -- nothing (no CreateColor and no SetGradientAlpha)
    local c = setup()
    local m = c.m
    local saved = m.CreateColor
    m.CreateColor = nil
    local bar = laidBar(c)
    m.CreateColor = saved
    for i = 1, 4 do
        assertFalse(bar.gloss[i]:IsShown(), "gloss " .. i .. ": hidden")
        assertFalse(bar.shade[i]:IsShown(), "shade " .. i .. ": hidden")
    end
    assertTrue(bar.needle:IsShown(), "the needle itself still shows")
    assertTrue(m.__paint(bar.segs[1]).color ~= nil, "the bands keep their colors")
    c.done()
end)

test("recipe card: the needle is a slim 2 px pin, 1 px past the bar each side, under one caret on the bar's top edge, with no glow", function()
    -- red under: round 3's 3 px needle with a triangle above and below and a glow either side (round 4,
    -- the owner: "the indicator is very prominent but looks a bit weird"), a caret off the needle, or a
    -- needle with no outline on the light bands
    local c = setup()
    local NS, m, L = c.NS, c.m, c.NS.L
    local CARD = NS.Constants.CARD
    local bar = laidBar(c)
    assertEqual(CARD.NEEDLE_W, 2)
    assertEqual(CARD.NEEDLE_H, CARD.BAR_H + 2, "1 px past the bar above and below")
    assertEqual(bar.needle:GetWidth(), CARD.NEEDLE_W, "2 px wide")
    assertEqual(bar.needle:GetHeight(), CARD.NEEDLE_H, "C.CARD.NEEDLE_H tall")
    assertTrue(sameColor(NS, m.__paint(bar.needle).color, "tc.barMarker"), "in tc.barMarker")
    local nx = select(4, bar.needle:GetPoint(1))
    local up = { bar.tri.up:GetPoint(1) }
    assertTrue(up[1] == "BOTTOM" and up[2] == bar and up[3] == "TOPLEFT", "the caret stands on the bar's top")
    assertEqual(up[5], CARD.OUTER, "on its outer edge")
    assertTrue(math.abs(up[4] - nx) < 0.01, "over the needle")
    assertEqual(bar.tri.down, nil, "no triangle under the bar")
    assertEqual(bar.needleGlow, nil, "no glow")
    assertEqual(NS.SKIN_TOKENS["tc.barNeedleGlow"], nil, "nor its token")
    local left = nx - CARD.NEEDLE_W / 2
    assertEqual(left, math.floor(left), "the needle's edges on whole pixels")
    assertEqual(bar.needleEdge:GetWidth(), CARD.NEEDLE_W + 2, "the outline 1 px each side")
    assertEqual(bar.needleEdge:GetHeight(), CARD.NEEDLE_H + 2, "and 1 px past each end")
    assertTrue(sameColor(NS, m.__paint(bar.needleEdge).color, "tc.barEdge"), "in tc.barEdge")
    for i, fs in ipairs(bar.ticks) do
        local _, rel, relPoint, _, y = fs:GetPoint(1)
        assertTrue(rel == bar and relPoint:find("^BOTTOM") and y < 0, "threshold " .. i .. " still under the bar")
    end
    local _, rel, relPoint, _, yy = bar.you:GetPoint(1)
    assertTrue(rel == bar and relPoint:find("^BOTTOM") and yy < 0, "You: N still under the bar")
    assertEqual(bar.you:GetText(), L["You: %d"]:format(66))
    c.done()
end)
test("compat: Triangle cuts a color texture into a triangle where the client offsets vertices, else falls back to the chevron art", function()
    -- red under: a SetVertexOffset call on a client without it (a Lua error every paint), or a
    -- triangle pointing the wrong way
    local c = setup()
    local NS, m = c.NS, c.m
    local offsets = {}
    local tex = { GetWidth = function() return 8 end,
                  SetVertexOffset = function(_, i, x, y) offsets[#offsets + 1] = { i, x, y } end }
    assertTrue(NS.Compat.Triangle(tex, "DOWN") == true, "drawn as a triangle")
    assertEqual(#offsets, 2, "two vertices moved")
    for _, o in ipairs(offsets) do assertTrue(o[1] == 2 or o[1] == 4, "the lower corners meet: DOWN points down") end
    assertEqual(offsets[1][2] + offsets[2][2], 0, "to the middle")
    -- a second offset that raises: the first is put back before the art, which is drawn square
    local moved, size, art = {}, nil, nil
    local half = { GetWidth = function() return 9 end,
                   SetVertexOffset = function(_, i, x)
                       if i == 4 then error("no") end
                       moved[i] = x
                   end,
                   SetSize = function(_, w, h) size = { w, h } end,
                   SetTexture = function(_, path) art = path end }
    assertTrue(NS.Compat.Triangle(half, "DOWN") == false, "fell back to the art")
    assertEqual(moved[2], 0, "the corner already moved is put back")
    assertEqual(art, NS.Icon("chevron-down"), "the chevron art")
    assertTrue(size ~= nil and size[1] == 9 and size[2] == 9, "drawn square, not squashed")
    local bar = laidBar(c)
    assertTrue(bar.triArt.up == true, "the kit's texture has no SetVertexOffset: the art")
    assertEqual(m.__paint(bar.tri.up).texture, NS.Icon("chevron-down"), "the caret points down")
    c.done()
end)

-- The card header test's header rise and the bar line's full width (R8-TC2).
local function assertHeaderRise(NS, CARD, view, head)
    -- R8-TC2 (the owner: "too much gap above the icon and Item Name"): the header rises into the
    -- strip beside the tree pane's column header band, so the lines start that much higher
    local hp = { head:GetPoint(1) }
    assertTrue(view.paneRise > 0 and hp[2] == view.srcPane and hp[5] == view.paneRise,
        "the header rises by the view's paneRise")
    assertEqual(NS.TreeCard.HeadInset(view), CARD.HEAD_H - view.paneRise, "the rest starts under the risen header")
    local holder
    for _, b in ipairs(view:LineButtons()) do if b.entry and b.entry.bar then holder = b end end
    assertTrue(holder ~= nil, "the bar's line is painted")
    local p1, p2 = { holder:GetPoint(1) }, { holder:GetPoint(2) }
    assertTrue(p1[2] == view.srcPane and p1[4] == 0 and p2[2] == view.srcPane and p2[4] == 0,
        "the bar's line spans the pane's full width, not beside the icon")
end

-- The card header test's reagent card: the node's icon, its kind, held and needed.
local function assertReagentHeader(NS, L, m, view, head)
    -- the reagent card: the node's icon, its kind, held and needed
    rowFor(view, F.leather).select:__fire("OnClick")
    local node = view:SelectedNode()
    local word = NS.TreeRows.KindText(node)
    local rc = NS.RecipeCard.Reagent(node)
    assertEqual(head.title:GetText(), node.name, "the reagent's name")
    local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    local source, token = NS.Prices.SourceText(node.kind, node.sub, node.itemID, { note = node.note })
    assertEqual(head.sub[1]:GetText(), NS.SkinEscape(token, source), "line 1: the source, whole in its kind's token")
    assertTrue(token ~= nil and word ~= nil, "a kind")
    assertEqual(plain(head.sub[2]:GetText()), L["held %s · needed %s"]:format(rc.have, rc.need), "line 2: held and needed")
    local numToken = rc.have >= rc.need and "tc.pipFull" or "tc.pipPartial"
    assertTrue(head.sub[2]:GetText():find(NS.SkinEscape(numToken, tostring(rc.need)), 1, true) ~= nil,
        "the numbers in the Have column's colors")
    assertEqual(m.__paint(head.icon).texture, node.icon, "the reagent's icon")
end

test("card header: a 44 px icon left of the name and the craft counts on the recipe card, and the need line on the reagent card", function()
    -- red under: today's title line in the line list, an icon of another size, the bar beside the
    -- icon, or a reagent card with no kind on its need line
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    local CARD = NS.Constants.CARD
    m.C_Item.GetItemIconByID = function(id) return 500000 + id end
    -- the height each new frame is given (the kit answers 0 for an unarmed frame's GetHeight)
    local heights, create = setmetatable({}, { __mode = "k" }), m.CreateFrame
    m.CreateFrame = function(...)
        local f = create(...)
        local set = f.SetHeight
        rawset(f, "SetHeight", function(self, h) heights[self] = h return set(self, h) end)
        return f
    end
    stubSkill(NS, T100, 110)
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local head = NS.TreeCard.Head(view)
    assertTrue(head ~= nil and head:IsShown(), "the header shows")
    m.CreateFrame = create
    assertEqual(heights[head], CARD.HEAD_H, "C.CARD.HEAD_H high")
    assertEqual(CARD.ICON, 44)
    assertEqual(head.icon:GetWidth(), 44, "a 44 px icon")
    assertEqual(head.icon:GetHeight(), 44)
    assertEqual(m.__paint(head.icon).texture, 500000 + K.MADE, "the crafted item's icon")
    local card = NS.RecipeCard.Recipe(MIXED)
    assertEqual(head.title:GetText(), card.name, "the recipe's name")
    assertEqual(head.sub[1]:GetText(), L["Craft now: %d · after sub-crafts: +%d"]:format(card.craftNow or 0, card.afterSub or 0))
    local tp = { head.title:GetPoint(1) }
    assertTrue(tp[2] == head.icon and tp[3]:find("RIGHT$"), "the name right of the icon")
    -- the text block is centered on the icon: one sub-line sits it lower than two would
    assertTrue(not head.sub[2]:IsShown(), "the recipe card has one sub-line")
    local oneY = tp[5]
    assertTrue(oneY < -2, "one sub-line: the name lowered toward the icon's middle")
    local first = view:LineButtons()[1]
    assertEqual(select(5, first:GetPoint(1)), -NS.TreeCard.HeadInset(view), "the line list starts under the header")
    assertHeaderRise(NS, CARD, view, head)
    assertReagentHeader(NS, L, m, view, head)
    c.done()
end)

test("card header: the icon shows the item's game tooltip; an enchant's, which makes no item, the line tooltip under its name", function()
    -- red under: a header icon with no tooltip (round 4, the owner: "the big icon should show the
    -- tooltip"), the recipe's tooltip where the made item's belongs, or a tooltip left up after the leave
    local c = setup()
    local NS, m = c.NS, c.m
    stubSkill(NS, T100, 110)
    local shown, hidden = {}, 0
    local showItem, hideItem = NS.Tooltip.ShowItem, NS.Tooltip.HideItem
    NS.Tooltip.ShowItem = function(el, id) shown[#shown + 1] = { el = el, id = id } return true end
    NS.Tooltip.HideItem = function() hidden = hidden + 1 end
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local hit = NS.TreeCard.Head(view).iconHit
    assertTrue(hit ~= nil, "a hit frame over the icon")
    hit:__fire("OnEnter")
    assertEqual(#shown, 1, "the item tooltip")
    assertTrue(shown[1].el == hit and shown[1].id == K.MADE, "the crafted item's, on the icon")
    hit:__fire("OnLeave")
    assertEqual(hidden, 1, "the leave hides it")
    local Tip = m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(el, title) seen = { el = el, title = title } end
    NS.RecipeTree.ShowRecipe(I.enchant)
    view = NS.RecipeTree.View()
    view:PaintDetail()
    NS.TreeCard.Head(view).iconHit:__fire("OnEnter")
    assertEqual(#shown, 1, "no item tooltip for an enchant")
    assertTrue(seen ~= nil and seen.title == NS.TreeCard.HeadLines(view)[1], "the line tooltip under its name")
    Tip.ShowLines, NS.Tooltip.ShowItem, NS.Tooltip.HideItem = real, showItem, hideItem
    c.done()
end)

test("card header: an enchant's recipe card shows the recipe's spell icon; a crafted reagent shows its note as the first sub-line", function()
    -- red under: the question-mark placeholder on an enchant (it makes no item), or the row's note
    -- dropped with the old title lines
    local c = setup()
    local NS, m = c.NS, c.m
    m.C_Spell = m.C_Spell or {}
    m.C_Spell.GetSpellTexture = function(id) if id == I.enchant then return 136244 end end
    NS.RecipeTree.ShowRecipe(I.enchant)
    local view = NS.RecipeTree.View()
    view:PaintDetail()
    local head = NS.TreeCard.Head(view)
    assertEqual(m.__paint(head.icon).texture, 136244, "the enchant's spell icon")
    NS.RecipeTree.ShowRecipe(I.dagger)
    view = NS.RecipeTree.View()
    rowFor(view, I.bar).select:__fire("OnClick")
    local node = view:SelectedNode()
    assertTrue(node.note ~= nil and node.note ~= "", "the bar has a note")
    head = NS.TreeCard.Head(view)
    assertTrue(head.sub[2]:IsShown(), "a second sub-line")
    local function plain(t) return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
    assertEqual(plain(head.sub[1]:GetText()), node.note, "the row's note, first (R8-TC2: a crafted reagent's source)")
    local lines_ = NS.TreeCard.HeadLines(view)
    assertEqual(plain(lines_[2]), node.note, "HeadLines lists it second")
    assertEqual(plain(NS.TreeCard.Lines(view)[2]), node.note, "and Card.Lines reads the header first")
    local twoY = select(5, head.title:GetPoint(1))
    view:Rows()[1].select:__fire("OnClick")   -- the root: the recipe card, one sub-line
    assertFalse(head.sub[2]:IsShown(), "the recipe card: one sub-line")
    local oneY = select(5, NS.TreeCard.Head(view).title:GetPoint(1))
    assertTrue(oneY < twoY, "a one-sub-line header's name sits lower than a two-sub-line one's (both centered)")
    c.done()
end)

test("recipe card: every section head and row explains itself in a tooltip on hover", function()
    -- red under: a card line with no tooltip (round 5d, the owner: "add tooltips to all relevant
    -- elements on the RHS of the recipe tree window"), or a hover that shows none
    local c = setup()
    local NS, L = c.NS, c.NS.L
    stubSkill(NS, T100, 110)
    stubPrices(NS, UNITS, 30)
    NS.ForeverDB.Available()
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local missing = {}
    for _, e in ipairs(NS.TreeCard.Entries(view)) do
        local tip = e.tip
        if type(tip) == "function" then tip = tip() end
        if not (e.bar or (type(tip) == "table" and tip.title and #tip.lines > 0)) then
            missing[#missing + 1] = e.text
        end
    end
    assertEqual(table.concat(missing, ","), "", "lines with no tooltip")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(owner, title, tipLines) seen = { owner = owner, title = title, lines = tipLines } end
    local b
    for _, line in ipairs(view.lines) do
        if line.entry and line.entry.text == L["Total"] then b = line end
    end
    assertTrue(b ~= nil, "the Total line is painted")
    b:__fire("OnEnter")
    assertTrue(seen ~= nil and seen.owner == b and seen.title == L["Total"], "the Total line's tooltip")
    Tip.ShowLines = real
    c.done()
end)

test("recipe card: the header's craft counts and the action buttons explain themselves on hover", function()
    -- red under: the Craft now line, Add to tracker or Add to shopping list with no tooltip (round 5d)
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.ShowRecipe(MIXED)
    local view = NS.RecipeTree.View()
    view.srcPane:__setGeom(390, 2000)
    view:PaintDetail()
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, {}
    Tip.ShowLines = function(owner, title) seen[owner] = title end
    local hd = NS.TreeCard.Head(view)
    assertTrue(hd.subHit ~= nil, "a hover area over the header's sub-lines")
    hd.subHit:__fire("OnEnter")
    assertTrue(seen[hd.subHit] ~= nil, "the craft counts explained")
    local A = view:Actions()
    A.track:__fire("OnEnter")
    A.shop:__fire("OnEnter")
    assertTrue(seen[A.track] ~= nil and seen[A.shop] ~= nil, "Add to tracker and Add to shopping list explained")
    Tip.ShowLines = real
    c.done()
end)
