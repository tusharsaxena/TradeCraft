-- tests/test_tree_nav.lua — a Recipe tree row's moves (modules/TreeNav.lua, v0.2.0's M4, its spec 7;
-- round 3 R4 retired the Mats tree; round 4 took the row's ↗ away): Ctrl-click and Shift-click, the right-click
-- menu (its first row shows where the row's item is used) and Show in Professions. Review Focus 5's
-- mats bar route (the mat view floating and docked, in combat, stood down) is here, on this fixture's
-- fake Professions window.
--
-- The fixture is tests/tree_env.lua's (a fake ProfessionsFrame and the frame fidelity) over the kit's
-- invented recipes: the dagger takes the bar (made by two smelts) and the herb (made by nothing), the
-- potion takes the herb too, and the enchant makes no item. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local rowFor = Env.rowFor

-- A fresh instance whose items have chat links and whose chat box takes them (c.links).
local function setup(opts)
    local c, P = Env.setup(T, opts)
    c.links = {}
    c.m.C_Item.GetItemInfo = function(id) return "Fixture " .. id, ("|cffffffff|Hitem:%d::::::::|h[Fixture]|h|r"):format(id) end
    c.m.ChatEdit_InsertLink = function(link) c.links[#c.links + 1] = link return true end
    return c, P
end

-- Every NS.Widgets.ContextMenu call, recorded instead of opened.
local function spyMenu(NS)
    local menus = {}
    NS.Widgets.ContextMenu = function(anchor, rows, opts)
        menus[#menus + 1] = { anchor = anchor, rows = rows, opts = opts }
        return {}
    end
    return menus
end

local function rowKeys(rows)
    local out = {}
    for i, r in ipairs(rows) do out[i] = tostring(r.value) end
    return table.concat(out, ",")
end

local function menuRow(rows, value)
    for _, r in ipairs(rows) do if r.value == value then return r end end
    return nil
end

local function isDisabled(r)
    if type(r.disabled) == "function" then return r.disabled() == true end
    return r.disabled == true
end

local function rightClick(row) row.select:__fire("OnClick", "RightButton") end

-- ── the window redo's R1: header bands, narrow and long content (round 4: no go column) ────

test("tree rows: a plain click on a band folds and unfolds it; Ctrl-click, Shift-click and right-click keep their meanings", function()
    -- red under: a band whose click only selects (the chevron the one way to fold), or a modified
    -- click that folds as well
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local menus = spyMenu(NS)
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local bar = rowFor(view, I.bar)
    local key = bar.node.key
    assertTrue(view:IsExpanded(key), "the short bar starts open")
    assertTrue(rowFor(view, I.ore) ~= nil, "its ore shows")
    rowFor(view, I.bar).select:__fire("OnClick", "LeftButton")
    assertFalse(view:IsExpanded(key), "a plain click folds it")
    assertTrue(rowFor(view, I.ore) == nil, "its ore is gone")
    assertEqual(view:Selected(), key, "and its card shows")
    rowFor(view, I.bar).select:__fire("OnClick", "LeftButton")
    assertTrue(view:IsExpanded(key), "a second click unfolds it")
    assertTrue(rowFor(view, I.ore) ~= nil, "its ore is back")
    rightClick(rowFor(view, I.bar))
    assertEqual(#menus, 1, "a right-click opens the row menu")
    assertTrue(view:IsExpanded(key), "and folds nothing")
    P.shift = true
    rowFor(view, I.bar).select:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(#c.links, 1, "a Shift-click links")
    assertTrue(view:IsExpanded(key), "and folds nothing")
    P.ctrl = true
    rowFor(view, I.bar).select:__fire("OnClick", "LeftButton")
    P.ctrl = false
    assertEqual(view:Selected(), key, "a Ctrl-click shows where it's used")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on its card's Used in tab")
    assertTrue(view:IsExpanded(key), "and folds nothing")
    c.done()
end)

test("tree rows: a plain click on the root band shows the recipe card and folds nothing; its chevron folds it", function()
    -- red under: the way back to the recipe card collapsing the whole tree (the R1 review: root band
    -- click = select only, pending the owner's ruling)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RT, TR = NS.RecipeTree, NS.TreeRows
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local count = #view:Rows()
    rowFor(view, I.herb).select:__fire("OnClick", "LeftButton")
    assertEqual(view:Selected(), rowFor(view, I.herb).node.key, "the herb's card")
    local root = view:Rows()[1]
    local key = root.node.key
    root.select:__fire("OnClick", "LeftButton")
    assertEqual(view:Selected(), key, "the root's card is back")
    assertTrue(view:IsExpanded(key), "the tree stays open")
    assertEqual(#view:Rows(), count, "every row still shows")
    local _, lines = TR.Tooltip(view, root.node)
    local hinted = false
    for _, l in ipairs(lines) do hinted = hinted or l == L["Click: show its card · Double-click or the arrow: fold or unfold it"] end
    assertTrue(hinted, "its hint says so")
    view:Rows()[1].toggle:__fire("OnClick")
    assertFalse(view:IsExpanded(key), "the chevron folds the root")
    assertEqual(#view:Rows(), 1, "down to the band")
    c.done()
end)

test("tree rows: a double-click on the root band folds and unfolds the tree; on a nested band it adds nothing to the first click's fold", function()
    -- red under: a root band with no double-click fold (round 4, the owner: "double-clicking on the
    -- header should also expand/collapse that tree node"), or a nested band a double-click folds and
    -- unfolds again (the client sends its second click as OnDoubleClick in place of OnClick)
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local count = #view:Rows()
    local root = view:Rows()[1]
    local key = root.node.key
    root.select:__fire("OnClick", "LeftButton")
    root.select:__fire("OnDoubleClick", "LeftButton")
    assertFalse(view:IsExpanded(key), "the double-click folds the root")
    assertEqual(#view:Rows(), 1, "down to the band")
    assertEqual(view:Selected(), key, "and keeps its card")
    view:Rows()[1].select:__fire("OnClick", "LeftButton")
    view:Rows()[1].select:__fire("OnDoubleClick", "LeftButton")
    assertTrue(view:IsExpanded(key), "a second double-click unfolds it")
    assertEqual(#view:Rows(), count, "every row back")
    local bar = rowFor(view, I.bar)
    local barKey = bar.node.key
    local open = view:IsExpanded(barKey)
    bar.select:__fire("OnClick", "LeftButton")
    rowFor(view, I.bar).select:__fire("OnDoubleClick", "LeftButton")
    assertEqual(view:IsExpanded(barKey), not open, "a nested band: the first click's fold stands")
    c.done()
end)

test("tree rows: no row carries a ↗ mark or a go column; the Have cell sits at the row's right edge and the name ends before the cells", function()
    -- red under: round 3's ↗ mark or its 22 px go column back on a row or in the column header (round 4,
    -- the owner: "remove these icons from the tree view"), or a name that runs under the cells
    local c = setup()
    local NS = c.NS
    local RT, TR = NS.RecipeTree, NS.TreeRows
    local TREE = NS.Constants.TREE
    assertEqual(TR.GO_W, nil, "no go column width")
    assertEqual(TREE.GO_W, nil, "nor its constant")
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    view:Layout(NS.Constants.RECIPE_TREE.W)
    local chrome = RT.Chrome()
    assertEqual(chrome.headerTexts.go, nil, "the column header has no go column")
    assertEqual(select(4, chrome.headerTexts.have:GetPoint(1)), -TREE.GAP, "the Have label at the right edge")
    for i, row in ipairs(view:Rows()) do
        assertEqual(row.mark, nil, "row " .. i .. ": no mark")
        assertEqual(select(4, row.cells.have:GetPoint(1)), -TREE.GAP, "row " .. i .. ": the Have cell at the right edge")
        local depth = (tonumber(row.node.depth) or -1) + 1
        local nameRight = depth * TREE.INDENT + TREE.TOGGLE + 2 + TREE.ICON + TREE.GAP + row.name:GetWidth()
        local cells = row.isBand and row.countRight or row.fixedRight
        assertTrue(nameRight <= view.treeWidth - cells - TREE.GAP, "row " .. i .. ": the name ends before the cells")
    end
    c.done()
end)
-- A six-level crafted chain (the root and five crafted levels under it), each name 40 characters.
local function longChain()
    local name = ("Elixir of the Forty Character Long Names"):sub(1, 40)
    assert(#name == 40)
    local root = { key = "r", name = name, depth = -1, root = true, recipeID = 990900, itemID = 990800,
                   kind = "crafted", need = 1, have = 0, children = {} }
    local parent = root
    for d = 0, 4 do
        local node = { key = "n" .. d, name = name, depth = d, kind = "crafted", need = 2, have = 0,
                       itemID = 990801 + d, children = {} }
        parent.children[1] = node
        parent.children[2] = { key = "g" .. d, name = name, depth = d, kind = "gathered", need = 1, have = 0,
                               itemID = 990811 + d, children = {} }
        parent = node
    end
    return root
end

test("tree rows: a 40-character name truncates before Source; a six-level chain indents and folds", function()
    -- red under: a name that runs under the Source cell at depth, a nested band at the root's indent,
    -- or a deep band that does not fold (Review Focus 2)
    local c = setup()
    local NS = c.NS
    local RT, TR = NS.RecipeTree, NS.TreeRows
    local TREE = NS.Constants.TREE
    RT.Show()
    local view = RT.View()
    view:ShowNode(longChain(), "")
    view:Layout(NS.Constants.RECIPE_TREE.W)
    local rows = view:Rows()
    assertEqual(#rows, 11, "the root, five crafted levels and a gathered leaf at each")
    local sourceLeft = view.treeWidth - TREE.COL_HAVE - TREE.COL_SOURCE
    local lastIndent = -1
    for i, row in ipairs(rows) do
        local depth = row.node.depth + 1
        local x = select(4, row.toggle:GetPoint(1))
        assertEqual(x, depth * TREE.INDENT, "row " .. i .. ": indented by its depth")
        local nameLeft = x + TREE.TOGGLE + 2 + TREE.ICON + TREE.GAP
        local w = row.name:GetWidth()
        assertTrue(w > 0, "row " .. i .. ": the name keeps some room")
        assertFalse(row.name:CanWordWrap(), "row " .. i .. ": one line, cut with an ellipsis")
        if not TR.IsBand(view, row.node) then
            assertTrue(nameLeft + w <= sourceLeft, ("row %d: the name (to %d) ends before Source (%d)"):format(i, nameLeft + w, sourceLeft))
        else
            assertTrue(x > lastIndent, "row " .. i .. ": each band deeper than the last")
            lastIndent = x
        end
    end
    local deep = rows[4]   -- the third crafted level (n2), a band
    assertEqual(deep.node.key, "n2")
    deep.select:__fire("OnClick", "LeftButton")
    assertEqual(#view:Rows(), 7, "folding the depth-2 band hides the four rows under it")
    rows = view:Rows()
    rows[4].select:__fire("OnClick", "LeftButton")
    assertEqual(#view:Rows(), 11, "and unfolding brings them back")
    c.done()
end)

-- ── the row: Ctrl-click, Shift-click ────────────────────────────────────────────────────────

test("tree nav: Ctrl-click and the menu's first row show where a row's item is used; a node with no item has it disabled", function()
    -- red under: Ctrl-click or the menu still reaching for the retired Mats tree, a menu row that
    -- opens nothing, or an enabled row on an enchant root (it makes no item)
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT, TN = NS.RecipeTree, NS.TreeNav
    local menus = spyMenu(NS)
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local herb = rowFor(view, I.herb)
    assertEqual(TN.UsedInTarget(herb.node), I.herb, "a reagent's target is its item")
    P.ctrl = true
    herb.select:__fire("OnClick", "LeftButton")
    P.ctrl = false
    assertEqual(view:Selected(), herb.node.key, "Ctrl-click selects the reagent")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on its Used in tab")
    assertEqual(RT.Current(), I.dagger, "the tree kept its recipe")
    rightClick(rowFor(view, I.bar))
    local first = menus[1].rows[1]
    assertEqual(first.value, "usedIn", "the menu's first row")
    assertEqual(first.label, L["Show where it's used"])
    assertFalse(isDisabled(first), "live on a row with an item")
    first.onClick("usedIn", first)
    assertEqual(view:Selected(), rowFor(view, I.bar).node.key, "the menu row selects the bar")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on Used in")
    local made = view:Node().itemID
    rightClick(view:Rows()[1])
    menus[2].rows[1].onClick("usedIn", menus[2].rows[1])
    local root = RT.Root()
    assertTrue(root.itemID == made and root.mat == true, "the root's row opens the mat view of its made item")
    RT.ShowRecipe(I.enchant)
    local enchant = RT.View():Rows()[1]
    assertTrue(TN.UsedInTarget(enchant.node) == nil, "an enchant makes no item")
    rightClick(enchant)
    local row = menus[3].rows[1]
    assertEqual(row.value, "usedIn")
    assertTrue(isDisabled(row), "disabled with no item")
    assertEqual(row.tooltip, L["This row has no item"], "and says why")
    assertFalse(TN.ShowUsedIn(RT.View(), enchant.node), "and shows nothing")
    assertEqual(RT.Current(), I.enchant, "the tree stays on the enchant")
    c.done()
end)

test("tree nav: Shift-click links to chat and opens nothing", function()
    -- red under: a modified click read as a plain select, or a link that also opens or selects
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    P.shift = true
    rowFor(RT.View(), I.herb).select:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(#c.links, 1, "one link")
    assertTrue(c.links[1]:find("|Hitem:" .. I.herb, 1, true) ~= nil, "the herb's")
    assertEqual(RT.View():Selected(), nil, "and nothing selected")
    assertEqual(RT.Current(), I.dagger, "the Recipe tree kept its recipe")
    c.done()
end)

-- ── the auction house (owner feedback 2026-12-18): Shift-click searches the open AH ───────────

-- A shown frame stand-in: IsShown / IsVisible answer `shown`.
local function shownFrame(shown, extra)
    local f = extra or {}
    f.IsShown = function() return shown end
    f.IsVisible = function() return shown end
    return f
end

-- The modern AH (AuctionHouseFrame.SearchBar), shown, its box and search recorded on `ah`.
local function modernAH(c, boxShown)
    local ah = { text = nil, searches = 0 }
    local box = shownFrame(boxShown ~= false, { SetText = function(_, t) ah.text = t end })
    local bar = shownFrame(boxShown ~= false, { SearchBox = box, StartSearch = function() ah.searches = ah.searches + 1 end })
    c.m.AuctionHouseFrame = shownFrame(true, { SearchBar = bar })
    return ah
end

test("tree nav: Shift-click with the auction house open puts the item's name in its search box and searches", function()
    -- red under: a Shift-click that links to chat while the AH is open (the owner's report)
    local c, P = setup()
    local NS = c.NS
    local ah = modernAH(c)
    NS.RecipeTree.ShowRecipe(I.dagger)
    P.shift = true
    rowFor(NS.RecipeTree.View(), I.herb).select:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(ah.text, NS.Compat.ItemName(I.herb), "the herb's name in the AH search box")
    assertEqual(ah.searches, 1, "and the search runs")
    assertEqual(#c.links, 0, "nothing linked to chat")
    c.done()
end)

test("tree nav: Shift-click on the legacy auction house fills BrowseName and searches", function()
    -- red under: a search that reads only the modern AH frame
    local c = setup()
    local NS = c.NS
    local got, searched = nil, 0
    c.m.AuctionFrame = shownFrame(true)
    c.m.BrowseName = shownFrame(true, { SetText = function(_, t) got = t end })
    c.m.AuctionFrameBrowse_Search = function() searched = searched + 1 end
    assertTrue(NS.TreeNav.LinkItem(I.herb), "answered")
    assertEqual(got, NS.Compat.ItemName(I.herb), "the name in BrowseName")
    assertEqual(searched, 1, "the browse search runs")
    assertEqual(#c.links, 0, "nothing linked to chat")
    c.done()
end)

test("tree nav: AH open with no Blizzard search box visible falls to the chat link quietly", function()
    -- red under: an 'Open the chat box' line while Auctionator's Shopping tab (which hooks the link) is on top
    local c = setup()
    local NS = c.NS
    modernAH(c, false)
    local printed = {}
    NS.Print = function(s) printed[#printed + 1] = s end
    c.m.ChatEdit_InsertLink = function() return false end
    NS.TreeNav.LinkItem(I.herb)
    assertEqual(#printed, 0, "no line while the AH is open")
    c.done()
end)

test("tree nav: AH open and the item not cached: the loading line, no search", function()
    -- red under: a search for a nil name
    local c = setup()
    local NS = c.NS
    local ah = modernAH(c)
    c.m.C_Item.GetItemNameByID = function() return nil end
    local printed = {}
    NS.Print = function(s) printed[#printed + 1] = s end
    assertFalse(NS.TreeNav.LinkItem(I.herb), "not searched")
    assertEqual(ah.text, nil, "the box untouched")
    assertEqual(printed[1], NS.L["Item %d is still loading. Shift-click it again in a moment."]:format(I.herb), "the loading line")
    c.done()
end)

-- ── the menu ────────────────────────────────────────────────────────────────────────────────

test("tree nav: the right-click menu offers Show where it's used, Show in Professions, Link to chat, Add to shopping list, Add to tracker", function()
    -- red under: the client's own menu, rows in another order, Show in Professions for an unlearned
    -- recipe, or shopping and tracking offered on a reagent
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    local menus = spyMenu(NS)
    c.m.C_TradeSkillUI = c.m.C_TradeSkillUI or {}
    c.m.C_TradeSkillUI.OpenRecipe = function() end
    c.learn(I.dagger)
    RT.ShowRecipe(I.dagger)
    local root = RT.View():Rows()[1]
    rightClick(root)
    assertEqual(#menus, 1, "one menu")
    local rows = menus[1].rows
    assertEqual(rowKeys(rows), "usedIn,professions,link,shop,track", "a known recipe root")
    local labels = {}
    for i, r in ipairs(rows) do labels[i] = r.label end
    assertEqual(table.concat(labels, " · "), table.concat({ L["Show where it's used"], L["Show in Professions"],
        L["Link to chat"], L["Add to shopping list"], L["Add to tracker"] }, " · "), "its labels")
    assertTrue(menus[1].anchor == root.frame, "opened on the row")
    assertTrue(menus[1].opts.cursor == true and menus[1].opts.owner == "TradeCraft", "at the pointer, owned")
    rightClick(rowFor(RT.View(), I.herb))
    assertEqual(rowKeys(menus[2].rows), "usedIn,link", "a reagent: no shopping or tracking")
    menuRow(rows, "shop").onClick("shop", menuRow(rows, "shop"))
    menuRow(rows, "track").onClick("track", menuRow(rows, "track"))
    local shop, track = c.got.SHOP_ADD, c.got.TRACK_ADD
    assertEqual(shop[#shop][1], I.dagger)
    assertEqual(shop[#shop][2], 1)
    assertEqual(track[#track][1], I.dagger)
    assertEqual(track[#track][2], 1)
    RT.ShowRecipe(I.potion)
    rightClick(RT.View():Rows()[1])
    assertEqual(rowKeys(menus[3].rows), "usedIn,link,shop,track", "an unlearned recipe: no Show in Professions")
    c.done()
end)

-- ── Show in Professions ─────────────────────────────────────────────────────────────────────

test("tree nav: Show in Professions calls only C_TradeSkillUI.OpenRecipe, refuses in combat with one line, and is absent without the API", function()
    -- red under: a selection through anything but the documented call, a call in combat, or a row
    -- offered on a client without the API
    local c = setup()
    local NS, m = c.NS, c.m
    local RT, TN = NS.RecipeTree, NS.TreeNav
    local menus = spyMenu(NS)
    local calls = {}
    m.C_TradeSkillUI = m.C_TradeSkillUI or {}
    m.C_TradeSkillUI.OpenRecipe = function(id) calls[#calls + 1] = id end
    c.learn(I.dagger)
    RT.ShowRecipe(I.dagger)
    rightClick(RT.View():Rows()[1])
    local row = menuRow(menus[1].rows, "professions")
    assertTrue(row ~= nil, "offered for a known recipe")
    row.onClick("professions", row)
    assertEqual(#calls, 1, "exactly one call")
    assertEqual(calls[1], I.dagger, "with the recipe id")
    m.inCombat = true
    local printed = #m.__printed()
    assertFalse(TN.ShowInProfessions(I.dagger), "refused in combat")
    assertEqual(#m.__printed(), printed + 1, "with one line")
    assertEqual(#calls, 1, "and no call")
    rightClick(RT.View():Rows()[1])
    assertTrue(menuRow(menus[2].rows, "professions") == nil, "not offered in combat")
    m.inCombat = false
    NS.Constants.NAV.SHOW_IN_PROFESSIONS = false
    rightClick(RT.View():Rows()[1])
    assertTrue(menuRow(menus[3].rows, "professions") == nil, "the kill switch drops it")
    assertFalse(TN.ShowInProfessions(I.dagger))
    NS.Constants.NAV.SHOW_IN_PROFESSIONS = true
    m.C_TradeSkillUI.OpenRecipe = nil
    rightClick(RT.View():Rows()[1])
    assertTrue(menuRow(menus[4].rows, "professions") == nil, "absent without the API")
    assertFalse(NS.Compat.OpenRecipe(I.dagger), "and Compat answers false")
    assertEqual(#calls, 1)
    c.done()
end)

-- ── M4 review: test mode, the menu's close, bad ids ─────────────────────────────────────────

test("tree nav: test mode acts on nothing through the menu or Ctrl-click", function()
    -- red under: a sample row's menu or Ctrl-click sending real messages or showing where a sample
    -- item is used
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local menus = spyMenu(NS)
    RT.Show()
    NS.ToggleTestMode()
    assertTrue(NS.IsTestMode() and RT.IsShown(), "the Recipe tree shows the sample")
    local rows = RT.View():Rows()
    assertTrue(#rows >= 2, "the sample's rows")
    rightClick(rows[1])
    rightClick(rows[2])
    assertEqual(#menus, 0, "no menu on a sample row")
    P.ctrl = true
    rows[2].select:__fire("OnClick", "LeftButton")
    P.ctrl = false
    assertTrue(NS.TreeCard.Tab(RT.View()) ~= "usedIn", "Ctrl-click showed no Used in list")
    assertFalse(NS.TreeNav.ShowUsedIn(RT.View(), rows[2].node), "the route refuses on the sample")
    assertTrue(c.got.TRACK_ADD == nil and c.got.SHOP_ADD == nil, "nothing tracked or listed")
    NS.ToggleTestMode()
    c.done()
end)

test("tree nav: a window's hide closes its row menu; a stood-down menu row does nothing", function()
    -- red under: the shared menu left floating after Escape, /tc hide or the stand-down, or an orphaned
    -- Show in Professions still calling OpenRecipe
    local c = setup()
    local NS, m = c.NS, c.m
    local RT = NS.RecipeTree
    local menus = spyMenu(NS)
    local closes = 0
    NS.Widgets.CloseMenu = function() closes = closes + 1 end
    local calls = {}
    m.C_TradeSkillUI = m.C_TradeSkillUI or {}
    m.C_TradeSkillUI.OpenRecipe = function(id) calls[#calls + 1] = id end
    c.learn(I.dagger)
    RT.ShowRecipe(I.dagger)
    rightClick(RT.View():Rows()[1])
    RT.Hide()
    assertEqual(closes, 1, "the Recipe tree's hide closes its menu")
    RT.ShowRecipe(I.dagger)
    RT.Hide()
    assertEqual(closes, 1, "a window with no menu open closes nothing")
    RT.ShowRecipe(I.dagger)
    rightClick(RT.View():Rows()[1])
    local pro = menuRow(menus[#menus].rows, "professions")
    local shop = menuRow(menus[#menus].rows, "shop")
    assertTrue(pro ~= nil and shop ~= nil, "offered")
    NS.SetByPath("enabled", false)
    assertTrue(closes >= 2, "the stand-down closes it")
    pro.onClick("professions", pro)
    shop.onClick("shop", shop)
    assertEqual(#calls, 0, "an orphaned Show in Professions does nothing")
    assertTrue(c.got.SHOP_ADD == nil, "nor Add to shopping list")
    assertFalse(NS.TreeNav.ShowInProfessions(I.dagger), "refused while stood down")
    c.done()
end)

test("tree nav: Show in Professions is absent while a linked or guild profession is open", function()
    -- red under: OpenRecipe switching the Professions window away from another player's or the guild's view
    local c = setup()
    local NS, m = c.NS, c.m
    m.C_TradeSkillUI = m.C_TradeSkillUI or {}
    m.C_TradeSkillUI.OpenRecipe = function() end
    c.learn(I.dagger)
    local node = { recipeID = I.dagger }
    assertTrue(NS.TreeNav.CanShowInProfessions(node), "offered on the player's own view")
    m.C_TradeSkillUI.IsTradeSkillLinked = function() return true end
    assertFalse(NS.TreeNav.CanShowInProfessions(node), "not on a linked view")
    m.C_TradeSkillUI.IsTradeSkillLinked = function() return false end
    m.C_TradeSkillUI.IsTradeSkillGuild = function() return true end
    assertFalse(NS.TreeNav.CanShowInProfessions(node), "nor the guild's")
    c.done()
end)

test("tree nav: a Recipe tree item root offers Add to tracker and Add to shopping list on its maker while it is learned", function()
    -- red under: an item root's menu missing the rows its action bar acts on
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local menus = spyMenu(NS)
    RT.ShowItem(I.bar)
    local root = RT.View():Rows()[1]
    local maker = root.node.recipeID
    assertTrue(maker ~= nil, "the bar's root carries its maker")
    rightClick(root)
    assertEqual(rowKeys(menus[1].rows), "usedIn,link,shop,track", "an item root with a maker")
    assertTrue(isDisabled(menuRow(menus[1].rows, "shop")), "an unlearned maker: disabled")
    c.learn(maker)
    RT.ShowItem(I.bar)
    rightClick(RT.View():Rows()[1])
    local shop = menuRow(menus[2].rows, "shop")
    assertFalse(isDisabled(shop), "a learned maker: live")
    shop.onClick("shop", shop)
    assertEqual(c.got.SHOP_ADD[1][1], maker, "lists the maker")
    c.done()
end)

-- ── round 3 R3's route, by Ctrl-click since round 4 took the ↗ away ─────────────────────────

test("tree rows: a reagent's Ctrl-click selects it and opens its Used in tab; on the already-selected reagent it switches to Used in; the recipe root's Ctrl-click opens the mat view of its made item", function()
    -- red under: the route opening another window, the tab left on Sources, or the root's Ctrl-click
    -- selecting the recipe card (which has no tabs)
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local herb = rowFor(view, I.herb)
    local function ctrlClick(row)
        P.ctrl = true
        row.select:__fire("OnClick", "LeftButton")
        P.ctrl = false
    end
    ctrlClick(herb)
    assertEqual(view:Selected(), herb.node.key, "the reagent selected")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on its Used in tab")
    NS.TreeCard.SetTab(view, "sources")
    ctrlClick(rowFor(view, I.herb))
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "the selected reagent switches to Used in")
    local made = view:Node().itemID
    ctrlClick(view:Rows()[1])
    local root = RT.Root()
    assertTrue(root.itemID == made and root.mat == true, "the mat view of the made item")
    assertFalse(RT.IsFollowing(), "pinned")
    view = RT.View()
    assertEqual(#view:Rows(), 1, "one band")
    assertTrue(NS.TreeRows.IsBand(view, view:Rows()[1].node), "a header band")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "the card on Used in")
    local have = view:Rows()[1].node.have or 0
    assertEqual(NS.TreeRows.ItemExtras(view, view:Rows()[1].node)[1].left, NS.L["Held: %d"]:format(have),
        "the mat root's tooltip reads what is held, as its row and header do")
    c.done()
end)

test("tree rows: folded, a reagent's Ctrl-click and the mat view unfold the right pane and show the Used in list", function()
    -- red under: Ctrl-click only moving the selection while the pane is folded away (a dead click), or
    -- the mat view coming up as one band with no card
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    RT.Fold(true)
    assertFalse(view:DetailShown(), "folded")
    P.ctrl = true
    rowFor(view, I.herb).select:__fire("OnClick", "LeftButton")
    P.ctrl = false
    assertTrue(view:DetailShown(), "Ctrl-click unfolds the pane")
    assertEqual(NS.GetSetting("char.treeFolded"), false, "through the fold's own seam")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on Used in")
    assertTrue(view.cardList ~= nil and view.cardList:IsShown(), "and the list is shown")
    RT.Fold(true)
    RT.ShowUsedIn(I.herb)
    view = RT.View()
    assertTrue(view:DetailShown(), "the mat view unfolds the pane")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on Used in")
    assertTrue(view.cardList ~= nil and view.cardList:IsShown(), "with its list")
    c.done()
end)

-- ── round 3 R4: the mats bar's route into the Recipe tree (Review Focus 5) ─────────────────

-- Whether any frame under `f` was made from a secure template.
local function secureUnder(f, seen)
    seen = seen or {}
    if type(f) ~= "table" or seen[f] then return false end
    seen[f] = true
    if tostring(rawget(f, "__template") or ""):find("Secure", 1, true) then return true end
    local kids = rawget(f, "GetChildren") and { f:GetChildren() } or {}
    for _, kid in ipairs(kids) do if secureUnder(kid, seen) then return true end end
    return false
end

test("mats bar: the mat view opens floating with the Professions window closed and docked with it open; in combat it opens with nothing protected; stood down it refuses with one line", function()
    -- red under: a slot click still reaching for the retired Mats tree, the mat view always floating,
    -- a secure frame that would block it in combat, or a stood-down click that moves state or prints
    -- more than once
    local c, P = setup()
    local NS, m = c.NS, c.m
    local RT, MB = NS.RecipeTree, NS.MatsBar
    MB.ClickItem(I.herb)
    assertTrue(RT.IsShown(), "the Recipe tree opened")
    assertEqual(RT.Placement(), "floating", "floating with the Professions window closed")
    local root = RT.Root()
    assertTrue(root.itemID == I.herb and root.mat == true, "on the herb's mat view")
    assertEqual(NS.TreeCard.Tab(RT.View()), "usedIn", "the card on Used in")
    RT.Hide()
    P.pf:Show()
    m.__fireTimers()
    MB.ClickItem(I.bar)
    assertTrue(RT.IsShown(), "opened again")
    assertEqual(RT.Placement(), "docked", "docked with the Professions window open")
    assertEqual(RT.Root().itemID, I.bar, "on the bar")
    RT.Hide()
    m.inCombat = true
    MB.ClickItem(I.herb)
    assertTrue(RT.IsShown(), "in combat it opens docked too")
    assertEqual(RT.Placement(), "docked", "docked on the open Professions window")
    assertFalse(secureUnder(RT.Frame()), "with no secure template in its frame tree")
    m.inCombat = false
    RT.Hide()
    P.pf:Hide()
    m.inCombat = true
    MB.ClickItem(I.herb)
    assertTrue(RT.IsShown(), "in combat it still opens")
    assertEqual(RT.Placement(), "floating", "floating with the Professions window closed")
    assertFalse(secureUnder(RT.Frame()), "with no secure template in its frame tree")
    m.inCombat = false
    RT.Hide()
    NS.SetByPath("enabled", false)
    local closes, close = 0, NS.MatsBarBar.Close
    NS.MatsBarBar.Close = function(...) closes = closes + 1 return close(...) end
    local printed = #m.__printed()
    MB.ClickItem(I.ore)
    NS.MatsBarBar.Close = close
    assertFalse(RT.IsShown(), "stood down it opens nothing")
    assertEqual(#m.__printed(), printed + 1, "with one line")
    assertEqual(RT.Root().itemID, I.herb, "and moves no state")
    assertEqual(closes, 0, "not even the flyout's")
    c.done()
end)

test("mats bar: a recipe picked in the Professions list takes the tree back from the mat view", function()
    -- red under: a slot click that pins the Recipe tree on the mat view against the player's next
    -- recipe pick, docked on the next Professions session or replacing the recipe being read
    local c, P = setup()
    local NS, m = c.NS, c.m
    local RT, MB = NS.RecipeTree, NS.MatsBar
    MB.ClickItem(I.herb)
    assertEqual(RT.Placement(), "floating", "the slot click out in the world floats the mat view")
    P.pf:Show()
    m.__fireTimers()
    assertEqual(RT.Placement(), "docked", "it docks with the Professions window")
    P.select(I.dagger)
    assertEqual(RT.Current(), I.dagger, "the recipe pick shows the dagger")
    assertTrue(RT.IsFollowing(), "and the tree follows the list again")
    MB.ClickItem(I.bar)
    assertTrue(RT.Root().mat == true, "a slot click with the window open shows the mat view")
    P.select(I.potion)
    assertEqual(RT.Current(), I.potion, "the next pick leaves it")
    RT.ShowItem(I.herb)
    P.select(I.dagger)
    assertEqual(RT.Root().itemID, I.herb, "an item root (not a mat view) stays pinned")
    c.done()
end)

test("mats bar: in test mode a slot click leaves the tree's real state alone", function()
    -- red under: the sample-showing bar's click moving the root, the pin or the item behind the sample
    local c = setup()
    local NS = c.NS
    local RT, MB = NS.RecipeTree, NS.MatsBar
    RT.ShowRecipe(I.dagger)
    NS.ToggleTestMode()
    MB.ClickItem(I.herb)
    assertTrue(RT.IsShown(), "the window still shows the sample")
    NS.ToggleTestMode()
    assertEqual(RT.Current(), I.dagger, "the root is still the dagger")
    assertTrue(RT.Root().mat == nil, "no mat view behind the sample")
    assertTrue(RT.IsFollowing(), "and the tree still follows")
    c.done()
end)

test("tree rows: a row with no item hints only its menu, never Ctrl-click or Shift-click", function()
    -- red under: an enchant root's tooltip promising Ctrl-click and Shift-click, which do nothing there
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RT, TR = NS.RecipeTree, NS.TreeRows
    local function has(lines, text)
        for _, l in ipairs(lines) do if l == text then return true end end
        return false
    end
    RT.ShowRecipe(I.enchant)
    local _, lines = TR.Tooltip(RT.View(), RT.View():Rows()[1].node)
    assertFalse(has(lines, L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"]), "no Ctrl-click hint")
    assertTrue(has(lines, L["Right-click: menu"]), "only the menu's")
    RT.ShowRecipe(I.dagger)
    _, lines = TR.Tooltip(RT.View(), rowFor(RT.View(), I.herb).node)
    assertTrue(has(lines, L["Ctrl-click: where it's used · Shift-click: link · Right-click: menu"]), "a reagent keeps the full hint")
    c.done()
end)
