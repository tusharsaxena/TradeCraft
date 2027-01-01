-- tests/test_reagent_badges.lua — NS.ReagentBadges (modules/ReagentBadges.lua): the source badge on
-- each reagent slot of the Professions window's SchematicForm, its detail line, the "Recipe tree ›" and
-- "Add to shopping list" buttons, and the first-use ForeverDB load (the plan's M4; Review Focus 5's badge
-- half; carry-overs 3, 4 and 5 of the M4 run).
--
-- The SchematicForm is a fake built here, in Retail's shape (wow-ui-source@7e99107
-- Blizzard_ProfessionsTemplates/Blizzard_ProfessionsRecipeSchematicForm.lua:72-97,1530-1545 and
-- Blizzard_ProfessionsRecipeReagentSlot*.{lua,xml}): `Init(recipeInfo)`, `GetRecipeInfo()`, a
-- `reagentSlotPool` whose `EnumerateActive()` walks the active slots, a `Reagents` container, and a
-- callback registry (`RegisterCallback(event, fn, owner)`) that fires AllocationsModified. A slot is
-- a frame with a `Name` FontString and `GetReagentSlotSchematic()` answering
-- `{ reagentType, quantityRequired, reagents = { { itemID } } }`. The kit's `hooksecurefunc` is a
-- no-op, so `professions(m)` gives the mock a wrapping one. `P.alloc("bare")` fires the callback
-- without its owner, the other shape a registry can call.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local F, I = FDBK.IDS, Core.IDS

