-- tests/test_tracker.lua — the recipe tracker (the plan's M7): NS.Tracker (modules/Tracker.lua), the
-- per-character list of tracked recipes xN fed by TRACK_ADD, each recipe's leaf progress (have/need
-- per gathered, vendor or capped leaf of its Recipe tree), the movable, lockable list and the one toast
-- (LibKa0s-Toast-1.0) when a tracked recipe becomes craftable. The window redo's R4 (spec 7): the
-- Ka0s HUD look, a title band `TradeCraft - Tracker` with its marks (NS.TreeChrome.BuildHud), a header
-- band per tracked recipe that folds on its own, and a Character Ledger-style bar per mat.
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
        c.NS.ForeverDB.Available()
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
    assertEqual(first.label:GetText(), "Fixture Dagger", "the band's name")
    assertEqual(first.count:GetText(), c.NS.L["×%d"]:format(1), "and its count at the right")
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
    local lock = c.NS.Tracker.Frame().headerButtons.extras.lock
    assertEqual(lock:GetArt(), "unlock", "unlocked in Default")
    db:SetProfile("Locked")
    assertEqual(lock:GetArt(), "lock", "the switch repainted the mark")
    db:SetProfile("Default")
    assertEqual(lock:GetArt(), "unlock", "and back")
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

-- ── the window redo's R4: the tracker as a Ka0s HUD (spec 7) ────────────────────────────────

