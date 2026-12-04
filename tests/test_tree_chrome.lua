-- tests/test_tree_chrome.lua — the Ka0s window chrome on the Recipe tree (v0.2.0's M3): the shared
-- builder (modules/TreeChrome.lua: the title band, the header marks, the test strip, the column
-- header band, the action bar and the library Footer) and the rows it frames (modules/TreeRows.lua:
-- the ListRow washes, the Source and Have cells, the row tooltip). TC-07 retires here: the Footer's
-- pixel watch walks our window up to UIParent and never reaches ProfessionsFrame.
--
-- The fixture is tests/tree_env.lua's (a fake ProfessionsFrame and the frame fidelity). Every id is
-- invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local function setup(opts) return Env.setup(T, opts) end
local rowFor = Env.rowFor

-- Open the Professions window: the follower's OnShow docks the tree (tree.open defaults true).
local function openHost(c, P)
    P.pf:Show()
    c.m.__fireTimers()
end

-- The last ListRow state each row frame was painted with, recorded while the real paint still runs.
local function spyWashes(NS)
    local last, real = setmetatable({}, { __mode = "k" }), NS.Skin.ListRow
    NS.Skin.ListRow = function(row, state, ...)
        last[row] = state
        return real(row, state, ...)
    end
    return last, function() NS.Skin.ListRow = real end
end

local function on(state, key)
    if type(state) == "table" then return state[key] == true end
    return state == key
end

test("tree chrome: the title reads TradeCraft - Recipe Tree, docked and floating alike", function()
    -- red under: v0.1.0's bare "Recipe tree" title, a docked variant, or "Ka0s" in a window title
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    assertEqual(NS.TreeChrome.Title("Recipe Tree"), "TradeCraft - Recipe Tree")
    openHost(c, P)
    assertEqual(RT.Placement(), "docked")
    local title = RT.Chrome().title
    assertEqual(title:GetText(), "TradeCraft - Recipe Tree", "docked")
    RT.Float()
    assertEqual(RT.Placement(), "floating")
    assertEqual(title:GetText(), "TradeCraft - Recipe Tree", "floating: the same title")
    assertTrue(title:GetText():find("Ka0s", 1, true) == nil, "no Ka0s in a window title")
    c.done()
end)

test("tree chrome: the header marks are extras, then settings, then close", function()
    -- red under: marks in another order, the swap mark missing, or enabled before M4 wires it
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    openHost(c, P)
    local hb = RT.Chrome().hb
    assertEqual(table.concat(hb.order, ","), "swap,dock,lock,settings,close")
    local swap = hb.extras.swap
    assertTrue(NS.Constants.ICONS_PENDING["transfer"], "transfer waits on its file (D6)")
    assertEqual(swap:GetArt(), nil, "no art asked for while it waits")
    assertEqual(swap.label:GetText(), L["‹›"], "the glyph instead")
    assertFalse(swap:IsEnabled(), "disabled until M4")
    assertEqual(swap:GetTint(), "icon.dim", "and dimmed")
    assertTrue(pcall(swap.__fire, swap, "OnClick", "LeftButton"), "a click does nothing and never errors")
    c.done()
end)

test("tree chrome: the column header reads Reagent / Source / Have, painted by SortHeaderBar", function()
    -- red under: no header band, a hand-painted one, or the v0.1.0 rows with no columns
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    local painted, real = {}, NS.Skin.SortHeaderBar
    NS.Skin.SortHeaderBar = function(bar, ...)
        painted[#painted + 1] = bar
        return real(bar, ...)
    end
    openHost(c, P)
    local chrome = RT.Chrome()
    local hit = false
    for _, bar in ipairs(painted) do hit = hit or bar == chrome.header end
    assertTrue(hit, "SortHeaderBar painted the chrome's header")
    assertEqual(chrome.headerTexts.name:GetText(), L["Reagent"])
    assertEqual(chrome.headerTexts.source:GetText(), L["Source"])
    assertEqual(chrome.headerTexts.have:GetText(), L["Have"])
    RT.ShowRecipe(I.dagger)
    local herb = rowFor(RT.View(), I.herb)
    assertEqual(herb.cells.source:GetText(), L["Gathered"], "the Source cell is the kind word")
    assertEqual(herb.cells.have:GetText(), L["%d/%d"]:format(0, herb.node.need), "the Have cell is the count")
    NS.Skin.SortHeaderBar = real
    c.done()
end)

test("tree chrome: rows stripe every other row, and hover and selection go through ListRow", function()
    -- red under: the v0.1.0 tc.pipSubBg selection mark, no stripe, or no hover wash
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local last, restore = spyWashes(NS)
    RT.ShowRecipe(I.dagger)
    local rows = RT.View():Rows()
    assertTrue(#rows >= 3, "the root and its reagents")
    assertFalse(on(last[rows[1].frame], "stripe"), "row 1 plain")
    assertTrue(on(last[rows[2].frame], "stripe"), "row 2 striped")
    assertFalse(on(last[rows[3].frame], "stripe"), "row 3 plain")
    rows[2].select:__fire("OnClick")
    rows = RT.View():Rows()
    assertTrue(on(last[rows[2].frame], "selected"), "the selected row")
    assertFalse(on(last[rows[3].frame], "selected"), "only that one")
    rows[3].select:__fire("OnEnter")
    assertTrue(on(last[rows[3].frame], "hover"), "hover")
    rows[3].select:__fire("OnLeave")
    assertFalse(on(last[rows[3].frame], "hover"), "the leave restores it")
    assertFalse(on(last[rows[3].frame], "stripe"), "to its own state")
    restore()
    c.done()
end)

test("tree chrome: every row has a tooltip", function()
    -- red under: a row with no OnEnter tooltip, or one with no title or no line
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local shown, real = {}, Tip.ShowLines
    Tip.ShowLines = function(el, title, lines, ...)
        shown[#shown + 1] = { el = el, title = title, lines = lines }
        return real(el, title, lines, ...)
    end
    RT.ShowRecipe(I.dagger)
    local rows = RT.View():Rows()
    assertTrue(#rows >= 3)
    for i, row in ipairs(rows) do
        local before = #shown
        row.select:__fire("OnEnter")
        assertEqual(#shown, before + 1, "row " .. i .. " opens a tooltip")
        local got = shown[#shown]
        assertEqual(got.title, row.node.name, "row " .. i .. ": titled by the node's name")
        assertTrue(type(got.lines) == "table" and #got.lines >= 1, "row " .. i .. ": at least one line")
        row.select:__fire("OnLeave")
    end
    Tip.ShowLines = real
    c.done()
end)

test("tree chrome: the footer is the library Footer, the roll-up left and v<version> right", function()
    -- red under: the host-built two-line footer (TC-07), no version, or a roll-up left stale
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local chrome = RT.Chrome()
    assertTrue(chrome.footer.line ~= nil, "the library Footer (its hairline)")
    assertEqual(chrome.footer.right:GetText(), "v" .. NS.Version())
    assertEqual(NS.TreeChrome.VersionText(), "v" .. NS.Version())
    local status = RT.View():Status()
    assertTrue(status:find(L["To gather: %d"]:format(0):sub(1, 10), 1, true) ~= nil, status)
    assertTrue(status:find("\n", 1, true) == nil, "one line")
    assertEqual(chrome.footer.left:GetText(), status, "the left line is the roll-up")
    RT.ShowItem(I.herb, "usedIn")
    assertEqual(chrome.footer.left:GetText(), RT.View():Status(), "and follows the root")
    c.done()
end)

test("tree chrome: the Footer's pixel watch never reaches ProfessionsFrame (TC-07 retired)", function()
    -- red under: a window or footer parented under ProfessionsFrame (the watch post-hooks SetScale
    -- on every ancestor, a key written onto the Blizzard frame)
    local c, P = setup({ noLoad = true })
    local RT = c.NS.RecipeTree
    local before = Env.keys(P.pf)
    P.load()
    openHost(c, P)
    assertEqual(RT.Placement(), "docked")
    assertTrue(RT.Chrome().footer.line ~= nil, "the library Footer is built")
    assertTrue(rawget(RT.Frame(), "SetScale") ~= nil, "the watch ran: it post-hooked our window")
    assertTrue(rawget(P.pf, "SetScale") == nil, "and never ProfessionsFrame")
    assertEqual(Env.keys(P.pf), before, "ProfessionsFrame's own keys are unchanged")
    c.done()
end)

test("tree chrome: the action bar holds the stepper, Track ×N and + Shopping list, sending TRACK_ADD and SHOP_ADD", function()
    -- red under: a stepper that rebuilds nothing, messages without the qty, or the buttons left in
    -- a host-built footer
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local bar = RT.Chrome().actionBar
    local act = view:Actions()
    for _, k in ipairs({ "minus", "plus", "track", "shop" }) do
        assertTrue(act[k]:GetParent() == bar, k .. " sits in the chrome's action bar")
    end
    act.plus:__fire("OnClick")
    act.plus:__fire("OnClick")
    assertEqual(view:Qty(), 3)
    assertEqual(act.qty:GetText(), "3")
    assertEqual(rowFor(view, I.bar).node.need, 6, "scaled")
    assertEqual(act.track.Text:GetText(), NS.L["Track ×%d"]:format(3))
    act.track:__fire("OnClick")
    act.shop:__fire("OnClick")
    assertEqual(c.got.TRACK_ADD[1][1], I.dagger, "TRACK_ADD(recipeID, qty)")
    assertEqual(c.got.TRACK_ADD[1][2], 3)
    assertEqual(c.got.SHOP_ADD[1][1], I.dagger, "SHOP_ADD(recipeID, qty)")
    assertEqual(c.got.SHOP_ADD[1][2], 3)
    act.minus:__fire("OnClick")
    assertEqual(view:Qty(), 2)
    view:SetQty(0)
    assertEqual(view:Qty(), 1, "never below one")
    c.done()
end)

test("tree chrome: the test strip docks under the title bar and pushes the column header down", function()
    -- red under: a header anchored to the title bar (the strip drawn over it), or a strip left up
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.Show()
    local chrome = RT.Chrome()
    local _, rel = chrome.header:GetPoint(1)
    assertTrue(rel == chrome.top, "the header hangs from the body's top")
    assertEqual(select(5, chrome.top:GetPoint(1)), 0, "directly under the title bar")
    chrome.strip:__setGeom(400, 18)   -- the kit answers geometry only where a case arms it
    NS.ToggleTestMode()
    assertTrue(chrome.strip:IsShown(), "the strip shows")
    local _, under = chrome.top:GetPoint(1)
    assertTrue(under == chrome.titleBar, "the body's top still hangs from the title bar")
    assertTrue(select(5, chrome.top:GetPoint(1)) < 0, "pushed down by the strip")
    _, rel = chrome.header:GetPoint(1)
    assertTrue(rel == chrome.top, "and the header with it")
    NS.ToggleTestMode()
    assertFalse(chrome.strip:IsShown(), "test mode off: the strip goes")
    assertEqual(select(5, chrome.top:GetPoint(1)), 0, "and the header comes back up")
    c.done()
end)