-- The kit's frames answer GetPoint with the frame itself; record the anchors.
local function recordPoints(m)
    local create = m.CreateFrame
    m.CreateFrame = function(...)
        local f = create(...)
        local pts = {}
        rawset(f, "SetPoint", function(_, ...) pts[#pts + 1] = { ... } end)
        rawset(f, "ClearAllPoints", function() pts = {} end)
        rawset(f, "GetPoint", function(_, i) return unpack(pts[i or 1] or {}) end)
        return f
    end
end

local function professions(m, opts)
    recordPoints(m)
    local P = { slots = {}, callbacks = {}, waiting = {} }
    local form = m.CreateFrame("Frame")
    form.Reagents = m.CreateFrame("Frame", nil, form)
    form.OptionalReagents = m.CreateFrame("Frame", nil, form)
    form.OptionalReagents:Hide()
    form.reagentSlotPool = {
        EnumerateActive = function()
            if P.poolRaises then error("pool gone") end
            local i = 0
            return function()
                i = i + 1
                if P.iterRaises and i == 2 then error("pool changed under the walk") end
                return P.slots[i]
            end
        end,
    }
    function form.Init() end
    function form.GetRecipeInfo() return P.current end
    function form.RegisterCallback(_, event, fn, owner)
        P.callbacks[#P.callbacks + 1] = { event = event, fn = fn, owner = owner }
    end
    m.ProfessionsRecipeSchematicFormMixin = { Event = { AllocationsModified = 2 } }
    m.hooksecurefunc = function(t, name, fn)
        local orig = t[name]
        t[name] = function(...)
            orig(...)
            fn(...)
        end
    end
    m.ProfessionsFrame = { CraftingPage = { SchematicForm = not opts.noForm and form or nil } }
    function P.build() m.ProfessionsFrame.CraftingPage.SchematicForm = form end
    m.EventUtil = {
        ContinueOnAddOnLoaded = function(name, fn)
            if P.loaded then return fn() end
            P.waiting[#P.waiting + 1] = { name = name, fn = fn }
        end,
    }
    m.C_TradeSkillUI = {
        IsTradeSkillReady  = function() return false end,
        IsTradeSkillLinked = function() return false end,
        IsTradeSkillGuild  = function() return false end,
    }
    function P.load()
        P.loaded = true
        local waiting = P.waiting
        P.waiting = {}
        for _, w in ipairs(waiting) do
            if w.name == "Blizzard_Professions" then w.fn() end
        end
    end
    -- A reagent slot the pool holds active: `rt` is its reagentType (1, Basic, by default).
    function P.slot(itemID, rt)
        local s = m.CreateFrame("Frame", nil, form.Reagents)
        s.Name = s:CreateFontString(nil, "BORDER")
        function s.GetReagentSlotSchematic()
            return { reagentType = rt or 1, quantityRequired = 1, reagents = { { itemID = itemID } } }
        end
        P.slots[#P.slots + 1] = s
        return s
    end
    -- The player selects a recipe: the form's Init with its recipeInfo.
    function P.select(recipeID)
        P.current = { recipeID = recipeID }
        form:Init(P.current)
    end
    function P.alloc(shape)
        for _, cb in ipairs(P.callbacks) do
            if shape == "bare" then cb.fn(form) else cb.fn(cb.owner, form) end
        end
    end
    P.form = form
    return P
end

-- A fresh instance with the fake SchematicForm and the ForeverDB fake under `preset` (`edit(data)`
-- changes the database first). ForeverDB is loaded up front, as the scheduler's idle load leaves it
-- (`opts.noLoad` leaves it unloaded, for the cases about asking for it; a case started in combat
-- cannot load it).
local function setup(opts)
    opts = opts or {}
    local P
    local c = Core.new(T, { inCombat = opts.inCombat, mock = function(m)
        P = professions(m, opts)
        if opts.mock then opts.mock(m) end
    end })
    local data = FDBK.fixture()
    if opts.edit then opts.edit(data) end
    c.fdb = FDBK.install(c.m, { preset = opts.preset or "present", client = "forever", data = data })
    if not opts.noLoad then c.NS.ForeverDB.Available() end
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    c.P = P
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    P.load()
    return c, P
end

local function badge(c, slot)
    local d = c.NS.ReagentBadges.Deco(slot)
    return d and d.holder:IsShown() and d.text:GetText() or nil
end

-- The detail line the badge's tooltip shows (LibKa0s-Tooltip-1.0 ShowLines, captured).
local function detail(c, slot)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(el, title, lines) seen = { el = el, title = title, lines = lines } end
    c.NS.ReagentBadges.Deco(slot).holder:__fire("OnEnter")
    Tip.ShowLines = real
    return seen
end

-- The object's own keys, the kit's `__` recorder fields left out.
local function keys(f)
    local out = {}
    for k in pairs(f) do
        if not (type(k) == "string" and k:sub(1, 2) == "__") then out[#out + 1] = tostring(k) end
    end
    table.sort(out)
    return table.concat(out, ",")
end

test("reagent badges: attach once Blizzard_Professions loads, hooking Init and AllocationsModified", function()
    -- red under: hooking at file load, a second hook on a second Attach, or no AllocationsModified callback
    local c, P = setup()
    local NS = c.NS
    assertTrue(NS.ReagentBadges:IsAttached(), "attached")
    assertEqual(#P.callbacks, 1, "one AllocationsModified callback")
    assertEqual(P.callbacks[1].event, 2, "on the mixin's AllocationsModified event")
    assertTrue(P.callbacks[1].owner == NS.ReagentBadges, "registered under its own owner")
    NS.ReagentBadges:Attach()
    P.load()
    assertEqual(#P.callbacks, 1, "Attach is idempotent")
    c.done()
end)

test("reagent badges: badge per kind", function()
    -- red under: one text for every kind, the vendor's price left out, or a badge for an unknown item
    local c, P = setup({ edit = function(d) d.vend[F.blade] = { F.vendor } end })
    local NS, L = c.NS, c.NS.L
    local bar, herb, ore, blade, pebble = P.slot(I.bar), P.slot(I.herb), P.slot(F.ore), P.slot(F.blade), P.slot(F.pebble)
    P.select(I.dagger)
    assertEqual(badge(c, bar), L["Crafted"], "crafted: a recipe makes it")
    assertEqual(badge(c, herb), L["Gathered · %s"]:format(L["Herb"]), "gathered, with its subtype")
    assertEqual(badge(c, ore), L["Vendor · %s"]:format("60c"), "vendor, with the price")
    assertEqual(badge(c, blade), L["Gathered · %s"]:format(L["Mob drop"]), "a mob drop")
    assertEqual(badge(c, pebble), nil, "an item no source places carries no badge")
    local function color(slot) return select(1, NS.ReagentBadges.Deco(slot).text:GetTextColor()) end
    assertEqual(color(bar), (NS.SkinColor("tc.badgeCrafted")), "crafted's token")
    assertEqual(color(herb), (NS.SkinColor("tc.badgeGathered")), "gathered's token")
    assertEqual(color(ore), (NS.SkinColor("tc.badgeVendor")), "vendor's token")
    c.done()
end)

-- The client's coin string and Auctionator's price read, as a case wants them (TC-5).
local function coins(m) m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end } end
local function auction(prices)
    return function(m)
        coins(m)
        m.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id) return prices[id] end } } }
    end
end

test("reagent badges: a gathered reagent carries its auction value in coins, none without a price (TC-5)", function()
    -- red under: no auction value on a gathered badge, a placeholder or a zero when Auctionator has no
    -- price, or the plain-text money in place of the coin icons
    local c, P = setup({ mock = auction({ [I.herb] = 12345 }), edit = function(d) d.vend[F.blade] = { F.vendor } end })
    local L = c.NS.L
    local herb, blade = P.slot(I.herb), P.slot(F.blade)
    P.select(I.dagger)
    assertEqual(badge(c, herb), L["%s · %s"]:format(L["Gathered · %s"]:format(L["Herb"]), L["AH %s"]:format("<coins 12345>")),
        "gathered, its subtype and its auction value in coins, marked AH (R8-TC1)")
    assertEqual(badge(c, blade), L["Gathered · %s"]:format(L["Mob drop"]), "no scan: today's text, no placeholder")
    c.done()
    c = setup({ mock = coins })
    herb = c.P.slot(I.herb)
    c.P.select(I.dagger)
    assertEqual(badge(c, herb), L["Gathered · %s"]:format(L["Herb"]), "no Auctionator: today's text")
    c.done()
end)

test("reagent badges: a vendor reagent's price is drawn in coins, never an AH price (TC-5, R8-TC1)", function()
    -- red under: the plain-text money ("60c") where the client draws coins, or an auction price on a
    -- vendor reagent Auctionator has scanned
    local c, P = setup({ mock = auction({ [F.ore] = 999 }) })
    local ore = P.slot(F.ore)
    P.select(I.dagger)
    assertEqual(badge(c, ore), c.NS.L["Vendor · %s"]:format("<coins 60>"), "vendor, its price in coins")
    c.done()
end)

test("reagent badges: test mode tags every badge TEST and prices gathered and vendor reagents with the sample coins, with no Auctionator read; off repaints them live", function()
    -- red under: test mode drawing the live badges (no TEST tag, no coins on a gathered mat Auctionator
    -- never scanned: TC-5's states unseen without a scan, the 2026-12-14 test-sim re-look's TS-2), a
    -- sample price read from Auctionator, or badges left as they were when test mode starts or ends
    -- (no TEST_MODE_CHANGED repaint)
    local reads = 0
    local c, P = setup({ mock = function(m)
        coins(m)
        m.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function()
            reads = reads + 1
            return nil
        end } } }
    end, edit = function(d) d.vend[F.blade] = { F.vendor } end })
    local NS, L = c.NS, c.NS.L
    assertEqual(NS.TestMode.BadgePrice("gathered"), 12345, "the gathered sample: 1g 23s 45c, invented")
    assertEqual(NS.TestMode.BadgePrice("vendor"), 250, "the vendor sample: 2s 50c, invented")
    local bar, herb, ore, blade = P.slot(I.bar), P.slot(I.herb), P.slot(F.ore), P.slot(F.blade)
    P.select(I.dagger)
    P.form.IsVisible = function() return true end
    local herbLive = L["Gathered · %s"]:format(L["Herb"])
    assertEqual(badge(c, herb), herbLive, "live: no scan, no coins")
    reads = 0
    NS.ToggleTestMode()
    assertTrue(NS.IsTestMode(), "test mode on")
    local function tag(text) return L["%s · %s"]:format(L["TEST"], text) end
    assertEqual(badge(c, bar), tag(L["Crafted"]), "crafted, tagged")
    assertEqual(badge(c, herb), tag(L["%s · %s"]:format(herbLive, L["AH %s"]:format("<coins 12345>"))),
        "gathered: the real kind and sub, the sample auction value in coins, marked AH")
    assertEqual(badge(c, blade), tag(L["%s · %s"]:format(L["Gathered · %s"]:format(L["Mob drop"]), L["AH %s"]:format("<coins 12345>"))),
        "the longest kind with three coins (BADGES-7's width)")
    assertEqual(badge(c, ore), tag(L["Vendor · %s"]:format("<coins 250>")), "vendor: the sample price")
    assertEqual(reads, 0, "no Auctionator read for a sample price")
    NS.ToggleTestMode()
    assertFalse(NS.IsTestMode(), "test mode off")
    assertEqual(badge(c, herb), herbLive, "live again")
    assertEqual(badge(c, ore), L["Vendor · %s"]:format("<coins 60>"), "the vendor's own price again")
    c.done()
end)

