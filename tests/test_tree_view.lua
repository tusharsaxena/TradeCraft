-- tests/test_tree_view.lua — the Recipe tree's view and its two hosts (the plan's M5): NS.TreeView
-- (modules/TreeView.lua: the node rows, the selected node's sources, the footer and the ForeverDB
-- loads), NS.TreePanel (modules/TreePanel.lua: the panel docked on the Professions window's right
-- edge, its collapse tab and the RECIPE_SELECTED sender) and the standalone window's openers
-- (modules/TreeWindow.lua: TREE_OPEN and the Alt+click on an item link). Review Focus 3's "no Full
-- load in combat" and Review Focus 5's "missing preset" are here.
--
-- The Professions window is a fake: ProfessionsFrame is a kit frame (so its children are recorded)
-- with real edges, `EventUtil.ContinueOnAddOnLoaded` waits for `P.load()`, and the client's
-- `EventRegistry` is the kit's. The kit's `hooksecurefunc` is a no-op, so the mock gets a wrapping
-- one that takes both forms (a table and a method, or a global function's name). Every id is
-- invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local MR = dofile("tests/_kit/mock_recipes.lua")
local FDBK = dofile("tests/_kit/mock_foreverdb.lua")
local I, F = Core.IDS, FDBK.IDS

local SELECTED = "ProfessionsRecipeListMixin.Event.OnRecipeSelected"

-- The fake Professions window: 940 px wide from x 100, so its right edge is at 1040.
local function professions(m)
    local P = { waiting = {}, keys = {} }
    local pf = m.CreateFrame("Frame", "ProfessionsFrame", m.UIParent)
    rawset(pf, "GetLeft", function() return 100 end)
    rawset(pf, "GetRight", function() return 1040 end)
    pf:Hide()
    m.ProfessionsFrame = pf
    m.EventUtil = {
        ContinueOnAddOnLoaded = function(name, fn)
            if P.loaded then return fn() end
            P.waiting[#P.waiting + 1] = { name = name, fn = fn }
        end,
    }
    m.hooksecurefunc = function(a, b, c)
        local t, name, fn = a, b, c
        if type(a) == "string" then t, name, fn = m, a, b end
        local orig = t[name]
        t[name] = function(...)
            local r = orig and orig(...)
            fn(...)
            return r
        end
    end
    m.HandleModifiedItemClick = function() return false end
    P.alt, P.shift, P.ctrl = false, false, false
    m.IsAltKeyDown = function() return P.alt end
    m.IsShiftKeyDown = function() return P.shift end
    m.IsControlKeyDown = function() return P.ctrl end
    function P.load()
        P.loaded = true
        local waiting = P.waiting
        P.waiting = {}
        for _, w in ipairs(waiting) do
            if w.name == "Blizzard_Professions" then w.fn() end
        end
    end
    -- Another addon's side tab on the window's right edge (ForeverCore / WhatsTraining), `w` wide.
    function P.tab(w)
        local tab = m.CreateFrame("Button", nil, pf)
        rawset(tab, "GetLeft", function() return 1040 end)
        rawset(tab, "GetRight", function() return 1040 + w end)
        return tab
    end
    -- The player selects a recipe in the list: the registry calls back (owner, recipeInfo, list).
    function P.select(recipeID)
        m.EventRegistry:TriggerEvent(SELECTED, { recipeID = recipeID }, {})
    end
    P.pf = pf
    return P
end

local function setup(opts)
    opts = opts or {}
    local P
    local names = {}
    for k, v in pairs(I) do names[v] = "Fixture " .. k end
    for k, v in pairs(F) do names[v] = names[v] or ("Fixture " .. k) end
    local c = Core.new(T, { recipes = opts.recipes, inCombat = opts.inCombat, mock = function(m)
        m.C_Item = m.C_Item or {}
        m.C_Item.GetItemNameByID = function(id) return names[id] end
        m.C_Item.RequestLoadItemDataByID = function() end
        P = professions(m)
    end })
    c.fdb = FDBK.install(c.m, { preset = opts.preset or "present", client = "forever", full = opts.full })
    c.NS.MAT_CATEGORIES[I.herb] = "Herb"
    c.P = P
    c.got = {}
    local target = c.NS.NewBusTarget()
    for _, msg in ipairs({ "RECIPE_SELECTED", "TRACK_ADD", "SHOP_ADD", "FDB_LOADED" }) do
        target:RegisterMessage(c.NS.MSG[msg], function(_, ...)
            c.got[msg] = c.got[msg] or {}
            table.insert(c.got[msg], { ... })
        end)
    end
    function c.done()
        c.fdb.restore()
        c.fake.restore()
    end
    if not opts.noLoad then P.load() end
    return c, P
end

-- The view's row for `itemID` (or for the root, with itemID nil and root true).
local function rowFor(view, itemID)
    for _, row in ipairs(view:Rows()) do
        if row.node and row.node.itemID == itemID then return row end
    end
    return nil
end

local function texts(lines) return table.concat(lines, "\n") end

-- The object's own keys, the kit's `__` recorder fields left out.
local function keys(f)
    local out = {}
    for k in pairs(f) do
        if not (type(k) == "string" and k:sub(1, 2) == "__") then out[#out + 1] = tostring(k) end
    end
    table.sort(out)
    return table.concat(out, ",")
end

-- ── the view ────────────────────────────────────────────────────────────────────────────────

test("tree view: satisfied child collapsed by default", function()
    -- red under: every node open (a held reagent's sub-recipe listed as if it were needed)
    local c = setup()
    c.learn(I.smelt)
    c.bags[I.bar] = 10
    local TW = c.NS.TreeWindow
    TW.ShowRecipe(I.dagger)
    local view = TW.View()
    local bar = rowFor(view, I.bar)
    assertTrue(bar ~= nil, "the bar has a row")
    assertTrue(bar.node.satisfied, "held: 10 of 2")
    assertTrue(#bar.node.children > 0, "it has a sub-recipe to show")
    assertFalse(view:IsExpanded(bar.node.key), "collapsed by default")
    assertTrue(rowFor(view, I.ore) == nil, "its ore is not listed")
    view:Toggle(bar.node.key)
    assertTrue(rowFor(view, I.ore) ~= nil, "opened on a toggle")
    c.bags[I.bar] = 0
    c.bump()
    TW.ShowRecipe(I.potion)
    TW.ShowRecipe(I.dagger)
    assertTrue(view:IsExpanded(rowFor(view, I.bar).node.key), "a short crafted reagent opens by default")
    c.done()
end)

test("tree view: a node row holds a toggle and a separate select button, never one inside the other", function()
    -- red under: a clickable row with a nested button (one click target hiding another)
    local c = setup()
    c.NS.TreeWindow.ShowRecipe(I.dagger)
    local row = rowFor(c.NS.TreeWindow.View(), I.bar)
    assertTrue(row.toggle ~= nil and row.select ~= nil, "both buttons")
    assertTrue(row.toggle ~= row.select, "two buttons")
    assertTrue(row.select:GetParent() ~= row.toggle and row.toggle:GetParent() ~= row.select, "siblings")
    assertTrue(row.frame:GetScript("OnClick") == nil and row.frame:GetScript("OnMouseDown") == nil,
        "the row itself takes no click")
    c.done()
end)

test("tree view: select lists the node's sources, grouped by kind, best first", function()
    -- red under: sources in database order, kinds interleaved, or a dearer vendor first
    local recipes = MR.fixture()
    recipes[990950] = { skillLine = 164, made = 990960, madeMin = 1, madeMax = 1, name = "Fixture Kit",
        reagents = { [F.blade] = 1 } }
    local c = setup({ recipes = recipes })
    local NS, L = c.NS, c.NS.L
    NS.Classify:LoadSources()
    NS.TreeWindow.ShowRecipe(990950)
    local view = NS.TreeWindow.View()
    local row = rowFor(view, F.blade)
    row.select:__fire("OnClick")
    assertEqual(view:Selected(), row.node.key)
    local lines = view:SourceLines()
    local text = texts(lines)
    local vendors = text:find(L["Vendors"], 1, true)
    local drops = text:find(L["Drops"], 1, true)
    assertTrue(vendors and drops and vendors < drops, "vendors, then drops:\n" .. text)
    local trainer = text:find("Fixture Trainer", 1, true)
    local vendor = text:find("Fixture Vendor", 1, true)
    assertTrue(trainer and vendor and trainer < vendor, "the cheaper vendor first:\n" .. text)
    local gnoll = text:find("Fixture Gnoll", 1, true)
    local kobold = text:find("Fixture Kobold", 1, true)
    assertTrue(gnoll and kobold and gnoll < kobold, "the likelier drop first:\n" .. text)
    c.done()
end)

test("tree view: the stepper scales the tree and the footer sends Track xN and the shopping list", function()
    -- red under: a stepper that rebuilds nothing, or footer messages without the qty
    local c = setup()
    local NS = c.NS
    NS.TreeWindow.ShowRecipe(I.dagger)
    local view = NS.TreeWindow.View()
    local foot = view:Footer()
    foot.plus:__fire("OnClick")
    foot.plus:__fire("OnClick")
    assertEqual(view:Qty(), 3)
    assertEqual(rowFor(view, I.bar).node.need, 6, "scaled")
    assertEqual(foot.track.Text:GetText(), NS.L["Track ×%d"]:format(3))
    foot.track:__fire("OnClick")
    foot.shop:__fire("OnClick")
    assertEqual(c.got.TRACK_ADD[1][1], I.dagger, "TRACK_ADD(recipeID, qty)")
    assertEqual(c.got.TRACK_ADD[1][2], 3)
    assertEqual(c.got.SHOP_ADD[1][1], I.dagger, "SHOP_ADD(recipeID, qty)")
    assertEqual(c.got.SHOP_ADD[1][2], 3)
    foot.minus:__fire("OnClick")
    view:SetQty(0)
    assertEqual(view:Qty(), 1, "never below one")
    c.done()
end)

test("tree view: missing preset shows needs-ForeverDB note", function()
    -- red under: an empty source list, a Lua error, or a ForeverDB load attempted with nothing there
    for _, preset in ipairs({ "missing", "loadfails", "reshaped" }) do
        local c = setup({ preset = preset })
        local NS, L = c.NS, c.NS.L
        assertTrue(pcall(NS.TreeWindow.ShowRecipe, I.dagger), preset .. ": opens")
        local view = NS.TreeWindow.View()
        local herb = rowFor(view, I.herb)
        assertEqual(herb.node.note, L["Source needs ForeverDB"], preset .. ": the herb's note")
        herb.select:__fire("OnClick")
        assertTrue(texts(view:SourceLines()):find(L["Source needs ForeverDB"], 1, true) ~= nil,
            preset .. ": the source pane says so")
        assertEqual(rowFor(view, I.bar).node.kind, "crafted", preset .. ": crafted still works from the recipe table")
        c.done()
    end
end)

-- ── ForeverDB ───────────────────────────────────────────────────────────────────────────────

test("tree view: no Full load in combat", function()
    -- red under: LoadFull called in combat, no retry when the fight ends, or no FDB_LOADED after it
    local c = setup({ full = "present" })
    local NS, m = c.NS, c.m
    m.inCombat = true
    NS.TreeWindow.ShowRecipe(I.dagger)
    assertEqual(c.fdb.fullLoads, 0, "nothing loads in combat")
    assertEqual(c.fdb.loads, 0, "not even the base")
    assertTrue(c.got.FDB_LOADED == nil, "no FDB_LOADED yet")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.fdb.fullLoads, 1, "the fight ended: Full loads once")
    assertTrue(c.got.FDB_LOADED ~= nil and c.got.FDB_LOADED[1][1] == true, "FDB_LOADED(true)")
    NS.TreeWindow.Hide()
    NS.TreeWindow.ShowRecipe(I.potion)
    assertEqual(c.fdb.fullLoads, 1, "once a session")
    c.done()
end)

test("tree view: the first open loads Full out of combat; fullDB never loads only the base", function()
    -- red under: LoadFull at file load or login, or Full loaded against the player's setting
    local c = setup({ full = "present", noLoad = true })
    assertEqual(c.fdb.fullLoads, 0, "nothing at login")
    c.NS.TreeWindow.ShowRecipe(I.dagger)
    assertEqual(c.fdb.fullLoads, 1, "the tree's first open")
    c.done()
    local c2 = setup({ full = "present" })
    c2.NS.SetByPath("tree.fullDB", "never")
    c2.NS.TreeWindow.ShowRecipe(I.dagger)
    assertEqual(c2.fdb.fullLoads, 0, "never: Full stays unloaded")
    assertEqual(c2.fdb.loads, 1, "the base still loads for sources")
    c2.done()
end)

test("tree view: an open window that was never given a root loads nothing", function()
    -- red under: /tc toggle loading ForeverDB with nothing to show
    local c = setup({ full = "present" })
    c.NS.TreeWindow.Show()
    assertEqual(c.fdb.loads + c.fdb.fullLoads, 0)
    c.done()
end)

-- ── the docked panel ────────────────────────────────────────────────────────────────────────

test("tree panel: panel never writes to ProfessionsFrame", function()
    -- red under: any field set on the Blizzard frame (the panel, its tab, a cached offset, a flag)
    local c, P = setup({ noLoad = true })
    local before = keys(P.pf)
    P.load()
    P.pf:Show()
    P.pf:__fire("OnShow")
    c.NS.TreePanel:Frame():__fire("OnShow")
    P.select(I.dagger)
    c.NS.TreePanel:SetCollapsed(true)
    c.NS.TreePanel:SetCollapsed(false)
    assertEqual(keys(P.pf), before, "ProfessionsFrame's own keys are unchanged")
    c.done()
end)

test("tree panel: docks on the window's right edge, past another addon's side tabs, re-anchored on show", function()
    -- red under: the panel drawn over ForeverCore's or WhatsTraining's tabs, or anchored once only
    local c, P = setup()
    local panel = c.NS.TreePanel
    P.pf:Show()
    panel:Frame():__fire("OnShow")
    assertEqual(panel:Offset(), 0, "no tab: flush")
    local tab = P.tab(32)
    panel:Frame():__fire("OnShow")
    assertEqual(panel:Offset(), 32, "past a 32 px tab")
    tab:Hide()
    panel:Frame():__fire("OnShow")
    assertEqual(panel:Offset(), 0, "a hidden tab takes no room")
    c.done()
end)

test("tree panel: sends RECIPE_SELECTED on both callback shapes and follows it", function()
    -- red under: the panel's own frame chasing the list, or one callback shape read as the other
    local c, P = setup()
    local NS, m = c.NS, c.m
    P.pf:Show()
    P.select(I.dagger)
    assertEqual(c.got.RECIPE_SELECTED[1][1], I.dagger, "(owner, recipeInfo)")
    assertEqual(NS.TreePanel:View():Root().recipeID, I.dagger, "the panel shows it")
    -- the bare shape: the registry calls back with the recipeInfo first
    local cb
    for _, r in ipairs(m.__registrations()) do
        if r.kind == "callback" and r.event == SELECTED then cb = r end
    end
    assertTrue(cb ~= nil, "one callback on the list's selection event")
    NS.TreePanel.OnRecipeSelected({ recipeID = I.potion }, {})
    assertEqual(NS.TreePanel:View():Root().recipeID, I.potion, "(recipeInfo, list)")
    assertEqual(c.got.RECIPE_SELECTED[2][1], I.potion)
    c.done()
end)

test("tree panel: the collapse tab hides and shows the panel; tree.dock off keeps it away", function()
    local c, P = setup()
    local panel = c.NS.TreePanel
    P.pf:Show()
    P.select(I.dagger)
    assertTrue(panel:Frame():IsShown(), "docked and shown")
    panel:Tab():__fire("OnClick")
    assertTrue(panel:IsCollapsed(), "collapsed")
    assertFalse(panel:Frame():IsShown(), "the panel hides")
    assertTrue(panel:Tab():IsShown(), "the tab stays")
    panel:Tab():__fire("OnClick")
    assertTrue(panel:Frame():IsShown(), "back")
    c.NS.SetByPath("tree.dock", false)
    assertFalse(panel:Frame():IsShown(), "dock off: no panel")
    assertFalse(panel:Tab():IsShown(), "and no tab")
    c.done()
end)

test("tree panel: TREE_OPEN opens the docked panel, or the window when the dock is off", function()
    local c, P = setup()
    local NS = c.NS
    P.pf:Show()
    NS.TreePanel:SetCollapsed(true)
    NS.bus:SendMessage(NS.MSG.TREE_OPEN, I.dagger)
    assertFalse(NS.TreePanel:IsCollapsed(), "the panel opens")
    assertEqual(NS.TreePanel:View():Root().recipeID, I.dagger)
    NS.SetByPath("tree.dock", false)
    NS.bus:SendMessage(NS.MSG.TREE_OPEN, I.potion)
    assertTrue(NS.TreeWindow.IsShown(), "dock off: the window")
    assertEqual(NS.TreeWindow.View():Root().recipeID, I.potion)
    c.done()
end)

test("tree panel: stood down, the panel hides and the selection callback goes", function()
    -- red under: an EventRegistry callback left registered on a disabled addon
    local c, P = setup()
    local NS, m = c.NS, c.m
    P.pf:Show()
    P.select(I.dagger)
    NS.SetByPath("enabled", false)
    assertFalse(NS.TreePanel:Frame():IsShown(), "panel down")
    assertFalse(NS.TreePanel:Tab():IsShown(), "tab down")
    for _, r in ipairs(m.__registrations()) do
        assertFalse(r.kind == "callback" and r.event == SELECTED, "the callback is unregistered")
    end
    P.select(I.potion)
    assertEqual(#c.got.RECIPE_SELECTED, 1, "nothing sent while stood down")
    NS.SetByPath("enabled", true)
    P.select(I.potion)
    assertEqual(#c.got.RECIPE_SELECTED, 2, "back on stand-up")
    c.done()
end)

-- ── Alt+click on an item link ───────────────────────────────────────────────────────────────

test("tree window: Alt+click on an item link opens the tree on it, Shift (chat insert) never does", function()
    -- red under: a replaced HandleModifiedItemClick, a Shift-click (chat link) opening the window,
    -- or tree.altClick off ignored
    local c = setup()
    local NS, m, P = c.NS, c.m, c.P
    local link = "|cffffffff|Hitem:" .. I.herb .. "::::::::|h[Fixture Herb]|h|r"
    local orig = m.HandleModifiedItemClick
    assertTrue(m.HandleModifiedItemClick ~= nil, "the client's function is still there")
    P.shift, P.alt = true, false
    m.HandleModifiedItemClick(link)
    assertFalse(NS.TreeWindow.IsShown(), "Shift inserts a chat link: nothing opens")
    P.shift, P.alt = true, true
    m.HandleModifiedItemClick(link)
    assertFalse(NS.TreeWindow.IsShown(), "Shift+Alt is still a chat insert")
    P.shift = false
    m.HandleModifiedItemClick(link)
    assertTrue(NS.TreeWindow.IsShown(), "Alt alone opens")
    assertEqual(NS.TreeWindow.ShownItem(), I.herb)
    NS.TreeWindow.Hide()
    NS.SetByPath("tree.altClick", false)
    m.HandleModifiedItemClick(link)
    assertFalse(NS.TreeWindow.IsShown(), "the setting off")
    assertTrue(orig ~= nil, "post-hooked, not replaced by a copy of ours")
    c.done()
end)

-- ── review fixes (M5) ───────────────────────────────────────────────────────────────────────

test("tree view: fullDB never, the base load deferred by combat redraws the tree", function()
    -- red under: the base loaded at PLAYER_REGEN_ENABLED with nothing told to repaint
    local c = setup({ full = "present" })
    local NS, m, L = c.NS, c.m, c.NS.L
    NS.SetByPath("tree.fullDB", "never")
    m.inCombat = true
    NS.TreeWindow.ShowRecipe(I.dagger)
    local view = NS.TreeWindow.View()
    assertEqual(rowFor(view, I.herb).node.note, L["Source needs ForeverDB"], "nothing loaded yet")
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.fdb.loads, 1, "the base loads once the fight ends")
    assertTrue(rowFor(view, I.herb).node.note ~= L["Source needs ForeverDB"], "and the tree is redrawn")
    c.done()
end)

test("tree view: a view opened in combat and closed before it ends loads when it is shown again", function()
    -- red under: the deferred load dropped because no view was open at PLAYER_REGEN_ENABLED, and a
    -- reopen on the same root going through Refresh without asking for the loads
    local c = setup({ full = "present" })
    local NS, m = c.NS, c.m
    m.inCombat = true
    NS.TreeWindow.ShowRecipe(I.dagger)
    NS.TreeWindow.Hide()
    m.inCombat = false
    m.__fireEvent("PLAYER_REGEN_ENABLED")
    assertEqual(c.fdb.loads + c.fdb.fullLoads, 0, "nothing open: nothing loads yet")
    NS.TreeWindow.Show()
    assertEqual(c.fdb.loads, 1, "the reopen loads the base")
    assertEqual(c.fdb.fullLoads, 1, "and Full")
    c.done()
end)

test("tree view: an item root's footer sends crafts of its maker, and refuses an unlearned maker", function()
    -- red under: a qty of items sent as crafts (Track x10 for a recipe making two a craft)
    local c = setup()
    local NS = c.NS
    NS.TreeWindow.ShowItem(I.potionItem)
    local view = NS.TreeWindow.View()
    local foot = view:Footer()
    assertFalse(foot.track:IsEnabled(), "the maker is not learned: no Track")
    assertFalse(foot.shop:IsEnabled(), "and no shopping list")
    c.learn(I.potion)
    view:SetQty(5)
    assertTrue(foot.track:IsEnabled(), "learned")
    assertEqual(foot.track.Text:GetText(), NS.L["Track ×%d"]:format(3), "5 potions at 2 a craft: 3 crafts")
    foot.track:__fire("OnClick")
    assertEqual(c.got.TRACK_ADD[1][1], I.potion, "the maker")
    assertEqual(c.got.TRACK_ADD[1][2], 3, "in crafts")
    c.done()
end)

test("tree view: a limited vendor line carries its stock", function()
    -- red under: the design's "vendors with price and stock" drawn without the stock
    local c = setup()
    local NS = c.NS
    NS.Classify.Sources = function()
        return { { kind = "vendor", id = 990002, name = "Fixture Seller", price = 10, limited = true, stock = 3 } }
    end
    local text = texts((function()
        local out = {}
        for _, l in ipairs(NS.TreeView.SourcesFor({ itemID = I.herb, kind = "vendor" })) do out[#out + 1] = l.text end
        return out
    end)())
    assertTrue(text:find(NS.L["%d in stock"]:format(3), 1, true) ~= nil, text)
    c.done()
end)

test("tree panel: the collapsed tab re-anchors past a side tab that appeared later", function()
    -- red under: only the hidden panel's OnShow re-reading the edge, so a collapsed tab covers ForeverCore's
    local c, P = setup()
    local panel = c.NS.TreePanel
    P.pf:Show()
    panel:SetCollapsed(true)
    P.tab(32)
    P.pf:Hide()
    P.pf:Show()
    panel:Tab():__fire("OnShow")
    assertEqual(panel:Offset(), 32, "the tab moved past the new side tab")
    c.done()
end)

test("tree panel: the panel's show refreshes the tree, and a re-fired selection keeps its folds", function()
    -- red under: stale have/need after the Professions window reopens, or folds reset on every re-fire
    local c, P = setup()
    local NS = c.NS
    c.learn(I.smelt)
    P.pf:Show()
    P.select(I.dagger)
    local view = NS.TreePanel:View()
    assertFalse(rowFor(view, I.herb).node.satisfied, "no herb yet")
    local bar = rowFor(view, I.bar).node.key
    view:Toggle(bar)
    local folded = view:IsExpanded(bar)
    P.select(I.dagger)
    assertEqual(view:IsExpanded(bar), folded, "the same recipe again keeps the fold")
    P.pf:Hide()
    c.bags[I.herb] = 5
    c.bump()   -- BAGS_CHANGED while the window is closed: the panel is skipped
    P.pf:Show()
    NS.TreePanel:Frame():__fire("OnShow")
    assertTrue(rowFor(view, I.herb).node.satisfied, "reopened: the herb is counted")
    c.done()
end)

test("tree view: ShowItem in used-in mode lists the recipes using the item, with no footer action", function()
    -- red under: the window opened on the item's crafting tree, or Track enabled on a used-in root
    local c = setup()
    local NS = c.NS
    c.learn(I.dagger)
    NS.TreeWindow.ShowItem(I.herb, "usedIn")
    local view = NS.TreeWindow.View()
    assertTrue(view:Root().usedIn, "the used-in root")
    local rows = view:Rows()
    assertEqual(#rows, 3, "the item, then its two recipes")
    assertEqual(rows[2].name:GetText(), "Fixture Dagger", "the known recipe first")
    assertFalse(view:Footer().track:IsEnabled(), "nothing to track from a used-in root")
    assertTrue(view:Footer().rollup:GetText():find(NS.L["Used in %d recipes · %d known"]:format(2, 1), 1, true) ~= nil,
        "the footer counts the recipes")
    NS.TreeWindow.ShowItem(I.herb)
    assertFalse(view:Root().usedIn == true, "a plain ShowItem is the crafting tree again")
    c.done()
end)