-- The band of `recipeID` and the mat rows under it, in screen order.
local function bandOf(c, recipeID)
    local band, leaves = nil, {}
    for _, r in ipairs(c.NS.Tracker.Rows()) do
        local info = c.NS.Tracker.Info(r)
        if info.kind == "header" then
            if band then break end
            if info.recipeID == recipeID then band = r end
        elseif band then
            leaves[#leaves + 1] = r
        end
    end
    return band, leaves
end

local function leafRow(c, itemID)
    for _, r in ipairs(c.NS.Tracker.Rows()) do
        local info = c.NS.Tracker.Info(r)
        if info.kind == "leaf" and info.itemID == itemID then return r end
    end
end

local function near(got, want, what)
    assertTrue(got ~= nil and want ~= nil, what .. ": a color")
    for i = 1, 3 do
        assertTrue(math.abs((got[i] or -1) - (want[i] or -2)) < 1e-6, what)
    end
end

-- The color each bar fill was last handed through NS.Skin.BarTexture (the call site's token).
local function spyBars(NS)
    local real, seen = NS.Skin.BarTexture, setmetatable({}, { __mode = "k" })
    NS.Skin.BarTexture = function(target, r, g, b, a, ...)
        seen[target] = { r, g, b, a }
        return real(target, r, g, b, a, ...)
    end
    return seen, function() NS.Skin.BarTexture = real end
end

test("tracker: a title band TradeCraft - Tracker with lock, minimize, settings and close marks", function()
    -- red under: the old bare "Tracker" header, no title band, no lock or close mark, a lock mark that
    -- writes nothing, or a close that leaves the list up
    local c = setup()
    local NS, L = c.NS, c.NS.L
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    assertEqual(f.title:GetText(), NS.TreeChrome.Title(L["Tracker"]), "TradeCraft - Tracker")
    assertTrue(f.titleBar ~= nil and f.header == f.titleBar, "the title band is the drag strip")
    local hb = f.headerButtons
    assertTrue(hb ~= nil, "the library's header marks")
    -- lock and close (spec 7), with the settings mark the standard owes a non-companion display and
    -- the stock minimize mark inward of it (MIN-TC, ruling D8)
    assertEqual(table.concat(hb.order, ","), "lock,minimize,settings,close")
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.TRACKER, "the tracker's strata, over the tree (round 5b)")
    -- the lock's tooltip under the pointer follows the click (it says what a click does)
    local tip, said = c.m.GameTooltip, nil
    rawset(tip, "SetOwner", function(self, owner) rawset(self, "__owner", owner) end)
    rawset(tip, "IsOwned", function(self, owner) return rawget(self, "__owner") == owner end)
    rawset(tip, "SetText", function(_, words) said = words end)
    hb.extras.lock:__fire("OnEnter")
    assertEqual(said, L["Lock the tracker"], "unlocked: the tooltip offers the lock")
    hb.extras.lock:__fire("OnClick", "LeftButton")
    assertTrue(NS.GetSetting("tracker.locked"), "the lock mark writes tracker.locked")
    assertEqual(hb.extras.lock:GetArt(), "lock", "and shows it")
    assertEqual(said, L["Unlock the tracker"], "the tooltip on screen now offers the unlock")
    hb.extras.lock:__fire("OnLeave")
    hb.extras.lock:__fire("OnClick", "LeftButton")
    assertFalse(NS.GetSetting("tracker.locked"))
    assertEqual(hb.extras.lock:GetArt(), "unlock")
    hb.close:__fire("OnClick", "LeftButton")
    assertFalse(NS.Tracker.IsShown(), "the close mark puts it away")
    c.done()
end)

test("tracker: one header band per tracked recipe, folding on its own", function()
    -- red under: a plain heading line, a band in another fill or text token, or a fold that takes
    -- every recipe's rows with it
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local roles, text = setmetatable({}, { __mode = "k" }), NS.Skin.Text
    NS.Skin.Text = function(fs, role, ...)
        roles[fs] = role
        return text(fs, role, ...)
    end
    NS.Tracker:Add(I.dagger, 2)
    NS.Tracker:Add(I.potion, 1)
    local dagger, daggerLeaves = bandOf(c, I.dagger)
    local potion, potionLeaves = bandOf(c, I.potion)
    assertTrue(dagger ~= nil and potion ~= nil, "a band each")
    assertTrue(#daggerLeaves > 0 and #potionLeaves > 0, "with its mats under it")
    near(rawget(dagger.bg, "__color"), { NS.SkinColor("tc.headerBg") }, "the band fills in tc.headerBg")
    assertEqual(roles[dagger.label], "heading", "the name in the heading token")
    assertEqual(dagger.count:GetText(), L["×%d"]:format(2), "the count at the right")
    assertEqual(dagger.chevron:GetTexture(), NS.Icon("chevron-down"), "open: the chevron points down")
    dagger:__fire("OnClick", "LeftButton")
    dagger, daggerLeaves = bandOf(c, I.dagger)
    potion, potionLeaves = bandOf(c, I.potion)
    assertEqual(#daggerLeaves, 0, "the dagger folds")
    assertTrue(#potionLeaves > 0, "the potion stays open")
    assertEqual(dagger.chevron:GetTexture(), NS.Icon("chevron-right"), "folded: the chevron points right")
    potion:__fire("OnClick", "LeftButton")
    assertEqual(#select(2, bandOf(c, I.potion)), 0, "the potion folds too")
    dagger = bandOf(c, I.dagger)
    dagger:__fire("OnClick", "LeftButton")
    assertTrue(#select(2, bandOf(c, I.dagger)) > 0, "the dagger opens again")
    assertEqual(#select(2, bandOf(c, I.potion)), 0, "the potion stays folded")
    -- only a plain left click folds: a modified click leaves the band as it is
    c.m.IsShiftKeyDown = function() return true end
    bandOf(c, I.dagger):__fire("OnClick", "LeftButton")
    c.m.IsShiftKeyDown = function() return false end
    assertTrue(#select(2, bandOf(c, I.dagger)) > 0, "a Shift-click leaves the dagger open")
    -- untracked and tracked again, the potion comes back open (TRACK-1: it opens on the recipe)
    NS.Tracker:Remove(I.potion)
    NS.Tracker:Add(I.potion, 1)
    assertTrue(#select(2, bandOf(c, I.potion)) > 0, "a re-tracked recipe is open")
    NS.Skin.Text = text
    c.done()
end)

test("tracker: a mat row's bar is trough, fill and centered have / need, in the done color when complete", function()
    -- red under: the thin kind-colored bar, the count on the name line, no trough, or a full bar
    -- still in the in-progress color
    local c = setup()
    local NS, L, TRK = c.NS, c.NS.L, c.NS.Constants.TRACKER
    assertEqual(NS.SKIN_TOKENS["tc.barFill"].follow, "bar.fill")
    assertEqual(NS.SKIN_TOKENS["tc.barTrough"].follow, "bar.bg")
    assertEqual(NS.SKIN_TOKENS["tc.barDone"].follow, "sem.good")
    local fills, restore = spyBars(NS)
    c.bags[I.herb] = 2
    NS.Tracker:Add(I.dagger, 1)
    local short, full = leafRow(c, I.bar), leafRow(c, I.herb)
    assertTrue(short ~= nil and full ~= nil, "a row for the bars and the herb")
    assertEqual(short.label:GetText(), "Fixture " .. I.bar, "the name alone on its line")
    near(rawget(short.bar.trough, "__color"), { NS.SkinColor("tc.barTrough") }, "the trough")
    assertEqual(short.bar.text:GetText(), L["%d / %d"]:format(0, 2), "have / need in the bar")
    assertEqual((short.bar.text:GetPoint(1)), "CENTER", "centered")
    assertFalse(short.bar.fill:IsShown(), "nothing held: no fill")
    assertEqual(full.bar.text:GetText(), L["%d / %d"]:format(1, 1), "capped at the need")
    assertTrue(full.bar.fill:IsShown())
    near(fills[full.bar.fill], { NS.SkinColor("tc.barDone") }, "complete: the done color")
    -- the rows hang from the title bar, inset NS.TreeChrome.TITLE_INSET from each side of the frame
    local trough = TRK.WIDTH - 2 * NS.TreeChrome.TITLE_INSET - 2 * TRK.INSET - 2
    assertEqual(NS.TrackerRows.BarWidth(), trough, "the bar's inner width is its trough's")
    assertEqual(full.bar.fill:GetWidth(), trough, "the whole trough")
    c.bags[I.bar] = 1
    c.bump()
    short = leafRow(c, I.bar)
    assertEqual(short.bar.text:GetText(), L["%d / %d"]:format(1, 2))
    near(fills[short.bar.fill], { NS.SkinColor("tc.barFill") }, "short: the in-progress color")
    assertEqual(short.bar.fill:GetWidth(), trough / 2, "half the trough")
    restore()
    c.done()
end)

test("tracker: a skin switch repaints the bands and bars", function()
    -- Review Focus 1: red under a band, trough or fill painted once at build
    local c = setup()
    local NS = c.NS
    local fills, restore = spyBars(NS)
    c.bags[I.herb], c.bags[I.bar] = 2, 1
    NS.Tracker:Add(I.dagger, 1)
    local band = bandOf(c, I.dagger)
    local short, full = leafRow(c, I.bar), leafRow(c, I.herb)
    local color = NS.Skin.Color
    local probe = { ["tc.headerBg"] = { 0.1, 0.2, 0.3, 0.5 }, ["tc.barTrough"] = { 0.2, 0.3, 0.4, 1 },
                    ["tc.barFill"] = { 0.3, 0.4, 0.5, 1 }, ["tc.barDone"] = { 0.4, 0.5, 0.6, 1 } }
    NS.Skin.Color = function(name, ...)
        local p = probe[name]
        if p then return p[1], p[2], p[3], p[4] end
        return color(name, ...)
    end
    NS.SkinRepaint()
    near(rawget(band.bg, "__color"), probe["tc.headerBg"], "the band")
    near(rawget(short.bar.trough, "__color"), probe["tc.barTrough"], "the trough")
    near(fills[short.bar.fill], probe["tc.barFill"], "the in-progress fill")
    near(fills[full.bar.fill], probe["tc.barDone"], "the done fill")
    NS.Skin.Color = color
    restore()
    c.done()
end)

test("tracker: it updates in combat and takes nothing protected", function()
    -- Review Focus 5: red under a repaint that waits for the end of combat, a fold refused in combat,
    -- or a secure template anywhere in the tracker
    local c = setup()
    local NS, L = c.NS, c.NS.L
    NS.Tracker:Add(I.dagger, 1)
    c.m.inCombat = true
    c.bags[I.herb] = 1
    c.bump()
    assertEqual(leafRow(c, I.herb).bar.text:GetText(), L["%d / %d"]:format(1, 1), "repainted in combat")
    local band = bandOf(c, I.dagger)
    band:__fire("OnClick", "LeftButton")
    assertEqual(#select(2, bandOf(c, I.dagger)), 0, "a band folds in combat")
    NS.Tracker.SetLocked(true)
    assertTrue(NS.GetSetting("tracker.locked"), "the lock works in combat")
    local function walk(frame, depth)
        local tpl = rawget(frame, "__template")
        assertTrue(tpl == nil or not tostring(tpl):find("Secure", 1, true), "no secure template: " .. tostring(tpl))
        if depth > 6 or type(frame.GetChildren) ~= "function" then return end
        for _, child in ipairs({ frame:GetChildren() }) do walk(child, depth + 1) end
    end
    walk(NS.Tracker.Frame(), 0)
    c.m.inCombat = false
    c.done()
end)

test("tracker: its close mark is remembered per character, so a reload does not bring it back", function()
    -- red under: a close that holds for the session only (round 5, the owner: "whenever I do a
    -- /reload the tracker always shows up and I can't find a way to turn this off")
    local c = setup()
    local NS = c.NS
    NS.Tracker:Add(I.dagger, 1)
    assertTrue(NS.Tracker.IsShown(), "precondition: a Track opens it")
    assertEqual(NS.GetSetting("char.trackerOpen"), true, "remembered open")
    NS.Tracker.Frame().chrome.hb.close:__fire("OnClick", "LeftButton")
    assertFalse(NS.Tracker.IsShown(), "the close mark puts it away")
    assertEqual(NS.GetSetting("char.trackerOpen"), false, "and remembers it, for this character")
    assertEqual(NS.db.char.trackerOpen, false, "in the char store")
    assertTrue(NS.db.profile.char == nil, "not in the profile")
    NS.Tracker.Refresh()   -- what a reload's first paint does, with the recipe still tracked
    assertFalse(NS.Tracker.IsShown(), "still away")
    c.done()
end)

test("tracker: with char.trackerOpen false in the store it stays away after a reload; a Track or /tc track opens it and remembers", function()
    -- red under: a session flag the store does not reach
    local c = setup()
    local NS = c.NS
    NS.db.char.tracked = { { recipeID = I.dagger, qty = 1 } }
    NS.db.char.trackerOpen = false
    NS.Tracker.Refresh()
    assertFalse(NS.Tracker.IsShown(), "the stored close holds")
    NS.Tracker.Toggle(true)
    assertTrue(NS.Tracker.IsShown(), "/tc track opens it")
    assertEqual(NS.db.char.trackerOpen, true, "and remembers")
    NS.Tracker.Toggle(false)
    NS.Tracker:Add(I.potion, 2)
    assertTrue(NS.Tracker.IsShown(), "a new Track opens it")
    assertEqual(NS.db.char.trackerOpen, true)
    NS.Tracker.Toggle(false)
    NS.ToggleTestMode()
    assertTrue(NS.Tracker.IsShown(), "test mode shows the sample whatever the row says")
    NS.ToggleTestMode()
    assertFalse(NS.Tracker.IsShown(), "and its end leaves the player's close")
    c.done()
end)

test("tracker: each band's − + × change the crafts and remove, and a control's click does not fold the band", function()
    -- red under: a count that only Track ×N on the tree can change (round 5, the owner)
    local c = setup()
    local NS, TR = c.NS, c.NS.Tracker
    TR:Add(I.dagger, 1)
    local function band() return TR.Rows()[1] end
    local function leaves() return #TR.Rows() - 1 end
    local open = leaves()
    assertTrue(open > 0, "precondition: the band is open")
    for _, k in ipairs({ "minus", "plus", "remove" }) do assertFalse(band()[k]:IsShown(), k .. " hidden at rest") end
    band():__fire("OnEnter")
    assertTrue(band().plus:IsShown(), "shown under the pointer")
    band():__fire("OnLeave")
    assertFalse(band().plus:IsShown(), "gone when it leaves")
    band().plus:__fire("OnClick", "LeftButton")
    assertEqual(TR:List()[1].qty, 2, "+: one more craft")
    assertEqual(band().count:GetText(), NS.L["×%d"]:format(2))
    assertEqual(leaves(), open, "the band stays open")
    band().minus:__fire("OnClick", "LeftButton")
    assertEqual(TR:List()[1].qty, 1, "−: one fewer")
    band().minus:__fire("OnClick", "LeftButton")
    assertEqual(TR:List()[1].qty, 1, "−: never under one")
    band().remove:__fire("OnClick", "LeftButton")
    assertEqual(#TR:List(), 0, "×: no longer tracked")
    c.done()
end)

test("tracker: a band repainted away from the pointer has its controls hidden", function()
    -- red under: a pooled band keeping − + × shown after × on it (the final review's Important 2)
    local c = setup()
    local TR = c.NS.Tracker
    TR:Add(I.dagger, 1)
    local band = TR.Rows()[1]
    band:__fire("OnEnter")
    assertTrue(band.plus:IsShown(), "precondition")
    band.remove:__fire("OnClick", "LeftButton")
    TR:Add(I.potion, 1)                           -- the pooled band comes back
    local again = TR.Rows()[1]
    assertFalse(again.plus:IsShown() or again.minus:IsShown() or again.remove:IsShown(), "repainted at rest")
    c.done()
end)

test("tracker: a Track, − or + lays the list out once", function()
    -- red under: TR:Add repainting through changed() and again through setOpen's Refresh (round 5 review)
    local c = setup()
    local NS = c.NS
    NS.Tracker:Add(I.dagger, 1)
    local real, n = NS.Tracker.Refresh, 0
    NS.Tracker.Refresh = function(...) n = n + 1 return real(...) end
    NS.Tracker:Add(I.dagger, 2)                 -- + on an open list
    assertEqual(n, 1, "an open list: once")
    NS.Tracker.Toggle(false)
    n = 0
    NS.Tracker:Add(I.potion, 1)                 -- a Track that reopens it
    assertEqual(n, 1, "a closed list reopened: once")
    assertTrue(NS.Tracker.IsShown(), "and it shows")
    NS.Tracker.Refresh = real
    c.done()
end)

test("tracker: a drop anchored to another frame saves a point against the screen", function()
    -- red under: char.trackerPoint keeping the relative point of a frame other than UIParent (round 5 review)
    local c = setup()
    local NS = c.NS
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    local other = c.m.CreateFrame("Frame", nil, c.m.UIParent)
    rawset(f, "GetLeft", function() return 900 end)
    rawset(f, "GetTop", function() return 500 end)
    rawset(f, "GetPoint", function() return "TOPLEFT", other, "TOPRIGHT", 4, 0 end)
    f.titleBar:__fire("OnDragStop")
    local p = NS.db.char.trackerPoint
    assertEqual(table.concat({ p[1], p[2], p[3], p[4] }, ","), "TOPLEFT,BOTTOMLEFT,900,500")
    c.done()
end)

test("tracker: drawn above the Recipe tree, docked or floating", function()
    -- red under: the tracker under the floating tree (round 5b, the owner: "raise the strata of the
    -- tracker window to be higher than the recipe tree window"; an accepted deviation)
    local c = setup()
    local NS = c.NS
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.TRACKER, "the tracker's own key")
    assertEqual(NS.Constants.LAYERS.STRATA.TRACKER, "HIGH", "HIGH, the floating tree's strata")
    local raised = 0
    rawset(f, "Raise", function() raised = raised + 1 end)
    NS.RecipeTree.Show()
    NS.RecipeTree.Frame():__fire("OnShow")   -- the client fires the window's OnShow
    assertTrue(raised >= 1, "a tree that shows lifts the tracker back over it")
    c.done()
end)

test("tracker: a Shift left-click on a mat row links (or AH-searches) that mat; a plain click does nothing", function()
    -- red under: mat rows that take no click (the owner, 2026-12-18: Shift-click at the AH)
    local c = setup()
    local NS = c.NS
    local got = {}
    NS.TreeNav.LinkItem = function(id) got[#got + 1] = id return true end
    NS.Tracker:Add(I.dagger, 1)
    local row, item
    for _, r in ipairs(NS.Tracker.Rows()) do
        local info = NS.Tracker.Info(r)
        if info.kind == "leaf" and not row then row, item = r, info.itemID end
    end
    assertTrue(row ~= nil, "a mat row")
    row:__fire("OnMouseUp", "LeftButton")
    assertEqual(#got, 0, "a plain click does nothing")
    c.m.IsShiftKeyDown = function() return true end
    row:__fire("OnMouseUp", "RightButton")
    assertEqual(#got, 0, "a Shift right-click does nothing")
    row:__fire("OnMouseUp", "LeftButton")
    c.m.IsShiftKeyDown = function() return false end
    assertEqual(#got, 1, "a Shift left-click links")
    assertEqual(got[1], item, "that row's mat")
    c.done()
end)

-- PL-R-TradeCraft CACHE (audit row 5): a recheck that moved no tracked leaf repaints nothing, one that
-- moved a bar repaints that line alone in place, and the model is built once per recipe per state.
test("tracker: a recheck that moved nothing repaints no line; a moved bar repaints in place; one build per state", function()
    -- red under: the old full relayout on every BAGS_CHANGED (both pools released and every band and
    -- row painted again), or a TreeModel:Build per read rather than per state
    local c = setup()
    local NS = c.NS
    NS.Tracker:Add(KIT, 1)
    local rows = NS.Tracker.Rows()
    local paints, realLeaf, realBand = 0, NS.TrackerRows.PaintLeaf, NS.TrackerRows.PaintBand
    NS.TrackerRows.PaintLeaf = function(...) paints = paints + 1 return realLeaf(...) end
    NS.TrackerRows.PaintBand = function(...) paints = paints + 1 return realBand(...) end
    local builds, realBuild = 0, NS.TreeModel.Build
    NS.TreeModel.Build = function(...) builds = builds + 1 return realBuild(...) end
    NS.Tracker.Refresh()
    NS.Tracker.Refresh()
    assertEqual(builds, 0, "no state moved: the memo answers")
    assertEqual(paints, 0, "and no line repaints")
    c.bump()
    assertEqual(builds, 1, "a bag change builds once")
    assertEqual(paints, 0, "but moved no bar: nothing repaints")
    c.bags[F.ore] = 2
    c.bump()
    assertEqual(paints, 1, "the ore's bar alone repaints")
    local after = NS.Tracker.Rows()
    assertEqual(#after, #rows, "the same lines")
    for i = 1, #rows do assertTrue(after[i] == rows[i], "line " .. i .. " is the one laid") end
    local ore
    for _, ln in ipairs(after) do
        local info = NS.Tracker.Info(ln)
        if info.kind == "leaf" and info.itemID == F.ore then ore = info end
    end
    assertEqual(ore and ore.have, 2, "its line reads the new count")
    NS.TrackerRows.PaintLeaf, NS.TrackerRows.PaintBand, NS.TreeModel.Build = realLeaf, realBand, realBuild
    c.done()
end)

-- ── its opacity and combat (the 2026-12-30 settings review, D-2) ─────────────────────────────

test("tracker: Tracker opacity is the list's alpha, 100% by default, 10% at the least, a change showing at once", function()
    -- red under: no setting, a list drawn at another alpha by default, one read only when the list is
    -- built or lost on a profile switch, or a value at which the list cannot be seen
    local c = setup()
    local NS = c.NS
    local row = NS.FindSchemaRow("tracker.alpha")
    assertTrue(row ~= nil and row.isPercent == true, "a percent row")
    assertEqual(table.concat({ row.min, row.max, row.step, row.default }, ","), "0.1,1,0.05,1")
    assertFalse(NS.SetByPath("tracker.alpha", 0), "never invisible")
    NS.Tracker:Add(I.dagger, 1)
    local f = NS.Tracker.Frame()
    local alpha = f:GetAlpha()
    rawset(f, "SetAlpha", function(_, a) alpha = a end)
    NS.Tracker.Refresh()
    assertEqual(alpha, 1, "opaque by default")
    NS.SetByPath("tracker.alpha", 0.4)
    assertEqual(alpha, 0.4, "the open list follows the write")
    NS.Tracker.Toggle(false)
    NS.Tracker.Toggle(true)
    assertEqual(alpha, 0.4, "and comes back at it")
    NS.db:SetProfile("Other")
    assertEqual(alpha, 1, "the other profile's own")
    c.done()
end)

test("tracker: Hide in combat takes the list down for the fight and brings it back; off, combat changes nothing", function()
    -- red under: no setting, a list hidden by default, one that stays up because InCombatLockdown() is
    -- still false inside the combat-start handler, or a hide that writes the player's own open or close
    local c = setup()
    local NS, m = c.NS, c.m
    local function fight(on)
        -- the client locks down after the start event, and unlocks before the end one
        if not on then m.InCombatLockdown = function() return false end end
        m.__fireEvent(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        m.InCombatLockdown = function() return on end
    end
    NS.Tracker:Add(I.dagger, 1)
    assertEqual(NS.GetSetting("tracker.hideInCombat"), false, "off by default")
    fight(true)
    assertTrue(NS.Tracker.IsShown(), "off: it stays up in combat, as before")
    NS.SetByPath("tracker.hideInCombat", true)
    assertFalse(NS.Tracker.IsShown(), "turned on in a fight: down at once")
    NS.SetByPath("tracker.hideInCombat", false)
    assertTrue(NS.Tracker.IsShown(), "and off again: back")
    NS.SetByPath("tracker.hideInCombat", true)
    fight(false)
    assertTrue(NS.Tracker.IsShown(), "back when the fight ends")
    fight(true)
    assertFalse(NS.Tracker.IsShown(), "down at the combat edge")
    c.bags[I.herb] = 1
    c.bump()
    assertFalse(NS.Tracker.IsShown(), "a bag change in the fight does not bring it back")
    assertTrue(NS.GetSetting("char.trackerOpen") ~= false, "the player's own choice is not written")
    NS.Tracker.Toggle()
    assertEqual(NS.GetSetting("char.trackerOpen"), false, "/tc track in the fight puts it away")
    NS.Tracker.Toggle()
    assertEqual(NS.GetSetting("char.trackerOpen"), true, "and again asks for it back")
    assertFalse(NS.Tracker.IsShown(), "which waits for the fight's end")
    fight(false)
    assertTrue(NS.Tracker.IsShown())
    c.done()
end)