test("reagent badges: Format.Coins draws coins, the plain money without the client's read (TC-5)", function()
    -- red under: a missing coin read raising, or a loss losing its sign
    local c = setup({ mock = coins })
    local Format = c.NS.Format
    assertEqual(Format.Coins(267), "<coins 267>", "the client's coin string")
    assertEqual(Format.Coins(-267), c.NS.L["-%s"]:format("<coins 267>"), "a loss keeps its sign")
    assertTrue(c.NS.TreeCard.Coins == Format.Coins, "the card's helper is the same one")
    c.m.C_CurrencyInfo = nil
    assertEqual(Format.Coins(267), "2s 67c", "the plain money as the fallback")
    c.done()
end)

test("reagent badges: the badge sits inside its slot, under the reagent's name", function()
    -- red under: a badge anchored outside the slot, where Auctionator's frame or ItemTree's button sit
    local c, P = setup()
    local slot = P.slot(I.bar)
    P.select(I.dagger)
    local point, rel, relPoint = c.NS.ReagentBadges.Deco(slot).holder:GetPoint(1)
    assertEqual(point, "BOTTOMLEFT")
    assertTrue(rel == slot.Name, "anchored to the slot's Name")
    assertEqual(relPoint, "BOTTOMLEFT")
    c.done()
end)

