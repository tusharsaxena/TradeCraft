-- tests/test_tooltip.lua — NS.Tooltip (modules/Tooltip.lua, the plan's M7): the TradeCraft block on
-- an item tooltip, written through LibKa0s-TooltipBlock-1.0's post call (TooltipDataProcessor) or the
-- GameTooltip OnTooltipSetItem fallback. A hover never loads ForeverDB, a forbidden tooltip or a
-- secret item id is left alone, and combat keeps it to the cheap lines. Since the window redo's R3
-- (its spec 6) the block is at most two lines elsewhere (the source and best spot, then "Used in N of
-- your recipes"; no brand, no Hold Shift line, no recipe names) and never on our own surfaces.
--
-- The tooltip is a kit frame with recording AddLine / AddDoubleLine, and TooltipDataProcessor a fake
-- that keeps every post call so a case fires it with the data it wants. Every id is invented
-- (990000+): the kit's recipe fixture and the ForeverDB fake.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local ITEM_TYPE = 0

-- A fake TooltipDataProcessor (`posts` keeps every post call by data type) and modifier keys.
local function client(m, K)
    K.posts = {}
    m.Enum = m.Enum or {}
    m.Enum.TooltipDataType = { Item = ITEM_TYPE, Currency = 5 }
    if not K.noProcessor then
        m.TooltipDataProcessor = {
            AddTooltipPostCall = function(kind, fn)
                K.posts[kind] = K.posts[kind] or {}
                table.insert(K.posts[kind], fn)
            end,
        }
    end
    m.IsShiftKeyDown = function() return K.shift == true end
    m.IsAltKeyDown = function() return false end
    m.IsControlKeyDown = function() return false end
end

-- A tooltip that records its lines; `forbidden` makes IsForbidden answer true.
local function newTip(m, opts)
    opts = opts or {}
    local tip = m.__stubFrame()
    tip.lines = {}
    rawset(tip, "AddLine", function(self, text) self.lines[#self.lines + 1] = text end)
    rawset(tip, "AddDoubleLine", function(self, l, r) self.lines[#self.lines + 1] = l .. " | " .. r end)
    rawset(tip, "NumLines", function(self) return #self.lines end)
    rawset(tip, "IsForbidden", function() return opts.forbidden == true end)
    rawset(tip, "GetName", function() return opts.name or "TradeCraftFixtureTooltip" end)
    rawset(tip, "ClearLines", function(self)
        self.lines = {}
        self:__fire("OnTooltipCleared")
    end)
    return tip
end

local function setup(opts)
    opts = opts or {}
    local K = { noProcessor = opts.noProcessor }
    local c = Core.new(T, { recipes = opts.recipes, inCombat = opts.inCombat, skip = opts.skip, mock = function(m)
        client(m, K)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
    end })
    c.K = K
    if opts.preset then
        c.fdb = FDBK.install(c.m, { preset = opts.preset, client = "forever" })
        if opts.load then c.NS.ForeverDB.Available() end
    end
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    -- The ore stands for a vendor good here (Weak Flux): a gathered category (Ore) would outrank
    -- its unlimited vendor (Classify's order), so it is filed under Parts.
    c.NS.MAT_CATEGORIES[F.ore] = "Parts"
    -- Hover `itemID` on a fresh tooltip (or `tip`) through every item post call; the lines written.
    function c.hover(itemID, tip, data)
        tip = tip or newTip(c.m)
        for _, fn in ipairs(K.posts[ITEM_TYPE] or {}) do fn(tip, data or { id = itemID }) end
        return tip.lines, tip
    end
    function c.has(lines, text)
        for _, l in ipairs(lines) do if l == text then return true end end
        return false
    end
    function c.find(lines, pattern)
        for _, l in ipairs(lines) do if tostring(l):find(pattern, 1, true) then return l end end
        return nil
    end
    function c.done()
        if c.fdb then c.fdb.restore() end
        c.fake.restore()
    end
    return c
end

local L = function(c, key) return c.NS.L[key] end

test("tooltip: the post call is registered once, through TooltipBlock", function()
    local c = setup()
    assertEqual(#(c.K.posts[ITEM_TYPE] or {}), 1, "one item post call")
    c.NS.SetByPath("enabled", false)
    c.NS.SetByPath("enabled", true)
    assertEqual(#c.K.posts[ITEM_TYPE], 1, "a stand-up adds none (a post call cannot be removed)")
    c.done()
end)

test("tooltip never triggers a load", function()
    -- red under: a hover reading ItemSources / Spots before ForeverDB was loaded by the tree or badges
    local c = setup({ preset = "present" })
    c.bags[F.ore] = 3
    local lines = c.hover(F.ore)
    assertEqual(lines[1], L(c, "Sources: open the Recipe tree"), "the not-loaded line first (no brand line)")
    c.K.shift = true
    c.hover(F.ore)
    c.hover(I.herb)
    assertEqual(c.fdb.loads, 0, "no ForeverDB load from any hover")
    assertFalse(c.NS.ForeverDB.IsLoaded())
    c.done()
end)

test("tooltip: IsForbidden skip", function()
    -- red under: AddLine on a forbidden tooltip (the client raises, and it taints the owner)
    local c = setup()
    local tip = newTip(c.m, { forbidden = true })
    local calls = 0
    rawset(tip, "AddLine", function() calls = calls + 1 end)
    rawset(tip, "AddDoubleLine", function() calls = calls + 1 end)
    c.hover(I.herb, tip)
    assertEqual(calls, 0, "nothing written")
    c.done()
end)

test("tooltip: a secret item id is skipped", function()
    local c = setup()
    local lines = c.hover(nil, nil, { id = T.secret(I.herb) })
    assertEqual(#lines, 0, "a secret id is never compared or read")
    c.done()
end)

test("tooltip: elsewhere the block is at most two lines, with no brand line, no Hold Shift line and no recipe names", function()
    -- red under: v0.2.0's block (the brand, the badge, Nearest, Hold Shift, Used in with two names and
    -- Held with the bar category: up to seven lines on every bag hover; the owner found it spammy)
    local recipes = {}
    for i = 1, 3 do
        recipes[990910 + i] = { skillLine = 164, made = 990930 + i, madeMin = 1, madeMax = 1,
            name = "Fixture Ore Use " .. i, reagents = { [F.ore] = 1 } }
    end
    local c = setup({ preset = "present", load = true, recipes = recipes })
    c.learn(990911, 990912)
    c.bags[F.ore] = 5
    local lines = c.hover(F.ore)
    local all = table.concat(lines, "\n")
    assertEqual(#lines, 2, "two lines:\n" .. all)
    local badge = L(c, "%s · %d seller"):format(L(c, "Vendor · %s"):format(c.NS.Format.Money(60)), 1)
    assertEqual(lines[1], L(c, "%s · %s"):format(badge, L(c, "Nearest: %s"):format("Fixture Vendor")),
        "line 1: the source badge and the best spot")
    assertEqual(lines[2], L(c, "Used in %d of your recipes"):format(2), "line 2: the known recipes it is used in")
    assertFalse(c.has(lines, "TradeCraft"), "no brand line")
    assertFalse(c.find(lines, L(c, "Hold Shift for every source")) ~= nil, "no Hold Shift line")
    assertFalse(c.find(lines, "Fixture Ore Use") ~= nil, "no recipe names")
    assertFalse(c.find(lines, "Held:") ~= nil, "no held line")
    -- a reagent of no known recipe: the source line alone
    c.NS.db.char.known[186] = {}
    c.NS.Known:Touch()
    c.NS.Tooltip.Forget()
    local alone = c.hover(F.ore)
    assertEqual(#alone, 1, "no 'Used in 0' line:\n" .. table.concat(alone, "\n"))
    c.done()
end)

test("tooltip: in combat only the cheap lines", function()
    -- red under: ItemSources, RankVendors or Spots read in combat
    local c = setup({ preset = "present", load = true })
    c.bags[F.ore] = 2
    c.m.inCombat = true
    local reads = 0
    local Cl = c.NS.Classify
    local realSources, realRank = Cl.Sources, Cl.RankVendors
    Cl.Sources = function(...) reads = reads + 1 return realSources(...) end
    Cl.RankVendors = function(...) reads = reads + 1 return realRank(...) end
    local lines = c.hover(F.ore)
    Cl.Sources, Cl.RankVendors = realSources, realRank
    assertEqual(reads, 0, "no source read in combat")
    assertFalse(c.find(lines, "Vendor") ~= nil, "no source line in combat")
    assertTrue(#lines <= 2, "two lines at most:\n" .. table.concat(lines, "\n"))
    c.done()
end)

test("tooltip: a crafted item says Crafted from the recipe table without ForeverDB", function()
    local c = setup()
    c.learn(I.dagger)
    local lines = c.hover(I.bar)
    assertEqual(lines[1], L(c, "Crafted"), table.concat(lines, "\n"))
    c.done()
end)

test("tooltip: used in N of your recipes, with no recipe names", function()
    local recipes = {}
    for i = 1, 4 do
        recipes[990900 + i] = { skillLine = 164, made = 990920 + i, madeMin = 1, madeMax = 1,
            name = "Fixture Use " .. i, reagents = { [I.herb] = 1 } }
    end
    local c = setup({ recipes = recipes })
    c.learn(990901, 990902, 990903)
    local lines = c.hover(I.herb)
    assertTrue(c.has(lines, L(c, "Used in %d of your recipes"):format(3)), table.concat(lines, "\n"))
    assertFalse(c.find(lines, "Fixture Use") ~= nil, "no names: " .. table.concat(lines, "\n"))
    c.done()
end)

test("tooltip: Shift still lists every source", function()
    local c = setup({ preset = "present", load = true })
    c.NS.MAT_CATEGORIES[F.blade] = "Parts"
    local short = c.hover(F.blade)
    assertFalse(c.find(short, "Fixture Kobold") ~= nil, "short by default")
    c.K.shift = true
    local long = c.hover(F.blade)
    for _, name in ipairs({ "Fixture Vendor", "Fixture Trainer", "Fixture Gnoll", "Fixture Kobold", "Fixture Crate" }) do
        assertTrue(c.find(long, name) ~= nil, "lists " .. name .. ":\n" .. table.concat(long, "\n"))
    end
    assertFalse(c.has(long, "TradeCraft"), "no brand line under Shift either")
    c.NS.SetByPath("tooltip.shiftDetail", false)
    local off = c.hover(F.blade)
    assertFalse(c.find(off, "Fixture Kobold") ~= nil, "Shift detail off")
    c.done()
end)

test("tooltip: a gathered item's line carries its auction price as AH coins, a vendor item's never (R8-TC1)", function()
    -- red under: no auction price on the Gathered line, a price with no "AH" mark, a placeholder with no
    -- scan, or an auction price on a vendor good
    local c = setup({ preset = "present", load = true })
    c.m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    c.m.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(_, id)
        return (id == I.herb and 89) or (id == F.ore and 999) or nil
    end } } }
    local ah = " · " .. L(c, "AH %s"):format("<coins 89>")
    local herb = c.hover(I.herb)
    assertTrue(herb[1] ~= nil and herb[1]:sub(-#ah) == ah, "the gathered line ends in AH <coins>:\n" .. table.concat(herb, "\n"))
    assertTrue(herb[1]:find(L(c, "Gathered · %s"):format(""), 1, true) == 1, "it is the Gathered line")
    local ore = c.hover(F.ore)
    assertFalse(c.find(ore, L(c, "AH %s"):format("")) ~= nil, "a vendor good: no AH price:\n" .. table.concat(ore, "\n"))
    c.m.Auctionator = nil
    c.NS.Tooltip.Forget()
    local bare = c.hover(I.herb)
    assertFalse(c.find(bare, L(c, "AH %s"):format("")) ~= nil, "no scan: no AH part")
    c.done()
end)

test("tooltip: a vendor's price is drawn in coins, on the badge line and under Shift (SIM TS-6)", function()
    -- red under: NS.Format.Money ("60c") in badgeText or sourceText, beside the badges' and the cards' coins
    local c = setup({ preset = "present", load = true })
    c.m.C_CurrencyInfo = { GetCoinTextureString = function(n) return "<coins " .. n .. ">" end }
    local short = c.hover(F.ore)
    assertTrue(short[1] ~= nil and short[1]:find(L(c, "Vendor · %s"):format("<coins 60>"), 1, true) == 1,
        "the badge line:\n" .. table.concat(short, "\n"))
    c.K.shift = true
    local long = c.hover(F.ore)
    assertTrue(c.find(long, "Fixture Vendor · <coins 60>") ~= nil, "the vendor's line:\n" .. table.concat(long, "\n"))
    c.K.shift = false
    c.done()
end)

test("tooltip: an item that is no mat and no reagent gets no block", function()
    local c = setup({ preset = "present", load = true })
    assertEqual(#c.hover(F.pebble), 0)
    c.done()
end)

test("tooltip: tooltip.enabled off writes nothing", function()
    local c = setup()
    c.NS.SetByPath("tooltip.enabled", false)
    assertEqual(#c.hover(I.herb), 0, "tooltip.enabled off")
    assertEqual(#c.hover(I.herb, nil, nil), 0, "and again (no memo hit writes either)")
    c.NS.SetByPath("tooltip.enabled", true)
    c.NS.SetByPath("enabled", false)
    assertEqual(#c.hover(I.herb), 0, "stood down")
    c.NS.SetByPath("enabled", true)
    assertTrue(#c.hover(I.herb) > 0, "back")
    c.done()
end)

test("tooltip: falls back to OnTooltipSetItem without TooltipDataProcessor", function()
    local c = setup({ noProcessor = true })
    local gt = c.m.GameTooltip
    local tip = newTip(c.m)
    rawset(tip, "GetItem", function() return "Fixture Herb", "|cffffffff|Hitem:" .. I.herb .. "::::::::|h[Fixture Herb]|h|r" end)
    -- the module hooked GameTooltip at stand-up; hand its hook our recording tooltip
    local hook = gt:GetScript("OnTooltipSetItem")
    assertTrue(type(hook) == "function", "OnTooltipSetItem hooked")
    hook(tip)
    assertEqual(tip.lines[1], L(c, "Sources: open the Recipe tree"), table.concat(tip.lines, "\n"))
    c.NS.SetByPath("enabled", false)
    c.NS.SetByPath("enabled", true)
    local again = newTip(c.m)
    rawset(again, "GetItem", function() return nil, nil end)
    gt:GetScript("OnTooltipSetItem")(again)
    assertEqual(#again.lines, 0, "no item, no block")
    c.done()
end)

test("tooltip: ForeverDB missing, failing or reshaped falls back and raises nothing", function()
    -- Review Focus 5: the recipe table's lines and the pointer to the tree, for every preset
    for _, preset in ipairs({ "missing", "loadfails", "reshaped" }) do
        local c = setup({ preset = preset, load = true })
        local lines = c.hover(I.herb)
        assertEqual(lines[1], L(c, "Sources: open the Recipe tree"), preset .. ":\n" .. table.concat(lines, "\n"))
        c.done()
    end
end)

test("tooltip: refills of one item build its lines once, ranking the vendors once", function()
    -- red under: no memo (the client refills a hovered tooltip about five times a second), or a
    -- RankVendors call for the badge and another for the Nearest line
    local c = setup({ preset = "present", load = true })
    local Cl = c.NS.Classify
    local realSources, realRank = Cl.Sources, Cl.RankVendors
    local sources, ranks = 0, 0
    Cl.Sources = function(...) sources = sources + 1 return realSources(...) end
    Cl.RankVendors = function(...) ranks = ranks + 1 return realRank(...) end
    for _ = 1, 6 do c.hover(F.ore) end
    assertEqual(sources, 1, "Sources once for six fills")
    assertEqual(ranks, 1, "RankVendors once for six fills")
    c.bags[F.ore] = 4
    c.bump()
    c.hover(F.ore)
    assertEqual(sources, 1, "a bag change rebuilds nothing (the block has no held line)")
    c.m.__fireEvent("ZONE_CHANGED_NEW_AREA")
    c.hover(F.ore)
    assertEqual(sources, 2, "a zone change rebuilds (the Nearest line)")
    Cl.Sources, Cl.RankVendors = realSources, realRank
    c.done()
end)

test("tooltip: no first recipe-index build inside combat", function()
    -- red under: ByReagent / ByMade read from a combat fill before anything built the index
    local c = setup({ inCombat = true })
    local R = c.NS.Recipes
    local realBy, realMade, reads = R.ByReagent, R.ByMade, 0
    R.ByReagent = function(...) reads = reads + 1 return realBy(...) end
    R.ByMade = function(...) reads = reads + 1 return realMade(...) end
    local lines = c.hover(I.herb)
    assertEqual(reads, 0, "no index read in combat before it is built")
    assertEqual(#lines, 0, "nothing to say yet: no block rather than an empty one")
    c.m.inCombat = false
    c.m.__fireEvent("PLAYER_ENTERING_WORLD")   -- the idle slot's warm-up, out of combat now
    c.m.__fireTimers()
    c.m.__fireTimers()
    c.m.__fireTimers()   -- the stepped build's step (LibKa0s#158)
    assertTrue(c.NS.Tooltip.Indexed(), "the idle slot warmed the index")
    c.m.inCombat = true
    c.NS.Tooltip.Forget()
    reads = 0
    c.hover(I.herb)
    assertTrue(reads > 0, "read once the index is built")
    R.ByReagent, R.ByMade = realBy, realMade
    c.done()
end)

-- PL-R-TradeCraft STEP + IDLE (performance-§13/§14): the warm is idle work, never in the login frame
-- or the one after it.
test("tooltip: the recipe index warms in the idle slot after the loading screen, never on the stand-up's next frame", function()
    -- red under: the old ScheduleTimer(warm, 0) (the index built in the frame after login, 6.9 ms
    -- offline and 1.1 MB), or no warm at all
    local c = setup()
    c.m.__fireTimers()
    c.m.__fireTimers()
    assertFalse(c.NS.Tooltip.Indexed(), "nothing built before the idle moment")
    local S = c.m.LibStub("LibKa0s-Stepper-1.0")
    assertEqual(S.IdleState("Ka0s TradeCraft: recipe index"), "queued", "queued for the idle slot")
    c.m.__fireEvent("PLAYER_ENTERING_WORLD")
    c.m.__fireTimers()   -- the idle moment's timer
    c.m.__fireTimers()   -- the job's own frame: it starts the stepped build (LibKa0s#158)
    c.m.__fireTimers()   -- the build's step, a frame of its own
    assertTrue(c.NS.Tooltip.Indexed(), "built in the idle slot")
    assertEqual(S.IdleState("Ka0s TradeCraft: recipe index"), "done")
    c.done()
end)

-- PL-R-TradeCraft review: an idle job spent while the addon was stood down built nothing, and the
-- spent key made every later stand-up's WhenIdle a no-op, so the index stayed unbuilt all session.
test("tooltip: a warm spent while stood down is queued again at the next stand-up", function()
    -- red under: one fixed WhenIdle key (spent with nothing built), so no later stand-up warms
    local c = setup()
    local NS = c.NS
    NS.Lifecycle:Hold(NS.HOLD_PERF)   -- stood down before the idle moment
    c.m.__fireEvent("PLAYER_ENTERING_WORLD")
    c.m.__fireTimers()
    c.m.__fireTimers()
    assertFalse(NS.Tooltip.Indexed(), "a stood-down warm builds nothing")
    NS.Lifecycle:Release(NS.HOLD_PERF)
    for _ = 1, 4 do c.m.__now = (c.m.__now or 0) + 6; c.m.__fireTimers() end
    assertTrue(NS.Tooltip.Indexed(), "the next stand-up warmed the index in the idle slot")
    c.done()
end)

test("tooltip: library-absent fallback skips comparison tooltips", function()
    local c = setup({ noProcessor = true, skip = { "libs/LibKa0s/TooltipBlock.lua" } })
    local hook = c.m.GameTooltip:GetScript("OnTooltipSetItem")
    assertTrue(type(hook) == "function", "OnTooltipSetItem hooked")
    local link = "|cffffffff|Hitem:" .. I.herb .. "::::::::|h[Fixture Herb]|h|r"
    local cmp = newTip(c.m, { name = "ShoppingTooltip1" })
    rawset(cmp, "GetItem", function() return "Fixture Herb", link end)
    hook(cmp)
    assertEqual(#cmp.lines, 0, "nothing on a comparison tooltip")
    local tip = newTip(c.m)
    rawset(tip, "GetItem", function() return "Fixture Herb", link end)
    hook(tip)
    assertEqual(tip.lines[1], L(c, "Sources: open the Recipe tree"), table.concat(tip.lines, "\n"))
    c.done()
end)


-- GameTooltip as the client fills it: SetItemByID clears the lines, writes the item's name and runs
-- every item post call (TooltipDataProcessor) or its OnTooltipSetItem script (the fallback).
local function gameTip(c)
    local gt, current = c.m.GameTooltip, nil
    gt.lines = {}
    rawset(gt, "AddLine", function(self, text) self.lines[#self.lines + 1] = text end)
    rawset(gt, "AddDoubleLine", function(self, l, r) self.lines[#self.lines + 1] = l .. " | " .. r end)
    rawset(gt, "SetText", function(self, text) self.lines = { text } end)
    rawset(gt, "NumLines", function(self) return #self.lines end)
    rawset(gt, "IsForbidden", function() return false end)
    rawset(gt, "GetName", function() return "GameTooltip" end)
    rawset(gt, "SetOwner", function(self, owner) self.__owner = owner end)
    rawset(gt, "GetOwner", function(self) return self.__owner end)
    rawset(gt, "IsOwned", function(self, owner) return self.__owner == owner end)
    rawset(gt, "GetItem", function()
        if current then return "Fixture Herb", "|cffffffff|Hitem:" .. current .. "::::::::|h[Fixture Herb]|h|r" end
    end)
    rawset(gt, "SetItemByID", function(self, id)
        self.lines, current = { "Fixture " .. id }, id
        for _, fn in ipairs(c.K.posts[ITEM_TYPE] or {}) do fn(self, { id = id }) end
        local hook = self:GetScript("OnTooltipSetItem")
        if hook then hook(self) end
    end)
    return gt
end

-- An own surface's extras: the need line, then one hint line.
local function surfaceExtras(c)
    return function()
        return { { left = "Need 2 · Have 0", token = "gtip.value" },
                 { left = c.NS.L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"], token = "gtip.muted",
                   wrap = false } }
    end
end

test("tooltip: TradeCraft's own surfaces get the item tooltip with no TradeCraft block, then the need line, then one hint line", function()
    -- red under: v0.2.0's ShowItem, which let the block write into our own rows' and slots' tooltips
    -- (the card already says all of it), or a client refresh that brings the block back
    local c = setup()
    local gt = gameTip(c)
    local el = c.m.__stubFrame()
    assertTrue(c.NS.Tooltip.ShowItem(el, I.herb, surfaceExtras(c)), "shown")
    local want = { "Fixture " .. I.herb, "Need 2 · Have 0",
                   L(c, "Ctrl-click: where it's used · Shift-click: link · Right-click: menu") }
    assertEqual(table.concat(gt.lines, "\n"), table.concat(want, "\n"), "the item, the need, one hint")
    assertFalse(c.NS.Tooltip.WroteBlock(gt, I.herb), "no block on it")
    gt:SetItemByID(I.herb)   -- the client's own refresh under a still pointer
    assertEqual(table.concat(gt.lines, "\n"), table.concat(want, "\n"), "a refresh brings no block back")
    c.NS.Tooltip.HideItem(el)
    gt:SetOwner(c.m.__stubFrame())   -- a bag slot now owns it
    gt:SetItemByID(I.herb)
    assertEqual(gt.lines[2], L(c, "Sources: open the Recipe tree"), "elsewhere the block is back")
    c.done()
end)

test("tooltip: without TooltipBlock our own surfaces get no block either", function()
    -- red under: the OnTooltipSetItem fallback writing the block into our own tooltip
    local c = setup({ noProcessor = true, skip = { "libs/LibKa0s/TooltipBlock.lua" } })
    local gt = gameTip(c)
    local el = c.m.__stubFrame()
    assertTrue(c.NS.Tooltip.ShowItem(el, I.herb, surfaceExtras(c)), "shown")
    assertEqual(#gt.lines, 3, table.concat(gt.lines, "\n"))
    assertEqual(gt.lines[2], "Need 2 · Have 0", "the need straight after the item")
    assertFalse(c.NS.Tooltip.WroteBlock(gt, I.herb), "no block")
    c.NS.Tooltip.HideItem(el)
    gt:SetOwner(c.m.__stubFrame())
    gt:SetItemByID(I.herb)
    assertTrue(c.NS.Tooltip.WroteBlock(gt, I.herb), "the fallback still writes elsewhere")
    c.done()
end)

test("tooltip: tooltip.enabled off leaves our own surfaces' lines in place", function()
    local c = setup()
    local gt = gameTip(c)
    c.NS.SetByPath("tooltip.enabled", false)
    c.NS.Tooltip.ShowItem(c.m.__stubFrame(), I.herb, surfaceExtras(c))
    assertEqual(#gt.lines, 3, "the item, the need, one hint: " .. table.concat(gt.lines, "\n"))
    c.done()
end)

test("tooltip: a fill is one tooltip bracket", function()
    local c = setup()
    local P, seen, realNote = c.NS.Perf, {}, c.NS.Perf.Note
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = true
    c.hover(I.herb)
    P.on = false
    P.Note = realNote
    assertTrue((seen.tooltip or 0) >= 1, "tooltip was never reached")
    c.done()
end)

test("tooltip: the block is written by the library's line roles, a badge keeping its meaning color (LibKa0s#142)", function()
    -- red under: AppendRows with a token per line (no roles), a badge that lost its kind's color, or the
    -- Shift list and its overflow in the body role
    local c = setup({ preset = "present", load = true })
    local B = c.m.LibStub("LibKa0s-TooltipBlock-1.0").__blockMeta.__index
    local real, got = B.AppendRoles, {}
    B.AppendRoles = function(self, tip, rows, opts, n)
        got = {}
        for i = 1, n do
            local r = rows[i]
            got[i] = { role = r.role, left = r.left, lt = r.lt, colored = r.lr ~= nil }
        end
        return real(self, tip, rows, opts, n)
    end
    c.NS.MAT_CATEGORIES[F.blade] = "Parts"
    c.hover(F.ore)
    assertTrue(#got >= 1, "written through AppendRoles")
    assertEqual(got[1].role, "row", "line 1 is a row")
    assertTrue(got[1].colored, "the vendor badge keeps its meaning color")
    assertEqual(got[1].lt, nil, "no per-line token over the role")
    c.K.shift = true
    c.NS.Tooltip.Forget()
    c.hover(F.blade)
    local subrows = 0
    for i = 2, #got do if got[i].role == "subrow" then subrows = subrows + 1 end end
    assertEqual(subrows, #got - 1, "every listed source is a subrow")
    B.AppendRoles = real
    c.done()
    c = setup()
    B = c.m.LibStub("LibKa0s-TooltipBlock-1.0").__blockMeta.__index
    real = B.AppendRoles
    B.AppendRoles = function(self, tip, rows, opts, n)
        got = {}
        for i = 1, n do got[i] = { role = rows[i].role, left = rows[i].left } end
        return real(self, tip, rows, opts, n)
    end
    c.hover(I.herb)
    assertEqual(got[1].left, L(c, "Sources: open the Recipe tree"))
    assertEqual(got[1].role, "note", "where to look is a note")
    B.AppendRoles = real
    c.done()
end)

test("tooltip: the idle warm builds the recipe index stepped, never in the job's frame, and the stand-down cancels it (LibKa0s#158)", function()
    -- red under: the old one-call warm (NS.Recipes.Count in the idle job's frame: 6.9 ms offline, the
    -- recorded performance.md deviation), or a stepper left running on a stood-down addon
    local c = setup()
    local R = c.NS.Recipes
    local starts, counts = {}, 0
    local realStart, realCount = R.StartIndexing, R.Count
    R.StartIndexing = function(d) starts[#starts + 1] = d return realStart(d) end
    R.Count = function(...) counts = counts + 1 return realCount(...) end
    c.m.__fireEvent("PLAYER_ENTERING_WORLD")
    local frames = 0
    while #starts == 0 and frames < 4 do c.m.__fireTimers(); frames = frames + 1 end
    assertEqual(#starts, 1, "the warm starts the library's stepped build")
    assertEqual(counts, 0, "no one-call build in the job's frame")
    assertTrue(starts[1].lifecycle == c.NS.Lifecycle, "held by the addon's lifecycle latch")
    assertEqual((R.IndexReady()), false, "not built in the job's frame")
    c.m.__fireTimers()
    assertTrue((R.IndexReady()), "built by the steps")
    assertTrue(c.NS.Tooltip.Indexed(), "and the tooltip knows")
    R.StartIndexing, R.Count = realStart, realCount
    c.done()
    -- the stand-down cancels a build under way; the stand-up goes on with it
    c = setup()
    R = c.NS.Recipes
    local made
    realStart = R.StartIndexing
    R.StartIndexing = function(d) made = realStart(d) return made end
    c.m.__fireEvent("PLAYER_ENTERING_WORLD")
    frames = 0
    while made == nil and frames < 4 do c.m.__fireTimers(); frames = frames + 1 end
    assertTrue(made ~= nil and made:IsRunning(), "a build under way")
    c.NS.SetByPath("enabled", false)
    assertFalse(made:IsRunning(), "canceled at the stand-down")
    c.NS.SetByPath("enabled", true)
    for _ = 1, 4 do c.m.__now = (c.m.__now or 0) + 6; c.m.__fireTimers() end
    assertTrue(c.NS.Tooltip.Indexed(), "the next stand-up's warm finished it")
    R.StartIndexing = realStart
    c.done()
end)

test("tooltip: a combat fill reads the index another addon's build made ready (IndexReady, LibKa0s#158)", function()
    -- red under: only our own warm counting as built, so a combat hover says nothing though the
    -- shared index is whole
    local c = setup({ inCombat = true })
    c.NS.Recipes.Count()   -- another host built it
    c.learn(I.dagger)
    local lines = c.hover(I.herb)
    assertTrue(#lines > 0, "the used-in line from the ready index")
    c.done()
end)

test("tooltip: Show where it comes from and Show recipes that use it each pick a line; with both off there is no block", function()
    -- red under: no settings (the 2026-12-30 settings review, D-6), a change that waits for the memo to go, the
    -- Shift list left without its source line, or a test-mode sample that ignores the two
    local c = setup({ preset = "present", load = true, recipes = {
        [990911] = { skillLine = 164, made = 990931, madeMin = 1, madeMax = 1, name = "Fixture Ore Use",
            reagents = { [F.ore] = 1 } } } })
    local NS = c.NS
    c.learn(990911)
    local usedIn = L(c, "Used in %d of your recipes"):format(1)
    local full = c.hover(F.ore)
    assertEqual(#full, 2, "both lines by default")
    for _, path in ipairs({ "tooltip.source", "tooltip.usedIn" }) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil and row.default == true, path .. " starts on")
        assertFalse(row.disabledIf(), path .. " is live with the block on")
    end
    NS.SetByPath("tooltip.source", false)
    local lines = c.hover(F.ore)
    assertEqual(table.concat(lines, "|"), usedIn, "the used-in line alone, at once")
    c.K.shift = true
    assertEqual(table.concat(c.hover(F.ore), "|"), usedIn, "Shift lists no source while the line is off")
    c.K.shift = false
    local shiftRow = NS.FindSchemaRow("tooltip.shiftDetail")
    assertTrue(shiftRow.disabledIf(), "Hold Shift for detail dims with it")
    NS.SetByPath("tooltip.source", true)
    assertFalse(shiftRow.disabledIf())
    NS.SetByPath("tooltip.usedIn", false)
    assertEqual(table.concat(c.hover(F.ore), "|"), full[1], "the source alone")
    NS.SetByPath("tooltip.source", false)
    assertEqual(#c.hover(F.ore), 0, "both off: no block")
    NS.ToggleTestMode()
    local sample
    for id = 1, 30000 do
        if NS.TestMode.TooltipLines(id) then sample = id break end
    end
    assertEqual(#c.hover(sample), 0, "nor in test mode")
    NS.SetByPath("tooltip.usedIn", true)
    assertEqual(#c.hover(sample), 2, "the sample's mark and its used-in line")
    NS.SetByPath("tooltip.source", true)
    assertEqual(#c.hover(sample), 3, "and the source line")
    NS.ToggleTestMode()
    NS.SetByPath("tooltip.enabled", false)
    assertTrue(NS.FindSchemaRow("tooltip.source").disabledIf() and NS.FindSchemaRow("tooltip.usedIn").disabledIf()
        and shiftRow.disabledIf(), "all three dim with the block off")
    c.done()
end)

test("tooltip: the memo keeps one build per item and state, and an item with no block is remembered too", function()
    -- red under: a state left out of the memo's key (a fill answers another state's lines), or a miss
    -- that is built again on every refill (CCN:modules/Tooltip.lua's split)
    local c = setup({ preset = "present" })
    local NS, TT = c.NS, c.NS.Tooltip
    local realLines, builds = TT.Lines, {}
    TT.Lines = function(id, opts)
        builds[#builds + 1] = ("%d:%s:%s"):format(id, tostring(opts.shift == true), tostring(opts.combat == true))
        return realLines(id, opts)
    end
    -- One new build for the state just entered, and none for a second fill in it.
    local function buildsOnce(what, want)
        local before = #builds
        c.hover(F.ore)
        assertEqual(#builds, before + 1, what .. " builds once")
        c.hover(F.ore)
        assertEqual(#builds, before + 1, what .. " answers the memo after")
        assertEqual(builds[#builds], want, what .. " passes its state on")
    end
    local plain = F.ore .. ":false:false"
    TT.Forget()
    buildsOnce("the first fill", plain)
    c.K.shift = true
    buildsOnce("Shift", F.ore .. ":true:false")
    c.K.shift = false
    local realCombat = NS.Compat.InCombatLockdown
    NS.Compat.InCombatLockdown = function() return true end
    buildsOnce("combat", F.ore .. ":false:true")
    NS.Compat.InCombatLockdown = realCombat
    for _, path in ipairs({ "tooltip.shiftDetail", "tooltip.source", "tooltip.usedIn" }) do
        NS.SetByPath(path, false)
        buildsOnce(path .. " off", plain)
        NS.SetByPath(path, true)
    end
    local realLoaded, realTest = NS.ForeverDB.IsLoaded, NS.IsTestMode
    local loaded = realLoaded()
    NS.ForeverDB.IsLoaded = function() return not loaded end
    buildsOnce("ForeverDB's other load state", plain)
    NS.ForeverDB.IsLoaded = realLoaded
    NS.IsTestMode = function() return true end
    buildsOnce("test mode", plain)
    NS.IsTestMode = realTest

    local before = #builds
    c.hover(F.ore)
    assertEqual(#builds, before, "back in the first state: its lines are still kept")
    c.hover(F.pebble)
    assertEqual(#c.hover(F.pebble), 0, "no block for the pebble")
    assertEqual(#builds, before + 1, "and the answer is remembered")
    TT.Lines = realLines
    assertEqual(TT.Lines(nil), nil, "no item, no lines")
    assertEqual(TT.Lines("7"), nil, "nor for an id that is no number")
    c.done()
end)
