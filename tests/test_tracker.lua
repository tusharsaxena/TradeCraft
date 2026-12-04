-- tests/test_tracker.lua — the recipe tracker (the plan's M7): NS.Tracker (modules/Tracker.lua), the
-- per-character list of tracked recipes xN fed by TRACK_ADD, each recipe's leaf progress (have/need
-- per gathered, vendor or capped leaf of its Recipe tree), the movable, lockable list and the one toast
-- (LibKa0s-Toast-1.0) when a tracked recipe becomes craftable.
--
-- Built on the data core's fixture (tests/datacore_env.lua) and, where a case reads kinds, the
-- ForeverDB fake. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local KIT = 990950

local function setup(opts)
    opts = opts or {}
    local recipes = MR.fixture()
    -- ore x3 (a vendor mat once ForeverDB is loaded) and herb x2 (gathered)
    recipes[KIT] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
        reagents = { [F.ore] = 3, [I.herb] = 2 } }
    local c = Core.new(T, { recipes = recipes, mock = function(m)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return "Fixture " .. tostring(id) end
    end })
    if opts.preset then
        c.fdb = FDBK.install(c.m, { preset = opts.preset, client = "forever" })
        c.NS.Classify:LoadSources()
    end
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    c.changed = 0
    local target = c.NS.NewBusTarget()
    target:RegisterMessage(c.NS.MSG.TRACK_CHANGED, function() c.changed = c.changed + 1 end)
    -- Count the toasts shown (the instance's Show, wrapped).
    c.toasts = 0
    local toast = c.NS.Tracker:ToastObject()
    if toast then
        local real = toast.Show
        toast.Show = function(self, ...)
            c.toasts = c.toasts + 1
            return real(self, ...)
        end
    end
    function c.leaf(recipeID, itemID)
        for _, l in ipairs(c.NS.Tracker:Progress(recipeID)) do if l.itemID == itemID then return l end end
    end
    function c.done()
        if c.fdb then c.fdb.restore() end
        c.fake.restore()
    end
    return c
end

test("tracker: Add, the per-character list and TRACK_CHANGED", function()
    local c = setup()
    c.NS.Tracker:Add(I.dagger, 2)
    local list = c.NS.Tracker:List()
    assertEqual(#list, 1)
    assertEqual(list[1].recipeID, I.dagger)
    assertEqual(list[1].qty, 2)
    assertEqual(c.changed, 1)
    c.NS.Tracker:Add(I.dagger, 5)
    assertEqual(#c.NS.Tracker:List(), 1, "tracking it again sets the count")
    assertEqual(c.NS.Tracker:List()[1].qty, 5)
    assertTrue(c.NS.db.char.tracked == c.NS.Tracker:List(), "kept per character")
    c.NS.Tracker:Remove(I.dagger)
    assertEqual(#c.NS.Tracker:List(), 0)
    assertEqual(c.changed, 3)
    c.done()
end)

test("tracker: TRACK_ADD from the tree footer tracks through the bus", function()
    local c = setup()
    c.NS.bus:SendMessage(c.NS.MSG.TRACK_ADD, I.dagger, 3)
    assertEqual(c.NS.Tracker:List()[1].qty, 3)
    assertTrue(c.NS.Tracker.IsShown(), "the list shows with something tracked")
    c.NS.Tracker:Remove(I.dagger)
    assertFalse(c.NS.Tracker.IsShown(), "and goes with the last one")
    c.done()
end)

test("tracker: progress reads the leaves, sub-recipes expanded", function()
    -- red under: the crafted bar listed as a leaf while short, or a qty that does not scale
    local c = setup()
    c.learn(I.smelt)   -- an unlearned maker is a leaf (the shopping list's rule, review F-002)
    c.bags[I.ore] = 1
    c.NS.Tracker:Add(I.dagger, 2)
    assertEqual(c.leaf(I.dagger, I.bar), nil, "the short bar expands into its ore")
    local ore = c.leaf(I.dagger, I.ore)
    assertEqual(ore.need, 4, "two daggers: four bars of one ore each")
    assertEqual(ore.have, 1)
    local herb = c.leaf(I.dagger, I.herb)
    assertEqual(herb.need, 2)
    assertEqual(herb.kind, "gathered")
    c.done()
end)

test("tracker: a held crafted reagent is one satisfied leaf", function()
    local c = setup()
    c.bags[I.bar] = 4
    c.NS.Tracker:Add(I.dagger, 2)
    local bar = c.leaf(I.dagger, I.bar)
    assertEqual(bar.have, 4)
    assertEqual(bar.need, 4)
    assertEqual(c.leaf(I.dagger, I.ore), nil, "a held bar lists no ore")
    c.done()
end)

test("tracker: kinds come from the classification", function()
    local c = setup({ preset = "present" })
    c.NS.Tracker:Add(KIT, 1)
    assertEqual(c.leaf(KIT, F.ore).kind, "vendor")
    assertEqual(c.leaf(KIT, I.herb).kind, "gathered")
    c.done()
end)

test("tracker progress and toast once", function()
    -- red under: a toast on every bag update while craftable, none after it was lost and won back,
    -- or a toast for a recipe still short
    local c = setup()
    c.NS.Tracker:Add(I.dagger, 1)
    assertEqual(c.toasts, 0, "short: no toast")
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    c.bump()
    assertEqual(c.toasts, 1, "craftable: one toast")
    c.bump()
    c.bump()
    assertEqual(c.toasts, 1, "still one")
    c.bags[I.herb] = 0
    c.bump()
    c.bags[I.herb] = 1
    c.bump()
    assertEqual(c.toasts, 2, "lost and won back: a second toast")
    c.done()
end)

test("tracker: craftable through known sub-recipes counts", function()
    local c = setup()
    c.learn(I.smelt)
    c.bags[I.ore], c.bags[I.herb] = 2, 1
    c.NS.Tracker:Add(I.dagger, 1)
    assertEqual(c.toasts, 1, "two ore smelt into the two bars")
    c.done()
end)

test("tracker: x3 with one direct craft and a known sub-recipe for the rest toasts", function()
    -- red under: the ready check reading now + Evaluate's extra, which is 0 once the bags make one
    local c = setup()
    c.learn(I.smelt)
    c.bags[I.bar], c.bags[I.herb], c.bags[I.ore] = 2, 3, 4
    c.NS.Tracker:Add(I.dagger, 3)
    assertEqual(c.toasts, 1, "one dagger from the bars, two from smelted ore")
    c.done()
end)

test("tracker: tracker.toast off shows no toast", function()
    local c = setup()
    c.NS.SetByPath("tracker.toast", false)
    c.bags[I.bar], c.bags[I.herb] = 2, 1
    c.NS.Tracker:Add(I.dagger, 1)
    assertEqual(c.toasts, 0)
    c.done()
end)

test("tracker: one header per recipe and one bar per leaf", function()
    local c = setup()
    c.bags[I.herb] = 3
    c.NS.Tracker:Add(I.dagger, 1)
    c.NS.Tracker:Add(I.potion, 1)
    local rows = c.NS.Tracker.Rows()
    local headers, bars = 0, 0
    for _, r in ipairs(rows) do
        local info = c.NS.Tracker.Info(r)
        if info.kind == "header" then headers = headers + 1 else bars = bars + 1 end
    end
    assertEqual(headers, 2)
    assertEqual(bars, #c.NS.Tracker:Progress(I.dagger) + #c.NS.Tracker:Progress(I.potion))
    local first = rows[1]
    assertEqual(first.label:GetText(), c.NS.L["%s ×%d"]:format("Fixture Dagger", 1))
    c.done()
end)

test("tracker: movable while unlocked, held while locked", function()
    local c = setup()
    c.NS.Tracker:Add(I.dagger, 1)
    local f = c.NS.Tracker.Frame()
    local moved = 0
    rawset(f, "StartMoving", function() moved = moved + 1 end)
    f.header:__fire("OnDragStart")
    assertEqual(moved, 1, "unlocked by default")
    c.NS.Tracker.SetLocked(true)
    f.header:__fire("OnDragStart")
    assertEqual(moved, 1, "locked")
    assertTrue(c.NS.GetSetting("tracker.locked"), "the lock is the tracker.locked row")
    assertEqual(c.NS.db.char.trackerLocked, nil, "no per-character lock beside the row")
    c.NS.SetByPath("tracker.locked", false)
    f.header:__fire("OnDragStart")
    assertEqual(moved, 2, "the row unlocks it too")
    c.done()
end)

test("tracker: a profile switch repaints the lock mark", function()
    -- red under: reloadProfile without NS.Tracker.Refresh (the row's onChange never runs on a
    -- switch, copy or reset, so the mark keeps the old profile's state)
    local c = setup()
    local db = c.NS.db
    -- both profiles past the first-run skin picker, whose test-mode preview would repaint the
    -- tracker on its own and hide the gap
    c.NS.SetByPath("skin.pickerSeen", true)
    db:SetProfile("Locked")
    c.NS.SetByPath("skin.pickerSeen", true)
    c.NS.SetByPath("tracker.locked", true)
    db:SetProfile("Default")
    c.NS.Tracker:Add(I.dagger, 1)
    local icon = c.NS.Tracker.Frame().lock.icon
    assertEqual(icon:GetTexture(), c.NS.Icon("unlock"), "unlocked in Default")
    db:SetProfile("Locked")
    assertEqual(icon:GetTexture(), c.NS.Icon("lock"), "the switch repainted the mark")
    db:SetProfile("Default")
    assertEqual(icon:GetTexture(), c.NS.Icon("unlock"), "and back")
    c.done()
end)

test("tracker: an item whose load failed reads Unknown item", function()
    local c = setup()
    local names = {}
    c.m.C_Item.GetItemNameByID = function(id) return names[id] end
    c.m.C_Item.RequestLoadItemDataByID = function() end
    c.NS.TreeModel:MarkFailed(I.herb)
    c.NS.Tracker:Add(I.dagger, 1)
    local seen
    for _, r in ipairs(c.NS.Tracker.Rows()) do
        local info = c.NS.Tracker.Info(r)
        if info.kind == "leaf" and info.itemID == I.herb then seen = r end
    end
    assertTrue(seen ~= nil, "the herb leaf")
    assertTrue(seen.label:GetText():find(c.NS.L["Unknown item %d"]:format(I.herb), 1, true) ~= nil,
        seen.label:GetText())
    c.done()
end)

test("tracker: a bag change re-checks inside the tracker bracket", function()
    local c = setup()
    c.NS.Tracker:Add(I.dagger, 1)
    local P, seen, realNote = c.NS.Perf, {}, c.NS.Perf.Note
    P.Note = function(key) seen[key] = (seen[key] or 0) + 1 end
    P.on = true
    c.bump()
    P.on = false
    P.Note = realNote
    assertTrue((seen.tracker or 0) >= 1, "tracker was never reached")
    c.done()
end)

test("tracker: the list and its toast come down with the addon", function()
    local c = setup()
    c.NS.Tracker:Add(I.dagger, 1)
    c.NS.SetByPath("enabled", false)
    assertFalse(c.NS.Tracker.IsShown())
    c.NS.SetByPath("enabled", true)
    assertTrue(c.NS.Tracker.IsShown(), "back with the stand-up")
    c.done()
end)

test("tracker: uncached item", function()
    -- Review Focus 2: a placeholder, one request, one repaint on ITEM_DATA_LOAD_RESULT, no error
    local c = setup()
    local names, asked = {}, {}
    c.m.C_Item.GetItemNameByID = function(id) return names[id] end
    c.m.C_Item.RequestLoadItemDataByID = function(id) asked[#asked + 1] = id end
    c.NS.Tracker:Add(I.dagger, 1)
    local function herbLine()
        for _, r in ipairs(c.NS.Tracker.Rows()) do
            local info = c.NS.Tracker.Info(r)
            if info.kind == "leaf" and info.itemID == I.herb then return r.label:GetText() end
        end
    end
    assertTrue(herbLine():find(c.NS.L["Loading item %d"]:format(I.herb), 1, true) ~= nil, herbLine())
    local n = 0
    for _, id in ipairs(asked) do if id == I.herb then n = n + 1 end end
    assertEqual(n, 1, "asked for once")
    names[I.herb] = "Fixture Herb"
    c.m.__fireEvent("ITEM_DATA_LOAD_RESULT", I.herb, true)
    c.m.__fireTimers()
    assertTrue(herbLine():find("Fixture Herb", 1, true) ~= nil, "repainted with the name")
    c.m.__fireEvent("ITEM_DATA_LOAD_RESULT", I.vial, false)
    c.m.__fireTimers()
    c.done()
end)