test("reagent badges: only Basic slots carry a badge", function()
    -- red under: optional or finishing reagents badged too
    local c, P = setup()
    local basic, finishing = P.slot(I.bar, 1), P.slot(I.bar, 2)
    P.select(I.dagger)
    assertTrue(badge(c, basic) ~= nil, "a Basic slot")
    assertTrue(c.NS.ReagentBadges.Deco(finishing) == nil, "a finishing slot is left alone")
    c.done()
end)

test("reagent badges: pool enumerate guarded by pcall", function()
    -- red under: a bare walk of the slot pool, which raises inside Blizzard's Init hook path
    local c, P = setup()
    local first = P.slot(I.bar)
    P.slot(I.herb)
    P.poolRaises = true
    local ok = pcall(P.select, I.dagger)
    assertTrue(ok, "EnumerateActive raising is caught")
    assertTrue(c.NS.ReagentBadges.Deco(first) == nil, "and nothing is drawn")
    P.poolRaises, P.iterRaises = false, true
    ok = pcall(P.select, I.dagger)
    assertTrue(ok, "the iterator raising mid-walk is caught")
    P.iterRaises = false
    local broken = P.slot(I.ore)
    broken.GetReagentSlotSchematic = function() error("slot not ready") end
    ok = pcall(P.select, I.dagger)
    assertTrue(ok, "a slot whose schematic read raises is skipped")
    assertEqual(badge(c, first), c.NS.L["Crafted"], "the readable slots are drawn")
    c.done()
end)

test("reagent badges: re-anchors below Auctionator frame when present", function()
    -- red under: buttons fixed under the Reagents block, overlapping Auctionator's To Craft / Profit frame
    local c, P = setup()
    local m, RB = c.m, c.NS.ReagentBadges
    P.slot(I.bar)
    P.select(I.dagger)
    local tree, shop = RB.Buttons()
    assertTrue(tree:IsShown() and shop:IsShown(), "both buttons show with a recipe selected")
    -- red under: the reagents' button pointing at another key, or v0.1.0's chevron texture back after
    -- the label (the plan's M1: the face is the text "Recipe tree \226\128\186" alone)
    assertEqual(tree.Text:GetText(), "Recipe tree \226\128\186")
    assertTrue(not tree.Text:GetText():find("|T", 1, true), "no texture escape on the face")
    local point, rel, relPoint = tree:GetPoint(1)
    assertEqual(point, "TOPLEFT")
    assertTrue(rel == P.form.Reagents, "under the Reagents block without Auctionator")
    assertEqual(relPoint, "BOTTOMLEFT")
    -- Auctionator builds its frame in its own Init hook, which may run after ours: the deferred
    -- re-anchor picks it up.
    local au = m.CreateFrame("Frame", nil, P.form)
    m.AuctionatorCraftingInfoProfessionsFrame = au
    P.select(I.dagger)
    m.__fireTimers()
    point, rel, relPoint = tree:GetPoint(1)
    assertTrue(rel == au, "under Auctionator's frame once it exists")
    assertEqual(point, "TOPLEFT")
    assertEqual(relPoint, "BOTTOMLEFT")
    assertTrue(select(2, shop:GetPoint(1)) == tree, "the shopping button beside the tree button")
    au:Hide()
    P.alloc()
    assertTrue(select(2, tree:GetPoint(1)) == P.form.Reagents, "back under Reagents while Auctionator's frame hides")
    c.done()
end)

test("reagent badges: no load in combat; asked, loaded a frame after the fight, then repainted", function()
    -- red under: a load in combat or in the PLAYER_REGEN_ENABLED frame, the ask forgotten after the
    -- fight, or no repaint once ForeverDB widened (PL-R-TradeCraft SCHED)
    local c, P = setup({ inCombat = true })
    local m, L = c.m, c.NS.L
    local ore = P.slot(F.ore)
    P.form.IsVisible = function() return true end
    P.select(I.dagger)
    m.__fireTimers()
    assertEqual(c.fdb.loads, 0, "nothing loads in combat")
    assertTrue(badge(c, ore) ~= L["Vendor · %s"]:format("60c"), "the badge falls back meanwhile")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.fdb.loads, 0, "nothing in the event's own frame")
    m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "the load runs a frame after the fight ends")
    m.__fireTimers()
    assertEqual(badge(c, ore), L["Vendor · %s"]:format("60c"), "and the badges repaint with sources")
    P.select(I.dagger)
    m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "once a session")
    c.done()
