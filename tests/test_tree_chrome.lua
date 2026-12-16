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

test("tree chrome: the title marks are shop, track, fold, dock, lock, minimize, settings, close; no swap mark", function()
    -- red under: the round 3 swap mark still there (its job ended with round 3), the fold mark
    -- missing, or marks in another order
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    openHost(c, P)
    local hb = RT.Chrome().hb
    assertEqual(table.concat(hb.order, ","), "shop,track,fold,dock,lock,minimize,settings,close")
    assertTrue(hb.extras.swap == nil, "no swap mark")
    local fold = hb.extras.fold
    assertEqual(fold:GetArt(), "chevron-left", "the fold mark draws a declared chevron")
    assertEqual(fold.__tip, L["Hide details"], "its tooltip (ruling D6)")
    c.done()
end)

test("tree chrome: the shop mark toggles the shopping list", function()
    -- red under: no way to the shopping list from the tree (the owner could not find it), or the mark
    -- drawn with art no shipped file backs (cart is not on CLAUDE.md's icons line)
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT, SW = NS.RecipeTree, NS.ShoppingWindow
    openHost(c, P)
    local hb = RT.Chrome().hb
    assertEqual(table.concat(hb.order, ","), "shop,track,fold,dock,lock,minimize,settings,close")
    local shop = hb.extras.shop
    assertEqual(NS.Constants.ICONS_PENDING.cart, nil, "cart is restored (owner ruling, window redo)")
    assertEqual(shop:GetArt(), "cart", "the shop mark draws its cart art")
    assertEqual(shop.__tip, L["Show or hide the shopping list"], "its tooltip")
    assertFalse(SW.IsShown(), "closed to start")
    shop:__fire("OnClick", "LeftButton")
    assertTrue(SW.IsShown(), "a click opens the shopping list")
    shop:__fire("OnClick", "LeftButton")
    assertFalse(SW.IsShown(), "a second click closes it")
    c.done()
end)

test("tree chrome: the track mark toggles the tracker, and the toggle is remembered", function()
    -- red under: no way into the tracker from the tree (round 5, the owner: "no ingress to tracking
    -- window - add it to recipe tree header like shopping list")
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT, TRK = NS.RecipeTree, NS.Tracker
    openHost(c, P)
    local mark = RT.Chrome().hb.extras.track
    assertTrue(mark ~= nil, "the track mark")
    assertEqual(mark:GetArt(), "task", "it draws the declared task art")
    assertEqual(mark.__tip, L["Show or hide the tracker"], "its tooltip")
    TRK:Add(I.dagger, 1)
    TRK.Toggle(false)
    assertFalse(TRK.IsShown(), "precondition: put away")
    mark:__fire("OnClick", "LeftButton")
    assertTrue(TRK.IsShown(), "a click brings it back")
    assertEqual(NS.db.char.trackerOpen, true, "remembered open")
    mark:__fire("OnClick", "LeftButton")
    assertFalse(TRK.IsShown(), "a second click puts it away")
    assertEqual(NS.db.char.trackerOpen, false, "remembered closed")
    c.done()
end)

test("tree rows: a recipe root and a crafted reagent with children draw as header bands in the heading token on list.header.bg", function()
    -- red under: the root drawn as a plain row, a band with a hairline or a stripe, a band color that a
    -- skin switch does not reach, or a gathered leaf drawn as a band
    local c = setup()
    local NS = c.NS
    local RT, TR = NS.RecipeTree, NS.TreeRows
    assertEqual(NS.SKIN_TOKENS["tc.headerBg"].follow, "list.header.bg", "the band's fill follows list.header.bg")
    local roles, text = setmetatable({}, { __mode = "k" }), NS.Skin.Text
    NS.Skin.Text = function(fs, role, ...)
        roles[fs] = role
        return text(fs, role, ...)
    end
    local last, restore = spyWashes(NS)
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local rows = view:Rows()
    local root, bar, herb = rows[1], rowFor(view, I.bar), rowFor(view, I.herb)
    assertTrue(root.node.depth == -1, "row 1 is the root")
    for _, row in ipairs({ root, bar }) do
        local what = row == root and "the root" or "the crafted bar"
        assertTrue(TR.IsBand(view, row.node), what .. " is a band")
        assertTrue(row.bandBg:IsShown(), what .. ": the band's fill")
        local want = { NS.SkinColor("tc.headerBg") }
        local got = rawget(row.bandBg, "__color")
        assertTrue(got ~= nil and math.abs(got[1] - want[1]) < 1e-6 and math.abs(got[4] - (want[4] or 1)) < 1e-6,
            what .. ": filled in tc.headerBg")
        assertEqual(roles[row.name], "heading", what .. ": the name in the heading token")
        assertEqual(rawget(row.name, "__template"), "GameFontNormal", what .. ": a size up from a row's name")
        assertTrue(row.name:IsShown() and not row.plainName:IsShown(), what .. ": the band's name string alone")
        assertFalse(row.cells.source:IsShown(), what .. ": no Source cell on a band")
        assertTrue(row.cells.have:IsShown(), what .. ": the count sits at the right")
        assertFalse(on(last[row.frame], "stripe"), what .. ": no stripe")
        assertTrue(row.hairline == nil, what .. ": no hairline")
    end
    assertEqual(root.cells.have:GetText(), "", "the root shows no count (round 5b: the stepper went)")
    assertTrue(select(4, bar.bandBg:GetPoint(1)) > select(4, root.bandBg:GetPoint(1)), "the nested band is indented")
    assertFalse(TR.IsBand(view, herb.node), "a gathered reagent is a row")
    assertFalse(herb.bandBg:IsShown(), "with no band fill")
    assertEqual(roles[herb.name], "body", "its name in the body token")
    assertEqual(rawget(herb.name, "__template"), "GameFontHighlightSmall", "in the row's small face")
    assertTrue(herb.cells.source:IsShown(), "and its Source cell")
    -- Review Focus 1: a skin switch repaints the band.
    local color = NS.Skin.Color
    NS.Skin.Color = function(name, ...)
        if name == "tc.headerBg" then return 0.1, 0.2, 0.3, 0.5 end
        return color(name, ...)
    end
    -- a selected band shows it (its card is up): the selection's wash and edge, still no stripe or hover
    assertFalse(TR.WashState(root).selected, "nothing selected yet")
    root.select:__fire("OnClick", "LeftButton")
    root = view:Rows()[1]
    assertTrue(TR.WashState(root).selected, "the selected band takes the selection")
    assertFalse(root.selEdge:IsShown(), "with no edge: a band takes the wash alone (round 4, the owner)")
    assertEqual(select(4, root.selFill:GetPoint(1)), select(4, root.bandBg:GetPoint(1)), "the wash inset with the band")
    assertFalse(on(last[root.frame], "stripe") or TR.WashState(root).hover, "and nothing else of the wash")
    assertFalse(TR.WashState(rowFor(view, I.herb)).selected, "no other row looks selected")
    NS.SkinRepaint()
    local got = rawget(root.bandBg, "__color")
    assertTrue(math.abs(got[3] - 0.3) < 1e-6 and math.abs(got[4] - 0.5) < 1e-6, "the switch repainted the band")
    view:Paint()
    assertTrue(TR.WashState(view:Rows()[1]).selected, "a repaint after the switch keeps the selection")
    NS.Skin.Color, NS.Skin.Text = color, text
    restore()
    c.done()
end)

test("tree rows: no row carries sub-text under its name", function()
    -- red under: v0.2.0's gray note ("Gathered · Herb", "Made by …") beside or under a row's name
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    for i, row in ipairs(view:Rows()) do
        assertTrue(row.note == nil, "row " .. i .. ": no note string")
        local note = row.node.note
        for _, region in ipairs(rawget(row.select, "__paintRegions") or {}) do
            if region:GetObjectType() == "FontString" and note and note ~= "" then
                assertFalse(region:GetText() == note, "row " .. i .. ": the note is not drawn")
            end
        end
    end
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
    local TREE = NS.Constants.TREE
    assertEqual(select(4, chrome.headerTexts.name:GetPoint(1)), TREE.TOGGLE + 2 + TREE.ICON + TREE.GAP,
        "the Reagent label sits over the depth-0 names, not the icons")
    RT.ShowRecipe(I.dagger)
    local herb = rowFor(RT.View(), I.herb)
    assertEqual(herb.cells.source:GetText(), L["Gathered"], "the Source cell is the kind word")
    assertEqual(herb.cells.have:GetText(), L["%d/%d"]:format(0, herb.node.need), "the Have cell is the count")
    NS.Skin.SortHeaderBar = real
    c.done()
end)

test("tree chrome: rows stripe every other row through ListRow; the hover and the selection are distinct washes, the selection with a gold edge", function()
    -- red under: no stripe, no hover wash, a selection that reads as a hover (round 4, the owner: "make it
    -- more obvious which one is selected and which one is hovered": the skin's list.hover and list.sel
    -- are both gold under Ka0s Default), a selection with no edge, or a literal color (the header bands,
    -- rows 1 and 2 here, take no stripe or hover: the window redo's decision 2)
    local c = setup()
    local NS = c.NS
    local RT, TR = NS.RecipeTree, NS.TreeRows
    local follows = { ["tc.rowHover"] = "list.hover", ["tc.rowSel"] = "list.sel", ["tc.rowSelEdge"] = "tab.onLine" }
    for token, lib in pairs(follows) do
        assertEqual(NS.SKIN_TOKENS[token] and NS.SKIN_TOKENS[token].follow, lib, token .. " follows " .. lib)
    end
    local hover, sel = NS.SKIN_TOKENS["tc.rowHover"].default, NS.SKIN_TOKENS["tc.rowSel"].default
    assertTrue(hover[1] == hover[3], "Ka0s Default's hover is a neutral light, not gold")
    assertTrue(sel[3] < sel[1] and sel[4] > hover[4], "its selection gold, and stronger than the hover")
    -- skinning-§7: an owner hover or selection token never defaults fainter than the library's list.* own
    assertTrue(hover[4] >= 0.16 and sel[4] >= 0.26, "no fainter than Ka0s Default's list.hover (.16) and list.sel (.26)")
    local last, restore = spyWashes(NS)
    RT.ShowRecipe(I.dagger)
    local rows = RT.View():Rows()
    assertTrue(#rows >= 4, "the root, the bar band, its ore and the herb")
    assertTrue(rows[1].isBand and rows[2].isBand, "rows 1 and 2 are bands")
    assertFalse(on(last[rows[1].frame], "stripe"), "a band: no stripe")
    assertFalse(on(last[rows[2].frame], "stripe"), "a band: no stripe on an even row either")
    assertFalse(on(last[rows[3].frame], "stripe"), "row 3 plain")
    assertTrue(on(last[rows[4].frame], "stripe"), "row 4 striped")
    assertFalse(on(last[rows[4].frame], "hover") or on(last[rows[4].frame], "selected"), "ListRow paints the stripe alone")
    rows[4].select:__fire("OnClick")
    rows = RT.View():Rows()
    assertTrue(TR.WashState(rows[4]).selected, "the selected row")
    assertTrue(rows[4].selEdge:IsShown() and rows[4].selEdge:GetWidth() == NS.Constants.TREE.SEL_EDGE, "with its edge")
    assertTrue(rawget(rows[4].selFill, "__color") ~= nil, "painted from its token")
    assertFalse(TR.WashState(rows[3]).selected, "only that one")
    rows[3].select:__fire("OnEnter")
    assertTrue(TR.WashState(rows[3]).hover, "hover")
    assertFalse(TR.WashState(rows[3]).selected or rows[3].selEdge:IsShown(), "a hover is no selection")
    rows[3].select:__fire("OnLeave")
    assertFalse(TR.WashState(rows[3]).hover, "the leave restores it")
    assertFalse(on(last[rows[3].frame], "stripe"), "to its own state")
    rows[4].select:__fire("OnEnter")
    local both = TR.WashState(rows[4])
    assertTrue(both.selected and both.hover, "the selected row under the pointer shows both")
    rows[4].select:__fire("OnLeave")
    restore()
    c.done()
end)

-- Records the game tooltip's item fills and lines (owner ruling 8) on the case's GameTooltip; answers
-- the tooltip and a restore.
local function recordItemTip(m)
    local gt = m.GameTooltip
    local saved = {}
    for _, k in ipairs({ "SetItemByID", "AddLine", "SetText", "SetOwner", "GetOwner" }) do saved[k] = rawget(gt, k) end
    gt.items, gt.lines = {}, {}
    rawset(gt, "SetItemByID", function(self, id)
        self.lines = {}
        self.items[#self.items + 1] = id
    end)
    rawset(gt, "AddLine", function(self, text) self.lines[#self.lines + 1] = tostring(text) end)
    rawset(gt, "SetText", function(self, text) self.lines = { tostring(text) } end)
    rawset(gt, "SetOwner", function(self, owner) self.__owner = owner end)
    rawset(gt, "GetOwner", function(self) return self.__owner end)
    return gt, function() for k, v in pairs(saved) do rawset(gt, k, v) end end
end

test("tree chrome: every row has a tooltip", function()
    -- red under: a row with no OnEnter tooltip, one with no title or no line, or one passed a skin
    -- the library cannot resolve (NS.Skin, a facade table: every color nil, the badge color lost).
    -- Since owner ruling 8 the recipe root keeps the Ka0s line tooltip and a reagent row is the game's
    -- item tooltip; since the window redo's R3 the row adds no Source line (its Source column says it).
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local shown, real = {}, Tip.ShowLines
    Tip.ShowLines = function(el, title, lines, ...)
        shown[#shown + 1] = { el = el, title = title, lines = lines }
        return real(el, title, lines, ...)
    end
    local gt, restoreTip = recordItemTip(c.m)
    local pairsSeen, realDouble = {}, gt.AddDoubleLine
    gt.AddDoubleLine = function(self, left, right, lr, lg, lb, rr, rg, rb, ...)
        pairsSeen[#pairsSeen + 1] = { left = left, right = right, rgb = { rr, rg, rb } }
        return realDouble(self, left, right, lr, lg, lb, rr, rg, rb, ...)
    end
    RT.ShowRecipe(I.dagger)
    local rows = RT.View():Rows()
    assertTrue(#rows >= 3)
    for i, row in ipairs(rows) do
        local before, items = #shown, #gt.items
        row.select:__fire("OnEnter")
        if i == 1 then
            assertEqual(#shown, before + 1, "the recipe root opens the Ka0s tooltip")
            local got = shown[#shown]
            assertEqual(got.title, row.node.name, "titled by the recipe's name")
            assertTrue(type(got.lines) == "table" and #got.lines >= 1, "at least one line")
        else
            assertEqual(#gt.items, items + 1, "row " .. i .. " opens the game's item tooltip")
            assertEqual(gt.items[#gt.items], row.node.itemID, "row " .. i .. ": for its item")
            assertEqual(#shown, before, "row " .. i .. ": not the Ka0s tooltip")
        end
        row.select:__fire("OnLeave")
    end
    local herb = rowFor(RT.View(), I.herb)
    pairsSeen = {}
    herb.select:__fire("OnEnter")
    assertEqual(#pairsSeen, 0, "no Source pair on the item tooltip (the Source column says it)")
    herb.select:__fire("OnLeave")
    gt.AddDoubleLine = realDouble
    restoreTip()
    Tip.ShowLines = real
    c.done()
end)

test("tree rows: a reagent row's tooltip is the game item tooltip, then Need and Have, then one hint line; a recipe row keeps the Ka0s tooltip", function()
    -- red under: a reagent row's Ka0s line tooltip (owner ruling 8), its need and count missing, more
    -- than the need and one hint after the item (the window redo's spec 6: the note, the Source and the
    -- first click hint are on the card and in the columns), or the recipe root switched to the item
    -- tooltip
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local shown, real = 0, Tip.ShowLines
    Tip.ShowLines = function(...)
        shown = shown + 1
        return real(...)
    end
    local gt, restoreTip = recordItemTip(c.m)
    RT.ShowRecipe(I.dagger)
    local herb = rowFor(RT.View(), I.herb)
    herb.select:__fire("OnEnter")
    assertEqual(gt.items[#gt.items], I.herb, "the herb's item tooltip")
    assertTrue(gt:GetOwner() == herb.select, "owned by the row")
    local need = L["Need %d · Have %d"]:format(herb.node.need or 0, herb.node.have or 0)
    local hint = L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"]
    assertEqual(table.concat(gt.lines, " / "), need .. " / " .. hint, "the need, then one hint line")
    herb.node.note = L["made from itself"]
    assertEqual(#NS.TreeRows.ItemExtras(RT.View(), herb.node), 2, "a note stays on the card, not in the tooltip")
    herb.node.note = nil
    local extras = NS.TreeRows.ItemExtras(RT.View(), herb.node)
    assertEqual(extras[2].token, "gtip.muted", "the hint in the hint token")
    assertTrue(extras[2].wrap == false, "the hint kept to one line (wrap = false)")
    -- a view that is not live (test mode, a static view): Ctrl, Shift and Right-click do nothing there,
    -- so no hint line promises them; the need line stays
    local still = NS.TreeRows.ItemExtras({ static = true }, herb.node)
    assertEqual(#still, 1, "a static view: the need line alone")
    assertEqual(still[1].left, need, "the need line")
    NS.State.testMode = true
    assertEqual(#NS.TreeRows.ItemExtras(RT.View(), herb.node), 1, "test mode: the need line alone")
    NS.State.testMode = false
    herb.select:__fire("OnLeave")
    assertEqual(shown, 0, "no Ka0s tooltip on a reagent row")
    -- the mat view (round 3 R4, the Mats tree's job): its root (the mat) is an item; the recipe root
    -- keeps the Ka0s tooltip
    RT.ShowUsedIn(I.herb)
    local mat = RT.View():Rows()[1]
    local items = #gt.items
    mat.select:__fire("OnEnter")
    assertEqual(#gt.items, items + 1, "the mat root's item tooltip")
    assertEqual(gt.items[#gt.items], I.herb)
    assertEqual(table.concat(gt.lines, " / "), L["Held: %d"]:format(mat.node.have or 0) .. " / " .. hint,
        "the mat: what is held, then one hint line")
    mat.select:__fire("OnLeave")
    RT.ShowRecipe(I.dagger)
    local root = RT.View():Rows()[1]
    root.select:__fire("OnEnter")
    assertEqual(shown, 1, "the recipe root keeps the Ka0s tooltip")
    assertEqual(#gt.items, items + 1, "and opens no item tooltip")
    root.select:__fire("OnLeave")
    restoreTip()
    Tip.ShowLines = real
    c.done()
end)

test("tree chrome: a repaint under a still pointer re-shows the hovered row's tooltip", function()
    -- red under: a tooltip filled only on OnEnter (a rebuild leaves the old count or node up)
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local shown, real = {}, NS.Tooltip.ShowItem
    NS.Tooltip.ShowItem = function(el, itemID, ...)
        shown[#shown + 1] = { el = el, itemID = itemID }
        return real(el, itemID, ...)
    end
    RT.ShowRecipe(I.dagger)
    local row = RT.View():Rows()[2]
    row.select:__fire("OnEnter")
    local before = #shown
    RT.View():Refresh()
    assertEqual(#shown, before + 1, "the rebuild re-showed it")
    assertEqual(shown[#shown].itemID, RT.View():Rows()[2].node.itemID, "for the node now under the pointer")
    row.select:__fire("OnLeave")
    before = #shown
    RT.View():Refresh()
    assertEqual(#shown, before, "not once the pointer left")
    row.toggle:__fire("OnEnter")
    RT.View():Refresh()
    assertEqual(#shown, before, "nor for the toggle's hover, which opens none")
    row.toggle:__fire("OnLeave")
    NS.Tooltip.ShowItem = real
    c.done()
end)

test("tree chrome: docked, a row's tooltip groups the Professions window with ours", function()
    -- red under: the window alone as the group docked (a no-room fallback lands over ProfessionsFrame)
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local group, real = nil, Tip.ShowLines
    Tip.ShowLines = function(el, title, lines, kind, opts, ...)
        group = opts and opts.group
        return real(el, title, lines, kind, opts, ...)
    end
    openHost(c, P)
    RT.ShowRecipe(I.dagger)
    assertEqual(RT.Placement(), "docked")
    local row = RT.View():Rows()[1]
    row.select:__fire("OnEnter")
    local g = type(group) == "function" and group() or group
    assertTrue(type(g) == "table" and g.main == RT.Frame(), "docked: our window leads the group")
    assertTrue(g.panels and g.panels[1] == P.pf, "with ProfessionsFrame beside it")
    row.select:__fire("OnLeave")
    RT.Float()
    row = RT.View():Rows()[1]
    row.select:__fire("OnEnter")
    g = type(group) == "function" and group() or group
    assertTrue(g == RT.Frame(), "floating: the window alone")
    row.select:__fire("OnLeave")
    Tip.ShowLines = real
    c.done()
end)

test("tree chrome: a row's name never runs under the Source and Have cells", function()
    -- red under: a name anchored LEFT only, unbounded and wrapping (a long name over the cells)
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local TREE = NS.Constants.TREE
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    view:Layout(NS.Constants.RECIPE_TREE.W)
    local paneW = view.treeWidth
    assertTrue(type(paneW) == "number" and paneW > 0, "the view knows its tree pane's width")
    for i, row in ipairs(view:Rows()) do
        local fixed = row.isBand and TREE.COL_HAVE or (TREE.COL_SOURCE + TREE.COL_HAVE)
        local depth = (tonumber(row.node.depth) or -1) + 1
        local avail = paneW - depth * TREE.INDENT - TREE.TOGGLE - 2 - TREE.ICON - TREE.GAP - fixed - TREE.GAP
        local w = row.name:GetWidth()
        assertTrue(w > 0 and w <= avail, ("row %d: name width %s within %s"):format(i, tostring(w), avail))
        assertFalse(row.name:CanWordWrap(), "row " .. i .. ": one line, cut with an ellipsis")
    end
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
    RT.ShowItem(I.herb)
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
    assertTrue(c.m.LibStub("LibKa0s-Core-1.0").__pxStops[RT.Frame()] == true,
        "our window is a registered pixel stop (LibKa0s#132), so no walk passes above it")
    assertEqual(Env.keys(P.pf), before, "ProfessionsFrame's own keys are unchanged")
    c.done()
end)

test("tree chrome: the Footer's pixel watch stops at our window (LibKa0s#132)", function()
    -- red under: NS.MakeFooter without pixelStopAt (the Footer's walk post-hooks SetScale on UIParent)
    local c, P = setup({ noLoad = true })
    local RT = c.NS.RecipeTree
    -- UIParent as no watch has seen it yet: earlier surfaces (the mats bar) already post-hooked it,
    -- and the library hooks a frame once, so without this the check below could not go red
    local CoreLib, ui = c.m.LibStub("LibKa0s-Core-1.0"), c.m.UIParent
    local scale, hooked = CoreLib.__pxScales[ui], rawget(ui, "SetScale")
    CoreLib.__pxScales[ui] = nil
    rawset(ui, "SetScale", nil)
    P.load()
    openHost(c, P)
    assertEqual(RT.Placement(), "docked")
    local docked = rawget(ui, "SetScale")
    RT.Float()
    assertEqual(RT.Placement(), "floating")
    local floating = rawget(ui, "SetScale")
    CoreLib.__pxScales[ui] = CoreLib.__pxScales[ui] or scale
    rawset(ui, "SetScale", rawget(ui, "SetScale") or hooked)
    assertTrue(rawget(RT.Frame(), "SetScale") ~= nil, "the watch ran on our window")
    assertTrue(docked == nil, "docked: nothing written on UIParent")
    assertTrue(floating == nil, "floating: nothing written on UIParent")
    c.done()
end)

test("tree chrome: the action bar holds Add to tracker ×N and Add to shopping list, no stepper, sending TRACK_ADD and SHOP_ADD", function()
    -- red under: the stepper back on the bar (round 4, the owner: "remove this from the recipe tree
    -- window"), messages without the qty, or the buttons left in a host-built footer
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local bar = RT.Chrome().actionBar
    local act = view:Actions()
    for _, k in ipairs({ "track", "shop" }) do
        assertTrue(act[k]:GetParent() == bar, k .. " sits in the chrome's action bar")
    end
    for _, k in ipairs({ "minus", "plus", "qty" }) do assertEqual(act[k], nil, "no stepper: " .. k) end
    view:SetQty(3)
    assertEqual(view:Qty(), 3)
    assertEqual(rowFor(view, I.bar).node.need, 6, "SetQty still scales the tree")
    assertEqual(act.track.Text:GetText(), NS.L["Add to tracker ×%d"]:format(3))
    act.track:__fire("OnClick")
    act.shop:__fire("OnClick")
    assertEqual(c.got.TRACK_ADD[1][1], I.dagger, "TRACK_ADD(recipeID, qty)")
    assertEqual(c.got.TRACK_ADD[1][2], 3)
    assertEqual(c.got.SHOP_ADD[1][1], I.dagger, "SHOP_ADD(recipeID, qty)")
    assertEqual(c.got.SHOP_ADD[1][2], 3)
    assertFalse(NS.ShoppingWindow.IsShown(), "no vendor mat here: an add of nothing opens no list (test_shopping: an add opens it)")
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