end)

test("reagent badges: a shown recipe asks for ForeverDB and never loads it in its frame; a hover never asks", function()
    -- red under: a load in the schematic's Init frame (the audit's first-open hitch), or an ask or a
    -- load from the badge's tooltip
    local c, P = setup({ noLoad = true })
    local F_ = c.NS.ForeverDB
    local asks, real = 0, F_.RequestLoad
    F_.RequestLoad = function(...) asks = asks + 1 return real(...) end
    local slot = P.slot(I.bar)
    P.select(I.dagger)
    assertEqual(asks, 1, "the selection asks")
    assertEqual(c.fdb.loads, 0, "nothing loads in its frame")
    detail(c, slot)
    assertEqual(asks, 1, "the hover does not ask")
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "the next frame loads it, once")
    detail(c, slot)
    P.select(I.dagger)
    c.m.__fireTimers()
    assertEqual(c.fdb.loads, 1, "and never again")
    F_.RequestLoad = real
    c.done()
end)

test("reagent badges: detail line names the best source", function()
    -- red under: no tooltip, or one that names no vendor, drop rate or node
    local c, P = setup({ edit = function(d)
        d.vend[F.blade] = { F.vendor }
        d.spm["c" .. F.vendor] = { [F.mapA] = { 400, 400 } }
        d.obj[F.husk] = { "Fixture Bloom" }
        d.odrop[F.pebble] = { F.husk, 5000 }
    end })
    local m, L = c.m, c.NS.L
    m.C_Map = {
        GetBestMapForUnit = function() return F.mapA end,
        GetMapInfo = function(id) return id == F.mapA and { name = "Fixture Vale" } or nil end,
    }
    local ore, blade, pebble, bar = P.slot(F.ore), P.slot(F.blade), P.slot(F.pebble), P.slot(I.bar)
    P.select(I.dagger)
    local seen = detail(c, ore)
    assertTrue(seen and seen.el == c.NS.ReagentBadges.Deco(ore).holder, "shown for the badge")
    assertEqual(seen.lines[1], L["Sold by %s (%s)"]:format("Fixture Vendor", "Fixture Vale"), "vendor and zone")
    assertEqual(detail(c, blade).lines[1], L["Drops from %s (%s)"]:format("Fixture Gnoll", "25%"), "top drop and chance")
    assertEqual(detail(c, pebble).lines[1], L["Gathered from %s"]:format("Fixture Bloom"), "the node")
    assertTrue(detail(c, bar).lines[1]:find(L["Made by %s"]:format(""), 1, true) == 1, "the recipe that makes it")
    c.done()
end)

test("reagent badges: a rare drop reads its small percent, never 0%", function()
    -- red under: a 0.03% chance rounded down to "0%", which reads as never dropping, or "<0.1%"
    local c, P = setup({ edit = function(d)
        d.vend[F.blade] = { F.vendor }   -- its one vendor limited: the drop is the badge's kind
        d.drop[F.blade] = { F.gnoll, 3 }
    end })
    local L = c.NS.L
    local blade = P.slot(F.blade)
    P.select(I.dagger)
    assertEqual(detail(c, blade).lines[1], L["Drops from %s (%s)"]:format("Fixture Gnoll", "0.03%"))
    c.done()
end)

test("reagent badges: the vendor named is the nearest one on the player's map", function()
    -- red under: any vendor on the map, or the cheapest, named over the nearest
    local c, P = setup({ edit = function(d)
        d.vend[F.ore] = { F.vendor, F.trainer }
        d.vp[F.trainer][F.ore] = { 40, 1 }
        d.spm["c" .. F.vendor] = { [F.mapA] = { 100, 100 } }
        d.spm["c" .. F.trainer] = { [F.mapA] = { 900, 900 } }
    end })
    local m, L = c.m, c.NS.L
    local px, py = 0.12, 0.1
    m.C_Map = {
        GetBestMapForUnit = function() return F.mapA end,
        GetMapInfo = function(id) return id == F.mapA and { name = "Fixture Vale" } or nil end,
        GetPlayerMapPosition = function() return { GetXY = function() return px, py end } end,
    }
    local ore = P.slot(F.ore)
    P.select(I.dagger)
    assertEqual(detail(c, ore).lines[1], L["Sold by %s (%s)"]:format("Fixture Vendor", "Fixture Vale"), "near the vendor")
    assertEqual(badge(c, ore), L["Vendor · %s"]:format("60c"), "its price, though the trainer is cheaper")
    px, py = 0.85, 0.9
    assertEqual(detail(c, ore).lines[1], L["Sold by %s (%s)"]:format("Fixture Trainer", "Fixture Vale"), "near the trainer")
    c.done()
end)

test("reagent badges: the buttons send TREE_TOGGLE and SHOP_ADD for the selected recipe", function()
    -- red under: buttons wired to nothing, or a message that names no recipe
    local c, P = setup()
    local NS = c.NS
    local got = {}
    local target = NS.NewBusTarget()
    target:RegisterMessage(NS.MSG.TREE_TOGGLE, function(_, id) got.tree = id end)
    target:RegisterMessage(NS.MSG.SHOP_ADD, function(_, id, qty) got.shop, got.qty = id, qty end)
    P.slot(I.bar)
    P.select(I.dagger)
    local tree, shop = NS.ReagentBadges.Buttons()
    tree:__fire("OnClick")
    shop:__fire("OnClick")
    assertEqual(got.tree, I.dagger, "TREE_TOGGLE(recipeID)")
    assertEqual(got.shop, I.dagger, "SHOP_ADD(recipeID, qty)")
    assertEqual(got.qty, 1)
    assertFalse(NS.ShoppingWindow.IsShown(), "no vendor mat here: an add of nothing opens no list (test_shopping: an add opens it)")
    c.done()
end)

test("reagent badges: AllocationsModified repaints a changed recipe, in either callback shape", function()
    -- red under: badges drawn only on Init, or a callback that reads one call shape
    local c, P = setup()
    P.select(I.dagger)
    local late = P.slot(I.bar)
    assertTrue(c.NS.ReagentBadges.Deco(late) == nil, "not drawn yet")
    P.current = { recipeID = I.smelt }
    P.alloc()
    c.m.__fireTimers()
    assertEqual(badge(c, late), c.NS.L["Crafted"], "(owner, ...)")
    assertEqual(c.NS.ReagentBadges.Current(), I.smelt, "the form's new recipe")
    local later = P.slot(I.herb)
    P.current = { recipeID = I.potion }
    P.alloc("bare")
    c.m.__fireTimers()
    assertTrue(badge(c, later) ~= nil, "(...)")
    c.done()
end)

test("reagent badges: an AllocationsModified burst repaints at most once", function()
    -- red under: a full repaint (pool walk, ForeverDB reads) on every allocation change
    local c, P = setup()
    local NS = c.NS
    local seen, realNote = 0, NS.Perf.Note
    NS.Perf.Note = function(key) if key == "badges" then seen = seen + 1 end end
    NS.Perf.on = true
    P.slot(I.bar)
    P.select(I.dagger)
    seen = 0
    for _ = 1, 5 do P.alloc() end
    c.m.__fireTimers()
    assertEqual(seen, 0, "the same recipe: the buttons re-anchor, nothing repaints")
    P.current = { recipeID = I.smelt }
    for _ = 1, 5 do P.alloc() end
    assertEqual(seen, 0, "a changed recipe waits for the next frame")
    c.m.__fireTimers()
    assertEqual(seen, 1, "and then repaints once")
    NS.Perf.on = false
    NS.Perf.Note = realNote
    c.done()
end)

test("reagent badges: an error inside a refresh never escapes the hooks", function()
    -- red under: a raise from paint surfacing inside Blizzard's Init path or the form's TriggerEvent
    local c, P = setup()
    local NS = c.NS
    local slot = P.slot(I.bar)
    local real = NS.Classify.Primary
    NS.Classify.Primary = function() error("reshaped beyond the presets") end
    assertTrue(pcall(P.select, I.dagger), "Init completes")
    P.current = { recipeID = I.smelt }
    assertTrue(pcall(P.alloc), "the callback completes")
    assertTrue(pcall(c.m.__fireTimers), "the coalesced repaint completes")
    NS.Classify.Primary = real
    P.select(I.dagger)
    assertEqual(badge(c, slot), NS.L["Crafted"], "the next refresh still works")
    c.done()
end)

test("reagent badges: a skin switch recolors the visible badges", function()
    -- red under: the color applied once at paint time and never again
    local c, P = setup()
    local NS = c.NS
    local slot = P.slot(I.bar)
    P.select(I.dagger)
    local real = NS.Skin.Color
    NS.Skin.Color = function(name)
        if name == "tc.badgeCrafted" then return 0.1, 0.2, 0.3, 1 end
        return real(name)
    end
    NS.SkinRepaint()
    local r = NS.ReagentBadges.Deco(slot).text:GetTextColor()
    NS.Skin.Color = real
    assertEqual(r, 0.1, "the new skin's crafted color")
    c.done()
end)

test("reagent badges: FDB_LOADED repaints the recipe on screen", function()
    -- red under: prices and kinds read before ForeverDB widened kept until the next selection
    local c, P = setup()
    local NS = c.NS
    local ore = P.slot(F.ore)
    P.select(I.dagger)
    local calls, real = 0, NS.Classify.Primary
    NS.Classify.Primary = function(self, ...) calls = calls + 1 return real(self, ...) end
    P.form.IsVisible = function() return true end
    NS.bus:SendMessage(NS.MSG.FDB_LOADED, true)
    NS.Classify.Primary = real
    assertTrue(calls >= 1, "the badges were recomputed")
    assertEqual(badge(c, ore), NS.L["Vendor · %s"]:format("60c"))
    c.done()
end)

test("reagent badges: a forbidden form or slot is left alone", function()
    -- red under: a forbidden frame inspected or decorated (client-quirks-§4)
    local c, P = setup({ noForm = true })
    local NS = c.NS
    P.form.IsForbidden = function() return true end
    P.build()
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertFalse(NS.ReagentBadges:IsAttached(), "a forbidden form is not hooked")
    P.form.IsForbidden = function() return false end
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertTrue(NS.ReagentBadges:IsAttached(), "attached once it is not")
    local ok, bad = P.slot(I.bar), P.slot(I.herb)
    bad.IsForbidden = function() return true end
    P.select(I.dagger)
    assertTrue(badge(c, ok) ~= nil, "the readable slot is badged")
    assertTrue(NS.ReagentBadges.Deco(bad) == nil, "the forbidden one is skipped")
    c.done()
end)

test("reagent badges: no field written to a Blizzard frame", function()
    -- red under: state kept on the slot or the form (slot.tcBadge = ...) instead of the side table
    local c, P = setup()
    local slot = P.slot(I.bar)
    local before = { slot = keys(slot), form = keys(P.form), reagents = keys(P.form.Reagents) }
    P.select(I.dagger)
    P.alloc()
    detail(c, slot)
    assertEqual(keys(slot), before.slot, "the slot")
    assertEqual(keys(P.form), before.form, "the form (its Init is wrapped by hooksecurefunc, no new key)")
    assertEqual(keys(P.form.Reagents), before.reagents, "the Reagents block")
    assertTrue(c.NS.ReagentBadges.Deco(slot) ~= nil, "the decoration lives in the side table")
    c.done()
end)

for _, preset in ipairs({ "missing", "loadfails", "reshaped" }) do
    test("reagent badges: ForeverDB " .. preset .. ": badges fall back to the recipe table and the category", function()
        -- red under: an error when ForeverDB is not there, or no badge at all without it (Review Focus 5)
        local c, P = setup({ preset = preset })
        local L = c.NS.L
        local bar, herb, ore = P.slot(I.bar), P.slot(I.herb), P.slot(F.ore)
        local ok = pcall(P.select, I.dagger)
        assertTrue(ok, "nothing errors")
        assertEqual(badge(c, bar), L["Crafted"], "crafted from the recipe table")
        assertEqual(badge(c, herb), L["Gathered · %s"]:format(L["Herb"]), "gathered from the category")
        assertTrue(badge(c, ore) ~= L["Vendor · %s"]:format("60c"), "no vendor without ForeverDB")
        assertEqual(detail(c, herb).lines[1], L["Source needs ForeverDB"], "the detail says why")
        c.done()
    end)
end

test("reagent badges: disabled hides everything, the hook no-ops (latch), enable repaints", function()
    -- red under: the Init hook (kept by choice) still painting while stood down
    local c, P = setup()
    local NS = c.NS
    local slot = P.slot(I.bar)
    P.select(I.dagger)
    NS.SetByPath("enabled", false)
    local tree = NS.ReagentBadges.Buttons()
    assertFalse(NS.ReagentBadges.Deco(slot).holder:IsShown(), "the stand-down hides every badge")
    assertFalse(tree:IsShown(), "and the buttons")
    local late = P.slot(I.herb)
    P.select(I.dagger)
    P.alloc()
    assertTrue(NS.ReagentBadges.Deco(late) == nil, "nothing drawn while stood down")
    NS.SetByPath("enabled", true)
    assertEqual(badge(c, slot), NS.L["Crafted"], "the stand-up repaints the selected recipe")
    assertTrue(tree:IsShown(), "and shows the buttons")
    c.done()
end)

test("reagent badges: a hook that failed is tried again on the next data-source change", function()
    -- red under: Attach latching before the hook succeeded, losing badges for the session
    local c, P = setup({ noForm = true })
    local NS = c.NS
    assertFalse(NS.ReagentBadges:IsAttached(), "no form yet: not attached")
    P.build()
    c.m.__fireEvent("TRADE_SKILL_DATA_SOURCE_CHANGED")
    assertTrue(NS.ReagentBadges:IsAttached(), "attached on the retry")
    assertEqual(#P.callbacks, 1, "one callback")
    c.done()
end)

test("reagent badges: a refresh is one badges bracket", function()
    -- red under: a refresh outside its perf bracket
    local c, P = setup()
    local NS = c.NS
    local seen, realNote = {}, NS.Perf.Note
    NS.Perf.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    NS.Perf.on = true
    P.slot(I.bar)
    P.select(I.dagger)
    NS.Perf.on = false
    NS.Perf.Note = realNote
    assertTrue((seen.badges or 0) >= 1, "badges was never reached")
    c.done()
end)

test("reagent badges: the probe records the first slot's fields", function()
    -- red under: the slot fields the badges anchor to and read left out of `/tc probe` (carry-over 5)
    local c, P = setup()
    P.slot(I.bar)
    P.select(I.dagger)
    local text = table.concat(c.NS.Probe.Lines(), "\n")
    -- (the kit's frames answer every unknown key with a function, so Button reads "function" here)
    assertTrue(text:find(c.NS.L["Reagent slot fields"] .. ": Name=table, Button=", 1, true) ~= nil, text)
    assertTrue(text:find("GetReagentSlotSchematic=function", 1, true) ~= nil, text)
    c.done()
end)

test("reagent badges: Show source badges hides the badges at once and brings them back; the two buttons stay", function()
    -- red under: no setting (the 2026-12-30 settings review, D-5), the buttons hidden with the badges, a change
    -- that waits for the next recipe, a profile switch that keeps the old answer, or ForeverDB asked for
    -- by badges that are not drawn
    local c, P = setup({ noLoad = true })
    local NS = c.NS
    local row = NS.FindSchemaRow("list.badges")
    assertTrue(row ~= nil and row.default == true, "on by default")
    local herb = P.slot(I.herb)
    P.select(I.dagger)
    assertTrue(badge(c, herb) ~= nil, "a badge, as before")
    local tree, shop = NS.ReagentBadges.Buttons()
    NS.SetByPath("list.badges", false)
    assertEqual(badge(c, herb), nil, "gone at once")
    assertTrue(tree:IsShown() and shop:IsShown(), "the buttons stay")
    local asked, request = 0, NS.Classify.RequestSources
    NS.Classify.RequestSources = function(...) asked = asked + 1 return request(...) end
    P.select(I.potion)
    assertEqual(badge(c, herb), nil, "and none on the next recipe")
    assertEqual(asked, 0, "ForeverDB is not asked for")
    NS.Classify.RequestSources = request
    assertEqual(NS.ReagentBadges.Current(), I.potion, "the buttons follow the recipe")
    NS.SetByPath("list.badges", true)
    assertTrue(badge(c, herb) ~= nil, "back at once")
    NS.SetByPath("list.badges", false)
    NS.db:SetProfile("Other")
    assertTrue(badge(c, herb) ~= nil, "the other profile's own answer")
    c.done()
end)
