-- tests/test_tree_nav.lua — moving between the trees (modules/TreeNav.lua, v0.2.0's M4, its spec 7): the
-- other tree's target for a node, the Mats tree's history (‹ ›), the hover mark, Ctrl-click and
-- Shift-click, the right-click menu, the title bar's swap mark and Show in Professions. Review
-- Focus 2 (a jump with no counterpart: an enchant, an item no recipe makes, back at the start) is here.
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

-- The view's row for a recipe (a Mats tree recipe row).
local function recipeRow(view, recipeID)
    for _, row in ipairs(view:Rows()) do
        if row.node and row.node.recipeID == recipeID and not row.node.usedIn then return row end
    end
    return nil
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

-- ── the window redo's R1: header bands, the go column, narrow and long content ──────────────

test("tree rows: a plain click on a band folds and unfolds it; Ctrl-click, Shift-click and right-click keep their meanings", function()
    -- red under: a band whose click only selects (the chevron the one way to fold), or a modified
    -- click that folds as well
    local c, P = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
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
    assertTrue(MT.IsShown(), "a Ctrl-click opens the other tree")
    assertEqual(MT.View():Root().itemID, I.bar)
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
    for _, l in ipairs(lines) do hinted = hinted or l == L["Click: show its card · the arrow folds or unfolds it"] end
    assertTrue(hinted, "its hint says so")
    view:Rows()[1].toggle:__fire("OnClick")
    assertFalse(view:IsExpanded(key), "the chevron folds the root")
    assertEqual(#view:Rows(), 1, "down to the band")
    c.done()
end)

test("tree rows: the go mark sits in its own 22 px column on every row with an item, and never overlaps the name", function()
    -- red under: v0.2.0's "Mats tree" word over the name, a mark under the Have cell, or a row whose
    -- mark hides until hovered (round 3 R1: the mark is always up, dim at rest)
    local c = setup()
    local NS = c.NS
    local RT, TR = NS.RecipeTree, NS.TreeRows
    local TREE = NS.Constants.TREE
    assertEqual(TR.GO_W, 22, "the go column is 22 px")
    -- the size each mark was laid out at (its HeaderButton's SetSize, recorded)
    local sizes, header = setmetatable({}, { __mode = "k" }), NS.Widgets.HeaderButton
    NS.Widgets.HeaderButton = function(...)
        local b = header(...)
        if b then rawset(b, "SetSize", function(self, w, h) sizes[self] = { w, h } return self end) end
        return b
    end
    RT.ShowRecipe(I.dagger)
    NS.Widgets.HeaderButton = header
    local view = RT.View()
    view:Layout(NS.Constants.RECIPE_TREE.W)
    local chrome = RT.Chrome()
    assertTrue(chrome.headerTexts.go ~= nil, "the column header keeps the go column")
    assertEqual(select(4, chrome.headerTexts.have:GetPoint(1)), -TR.GO_W - TREE.GAP, "the Have label sits left of it")
    local root, herb = view:Rows()[1], rowFor(view, I.herb)
    for _, row in ipairs(view:Rows()) do
        local point, rel, relPoint, x = row.mark:GetPoint(1)
        assertEqual(point .. ">" .. relPoint, "RIGHT>RIGHT", "the mark is at the row's right edge")
        assertTrue(rel == row.frame and x == 0, "flush with it")
        assertEqual(sizes[row.mark] and sizes[row.mark][1], TR.GO_W, "laid out the go column's width")
        local sp, srel, srp, sx = row.select:GetPoint(2)
        assertEqual(sp .. ">" .. srp, "RIGHT>RIGHT", "the select button reaches the row's right edge")
        assertTrue(srel == row.frame and sx == 0, "under the go column too")
        assertEqual(select(4, row.cells.have:GetPoint(1)), -TR.GO_W - TREE.GAP, "the Have cell sits left of the go column")
        local depth = (tonumber(row.node.depth) or -1) + 1
        local nameRight = depth * TREE.INDENT + TREE.TOGGLE + 2 + TREE.ICON + TREE.GAP + row.name:GetWidth()
        assertTrue(nameRight <= view.treeWidth - TR.GO_W - TREE.GAP, "the name ends before the go column")
    end
    assertTrue(root.mark:IsShown(), "a band's mark is up")
    assertTrue(herb.mark:IsShown(), "a plain row's mark is up before any hover")
    assertTrue(herb.mark.text == nil, "an arrow, not the other tree's name")
    herb.select:__fire("OnEnter")
    herb.select:__fire("OnLeave")
    assertTrue(herb.mark:IsShown(), "and stays up after the pointer leaves")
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
    local sourceLeft = view.treeWidth - TR.GO_W - TREE.COL_HAVE - TREE.COL_SOURCE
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

-- ── the history ─────────────────────────────────────────────────────────────────────────────

test("tree nav: back and forward step through what was opened; a new open drops the forward entries; the cap is 20", function()
    -- red under: a history that grows without bound, keeps the forward entries after a new open, or
    -- steps past its ends
    local c = setup()
    local NS = c.NS
    local MAX = NS.Constants.NAV.HISTORY_MAX
    assertEqual(MAX, 20)
    local h = NS.TreeNav.NewHistory(MAX)
    assertTrue(h:Current() == nil and h:Back() == nil and h:Forward() == nil, "empty, and nothing to step to")
    for i = 1, 22 do h:Push({ itemID = 990500 + i, usedIn = true }) end
    assertEqual(h:Size(), 20, "open 22: the last 20 kept")
    assertEqual(h:Current().itemID, 990522)
    local steps = 0
    while h:Back() do steps = steps + 1 end
    assertEqual(steps, 19, "back to the oldest kept")
    assertEqual(h:Current().itemID, 990503)
    local MT = NS.MatsTree
    MT.ShowItem(I.herb)
    MT.ShowItem(I.bar)
    MT.ShowItem(I.ore)
    assertTrue(MT.CanBack(), "something behind")
    assertFalse(MT.CanForward(), "nothing ahead")
    local back = MT.Chrome().hb.extras.back
    assertTrue(back:IsEnabled(), "the back mark is live")
    assertTrue(MT.Back() and MT.Back(), "back twice")
    assertEqual(MT.View():Root().itemID, I.herb)
    assertFalse(MT.CanBack())
    assertFalse(back:IsEnabled(), "the back mark is off at the start")
    assertEqual(back:GetTint(), "icon.dim", "and dimmed")
    assertTrue(MT.CanForward())
    assertTrue(MT.Forward())
    assertEqual(MT.View():Root().itemID, I.bar)
    MT.Back()
    MT.ShowItem(I.vial)
    assertFalse(MT.CanForward(), "a new open drops the forward entries")
    assertEqual(MT.View():Root().itemID, I.vial)
    assertTrue(MT.Back())
    assertEqual(MT.View():Root().itemID, I.herb, "the dropped entries are gone")
    c.done()
end)

-- ── the row: the hover mark, Ctrl-click, Shift-click ────────────────────────────────────────

test("tree nav: every live row with a target shows its mark, a sibling of the select button", function()
    -- red under: a mark inside the select button, a row with an item and no mark, or a Mats tree row
    -- that lost its mark (round 3 R1: the mark is always up; the Mats tree keeps its own until R4)
    local c = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local rows = view:Rows()
    assertTrue(#rows >= 3, "the root and its reagents")
    for i, row in ipairs(rows) do
        assertEqual(row.mark:IsShown(), row.node.itemID ~= nil, "row " .. i .. ": a mark on every row with an item")
    end
    local herb = rowFor(view, I.herb)
    assertTrue(herb.mark:GetParent() == herb.frame, "a sibling of the select button, in the row frame")
    MT.ShowItem(I.herb)
    local potion = recipeRow(MT.View(), I.potion)
    assertTrue(potion.mark:IsShown(), "the Mats tree's recipe row keeps its mark")
    potion.select:__fire("OnEnter")
    potion.mark:__fire("OnClick", "LeftButton")
    assertEqual(RT.Current(), I.potion, "the mark opens the other tree")
    c.done()
end)

test("tree nav: ctrl-click opens the other tree; shift-click links to chat and opens nothing", function()
    -- red under: a modified click read as a plain select, or a link that also opens a tree
    local c, P = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    RT.ShowRecipe(I.dagger)
    P.ctrl = true
    rowFor(RT.View(), I.herb).select:__fire("OnClick", "LeftButton")
    P.ctrl = false
    assertTrue(MT.IsShown(), "the Mats tree opened")
    assertEqual(MT.View():Root().itemID, I.herb)
    assertTrue(MT.View():Root().usedIn == true, "in used-in mode")
    assertEqual(RT.View():Selected(), nil, "the Ctrl-click selected nothing")
    P.ctrl = true
    recipeRow(MT.View(), I.potion).select:__fire("OnClick", "LeftButton")
    P.ctrl = false
    assertEqual(RT.Current(), I.potion, "the Recipe tree on the recipe")
    assertFalse(RT.IsFollowing(), "a jump pins it")
    MT.Hide()
    RT.ShowRecipe(I.dagger)
    P.shift = true
    rowFor(RT.View(), I.herb).select:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(#c.links, 1, "one link")
    assertTrue(c.links[1]:find("|Hitem:" .. I.herb, 1, true) ~= nil, "the herb's")
    assertFalse(MT.IsShown(), "and nothing opened")
    assertEqual(RT.Current(), I.dagger, "the Recipe tree kept its recipe")
    c.done()
end)

-- ── the menu ────────────────────────────────────────────────────────────────────────────────

test("tree nav: the right-click menu offers open in the other tree, Show in Professions, link to chat, + Shopping list, Track", function()
    -- red under: the client's own menu, rows in another order, Show in Professions for an unlearned
    -- recipe, or shopping and tracking offered on a reagent
    local c = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    local menus = spyMenu(NS)
    c.m.C_TradeSkillUI = c.m.C_TradeSkillUI or {}
    c.m.C_TradeSkillUI.OpenRecipe = function() end
    c.learn(I.dagger)
    RT.ShowRecipe(I.dagger)
    local root = RT.View():Rows()[1]
    rightClick(root)
    assertEqual(#menus, 1, "one menu")
    assertEqual(rowKeys(menus[1].rows), "other,professions,link,shop,track", "a known recipe root")
    assertTrue(menus[1].anchor == root.frame, "opened on the row")
    assertTrue(menus[1].opts.cursor == true and menus[1].opts.owner == "TradeCraft", "at the pointer, owned")
    rightClick(rowFor(RT.View(), I.herb))
    assertEqual(rowKeys(menus[2].rows), "other,link", "a reagent: no shopping or tracking")
    MT.ShowItem(I.herb)
    rightClick(recipeRow(MT.View(), I.potion))
    assertEqual(rowKeys(menus[3].rows), "other,link,shop,track", "an unlearned recipe: no Show in Professions")
    assertTrue(isDisabled(menuRow(menus[3].rows, "shop")) and isDisabled(menuRow(menus[3].rows, "track")),
        "nor shopping or tracking it")
    rightClick(recipeRow(MT.View(), I.dagger))
    local rows = menus[4].rows
    assertEqual(rowKeys(rows), "other,professions,link,shop,track", "a known recipe row")
    menuRow(rows, "shop").onClick("shop", menuRow(rows, "shop"))
    menuRow(rows, "track").onClick("track", menuRow(rows, "track"))
    local shop, track = c.got.SHOP_ADD, c.got.TRACK_ADD
    assertEqual(shop[#shop][1], I.dagger)
    assertEqual(shop[#shop][2], 1)
    assertEqual(track[#track][1], I.dagger)
    assertEqual(track[#track][2], 1)
    c.done()
end)

-- ── Review Focus 2 ──────────────────────────────────────────────────────────────────────────

test("tree nav: no other-tree target for an enchant or an unmade item; the Mats tree's swap and the menu row are disabled; back at the start is a no-op", function()
    -- red under: a jump to a nil item, an enabled swap with nowhere to go, or Back erroring before
    -- anything was opened (the Recipe tree has no swap mark since round 3 R2)
    local c = setup()
    local NS = c.NS
    local RT, MT, TN = NS.RecipeTree, NS.MatsTree, NS.TreeNav
    local menus = spyMenu(NS)
    local ok, res = pcall(MT.Back)
    assertTrue(ok and res == false, "Back before anything opened: false, no error")
    assertFalse(MT.CanBack())
    RT.ShowRecipe(I.enchant)
    assertTrue(TN.Target(RT.View():Node(), "recipe") == nil, "an enchant makes no item")
    assertTrue(RT.Chrome().hb.extras.swap == nil, "the Recipe tree has no swap mark")
    rightClick(RT.View():Rows()[1])
    assertEqual(menus[1].rows[1].value, "other")
    assertTrue(isDisabled(menus[1].rows[1]), "the menu's other-tree row is disabled")
    MT.ShowItem(I.herb)
    assertTrue(TN.Target(MT.View():Node(), "mats") == nil, "no recipe makes the herb")
    local mswap = MT.Chrome().hb.extras.swap
    assertFalse(mswap:IsEnabled(), "the Mats tree's swap is off on its root")
    assertEqual(mswap:GetTint(), "icon.dim")
    rightClick(MT.View():Rows()[1])
    assertTrue(isDisabled(menus[2].rows[1]), "and the menu row")
    assertFalse(MT.Back(), "one entry: back is a no-op")
    assertEqual(MT.View():Root().itemID, I.herb)
    MT.ShowItem(I.bar)
    assertTrue(TN.Target(MT.View():Node(), "mats").tree == "recipe", "two smelts make the bar")
    assertTrue(mswap:IsEnabled())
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

-- ── the swap mark ───────────────────────────────────────────────────────────────────────────

test("tree nav: swap from the Mats Tree's selected recipe opens the Recipe Tree on it", function()
    -- red under: the swap acting on the root while a row is selected, or opening the same tree (the
    -- Recipe tree's half retired with its swap mark, round 3 R2)
    local c = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    MT.ShowItem(I.herb)
    assertTrue(MT.IsShown())
    recipeRow(MT.View(), I.potion).select:__fire("OnClick", "LeftButton")
    MT.Chrome().hb.extras.swap:__fire("OnClick", "LeftButton")
    assertEqual(RT.Current(), I.potion, "the selected recipe in the Recipe tree")
    assertFalse(RT.IsFollowing(), "pinned")
    assertTrue(NS.TreeNav.Swap(MT.View(), "mats"), "Swap answers true when it opened something")
    c.done()
end)

-- ── M4 review: test mode, the hover mark's room and clicks, the menu's close, bad ids ──────

test("tree nav: test mode acts on nothing through the menu, Ctrl-click, the hover mark or the swap", function()
    -- red under: a sample row's menu, Ctrl-click, hover mark or swap mark sending real messages or
    -- opening the real other tree
    local c, P = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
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
    assertFalse(MT.IsShown(), "Ctrl-click opened nothing")
    assertFalse(MT.CanBack(), "and pushed no history")
    rows[2].select:__fire("OnEnter")
    assertFalse(rows[2].mark:IsShown(), "no hover mark on a sample row")
    rows[2].select:__fire("OnLeave")
    assertFalse(NS.TreeNav.Swap(RT.View(), "recipe"), "Swap refuses on the Recipe tree's sample")
    MT.Show()
    local mrows = MT.View():Rows()
    assertTrue(#mrows >= 2, "the Mats tree's sample")
    rightClick(mrows[2])
    assertEqual(#menus, 0, "no menu on a Mats tree sample row")
    assertFalse(MT.Chrome().hb.extras.swap:IsEnabled(), "the Mats tree's swap is off in test mode")
    assertTrue(c.got.TRACK_ADD == nil and c.got.SHOP_ADD == nil, "nothing tracked or listed")
    NS.ToggleTestMode()
    c.done()
end)

test("tree nav: the go mark leaves the name its room, keeps the row's hover and routes the row's clicks", function()
    -- red under: a mark drawn over the name, a mark that drops the row's wash, or a mark that eats a
    -- right-click or a Shift-click
    local c, P = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    local TREE = NS.Constants.TREE
    local menus = spyMenu(NS)
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    view:Layout(NS.Constants.RECIPE_TREE.W)
    local row = rowFor(view, I.herb)
    local before = row.name:GetWidth()
    row.select:__fire("OnEnter")
    assertTrue(row.mark:IsShown(), "the mark")
    local depth = (tonumber(row.node.depth) or -1) + 1
    local avail = view.treeWidth - depth * TREE.INDENT - TREE.TOGGLE - 2 - TREE.ICON - TREE.GAP
        - row.fixedRight - TREE.GAP
    assertTrue(row.fixedRight >= TREE.GO_W, "the go column is one of the fixed columns")
    assertTrue(row.name:GetWidth() <= avail, ("name %s within %s"):format(tostring(row.name:GetWidth()), avail))
    assertEqual(row.name:GetWidth(), before, "the mark takes nothing from the name")
    rawset(row.select, "IsMouseOver", function() return false end)
    rawset(row.mark, "IsMouseOver", function() return true end)
    row.select:__fire("OnLeave")
    row.mark:__fire("OnEnter")
    assertTrue(row.hover == true, "onto the mark: the row keeps its hover")
    assertTrue(row.mark:IsShown(), "and its mark")
    row.mark:__fire("OnClick", "RightButton")
    assertEqual(#menus, 1, "a right-click on the mark opens the row menu")
    assertTrue(menus[1].anchor == row.frame, "the row's")
    P.shift = true
    row.mark:__fire("OnClick", "LeftButton")
    P.shift = false
    assertEqual(#c.links, 1, "a Shift-click on the mark links")
    assertFalse(MT.IsShown(), "and opens nothing")
    rawset(row.mark, "IsMouseOver", function() return false end)
    row.mark:__fire("OnLeave")
    assertEqual(NS.TreeRows.MarkState(row), "rest", "off the row: the mark rests")
    assertFalse(row.hover == true, "with the hover")
    row.select:__fire("OnEnter")
    row.select:__fire("OnLeave")
    assertEqual(NS.TreeRows.MarkState(row), "rest", "the mark at rest with the pointer gone")
    c.done()
end)

test("tree nav: a repaint under a resting pointer keeps the hover mark on the row's new node", function()
    -- red under: a mark left up with the old node's label after a scroll
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local row = rowFor(view, I.herb)
    row.select:__fire("OnEnter")
    rawset(row.select, "IsMouseOver", function() return false end)
    rawset(row.mark, "IsMouseOver", function() return true end)
    row.select:__fire("OnLeave")
    assertTrue(row.mark:IsShown(), "the pointer rests on the mark")
    NS.TreeRows.Paint(view, row, { key = "none", name = "No item", depth = 0, children = {} }, row.index)
    assertFalse(row.mark:IsShown(), "a node with no target: the mark goes")
    c.done()
end)

test("tree nav: a window's hide closes its row menu; a stood-down menu row does nothing", function()
    -- red under: the shared menu left floating after Escape, /tc hide or the stand-down, or an orphaned
    -- Show in Professions still calling OpenRecipe
    local c = setup()
    local NS, m = c.NS, c.m
    local RT, MT = NS.RecipeTree, NS.MatsTree
    local menus = spyMenu(NS)
    local closes = 0
    NS.Widgets.CloseMenu = function() closes = closes + 1 end
    local calls = {}
    m.C_TradeSkillUI = m.C_TradeSkillUI or {}
    m.C_TradeSkillUI.OpenRecipe = function(id) calls[#calls + 1] = id end
    c.learn(I.dagger)
    MT.ShowItem(I.bar)
    rightClick(recipeRow(MT.View(), I.dagger))
    MT.Hide()
    assertEqual(closes, 1, "the Mats tree's hide (Escape) closes its menu")
    RT.Hide()
    assertEqual(closes, 1, "a window with no menu open closes nothing")
    RT.ShowRecipe(I.dagger)
    rightClick(RT.View():Rows()[1])
    RT.Hide()
    assertEqual(closes, 2, "the Recipe tree's hide closes its menu")
    RT.ShowRecipe(I.dagger)
    rightClick(RT.View():Rows()[1])
    local pro = menuRow(menus[#menus].rows, "professions")
    local shop = menuRow(menus[#menus].rows, "shop")
    assertTrue(pro ~= nil and shop ~= nil, "offered")
    NS.SetByPath("enabled", false)
    assertTrue(closes >= 3, "the stand-down closes it")
    pro.onClick("professions", pro)
    shop.onClick("shop", shop)
    assertEqual(#calls, 0, "an orphaned Show in Professions does nothing")
    assertTrue(c.got.SHOP_ADD == nil, "nor + Shopping list")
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

test("tree nav: a Recipe tree item root offers Track and + Shopping list on its maker while it is learned", function()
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
    assertEqual(rowKeys(menus[1].rows), "other,link,shop,track", "an item root with a maker")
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

-- ── round 3 R1: the always-visible ↗, its states, its glow and its own tooltip ──────────────

-- Put the pointer over `row`'s select button, its mark, both or neither (the IsMouseOver the row reads).
local function pointer(row, onSelect, onMark)
    rawset(row.select, "IsMouseOver", function() return onSelect end)
    rawset(row.mark, "IsMouseOver", function() return onMark end)
end

test("tree rows: the ↗ mark shows on every live row with an item, dim at rest, and lights with a glow under the pointer on the row or on the mark", function()
    -- red under: a mark that hides at rest, one at full brightness at rest, a hot mark with no glow,
    -- or a mark on an enchant root (no item) or on test mode's sample
    local c = setup()
    local NS = c.NS
    local RT, TR = NS.RecipeTree, NS.TreeRows
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    for i, row in ipairs(view:Rows()) do
        assertEqual(TR.MarkState(row), "rest", "row " .. i .. ": at rest")
        assertEqual(row.mark:GetTint(), "icon.dim", "row " .. i .. ": tinted icon.dim")
        assertFalse(row.markGlow:IsShown(), "row " .. i .. ": no glow at rest")
    end
    local herb = rowFor(view, I.herb)
    pointer(herb, true, false)
    herb.select:__fire("OnEnter")
    assertEqual(TR.MarkState(herb), "hot", "the row under the pointer lights its mark")
    assertEqual(herb.mark:GetTint(), "text.link", "lit in the title-bar marks' hot color (spec decision 4)")
    assertTrue(herb.markGlow:IsShown(), "with the glow")
    assertEqual(herb.markGlow:GetBlendMode(), "ADD", "an additive glow")
    pointer(herb, false, false)
    herb.select:__fire("OnLeave")
    assertEqual(TR.MarkState(herb), "rest", "back to rest")
    assertEqual(herb.mark:GetTint(), "icon.dim")
    assertFalse(herb.markGlow:IsShown(), "the glow gone")
    -- straight onto the mark (from the card pane's side)
    pointer(herb, false, true)
    herb.mark:__fire("OnEnter")
    assertEqual(TR.MarkState(herb), "hot", "the mark under the pointer lights")
    pointer(herb, false, false)
    herb.mark:__fire("OnLeave")
    assertEqual(TR.MarkState(herb), "rest")
    -- a band lights the same way
    local root = view:Rows()[1]
    root.select:__fire("OnEnter")
    assertEqual(TR.MarkState(root), "hot", "a band under the pointer lights its mark")
    assertEqual(root.mark:GetTint(), "text.link", "in the same hot color")
    root.select:__fire("OnLeave")
    -- no item, no mark: an enchant's root
    RT.ShowRecipe(I.enchant)
    assertEqual(TR.MarkState(RT.View():Rows()[1]), nil, "an enchant root has no mark")
    -- test mode's sample acts on nothing: no mark
    NS.ToggleTestMode()
    for i, row in ipairs(RT.View():Rows()) do assertEqual(TR.MarkState(row), nil, "sample row " .. i .. ": no mark") end
    NS.ToggleTestMode()
    c.done()
end)

test("tree rows: the mark's own tooltip reads Show where it's used, the row's item tooltip shows only off the mark, and leaving both leaves none", function()
    -- red under: two tooltips fighting over the pointer (the item tooltip re-shown over the mark's on a
    -- repaint), a tooltip left up after the pointer leaves, or the mark left lit (Review Focus 1)
    local c = setup()
    local NS, L, m = c.NS, c.NS.L, c.m
    local RT, TR = NS.RecipeTree, NS.TreeRows
    local gt = m.GameTooltip
    gt.lines = {}
    rawset(gt, "SetOwner", function(self, owner) self.__owner = owner end)
    rawset(gt, "GetOwner", function(self) return self.__owner end)
    rawset(gt, "IsOwned", function(self, owner) return self.__owner == owner end)
    rawset(gt, "SetItemByID", function(self, id) self.lines = { "item " .. id } end)
    rawset(gt, "SetText", function(self, text) self.lines = { tostring(text) } end)
    rawset(gt, "AddLine", function(self, text) self.lines[#self.lines + 1] = tostring(text) end)
    rawset(gt, "AddDoubleLine", function(self, l) self.lines[#self.lines + 1] = tostring(l) end)
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local herb = rowFor(view, I.herb)
    local id = herb.node.itemID
    local itemLine = NS.Compat.ItemName(id) and ("item " .. id) or L["Loading item %d"]:format(id)
    local function at(owner, first, what)
        assertTrue(gt:IsShown(), what .. ": a tooltip is up")
        assertTrue(gt:GetOwner() == owner, what .. ": owned by the right element")
        assertEqual(gt.lines[1], first, what .. ": its first line")
    end
    local function walk(repaint)
        pointer(herb, true, false)
        herb.select:__fire("OnEnter")
        at(herb.select, itemLine, "on the row")
        pointer(herb, false, true)
        herb.select:__fire("OnLeave")
        herb.mark:__fire("OnEnter")
        at(herb.mark, L["Show where it's used"], "on the mark")
        assertEqual(TR.MarkState(herb), "hot", "the mark lit")
        if repaint then
            view:Paint()
            herb = rowFor(view, I.herb)
            at(herb.mark, L["Show where it's used"], "a repaint on the mark keeps its tooltip")
            assertEqual(TR.MarkState(herb), "hot", "and the mark lit")
        end
        pointer(herb, true, false)
        herb.mark:__fire("OnLeave")
        herb.select:__fire("OnEnter")
        at(herb.select, itemLine, "back on the row")
        pointer(herb, false, false)
        herb.select:__fire("OnLeave")
        assertFalse(gt:IsShown(), "away: no tooltip")
        assertEqual(TR.MarkState(herb), "rest", "away: the mark rests")
    end
    walk(false)
    walk(true)
    c.done()
end)

test("tree rows: with no header-mark widget the plain mark keeps the row's item tooltip up and tracked", function()
    -- red under: the plain fallback mark (no tip of its own) dropping the row's claim on its tooltip,
    -- so the item tooltip stays up untracked, or no tooltip at all on the mark
    local c = setup()
    local NS, m = c.NS, c.m
    -- the row marks alone get no header mark (the title bar keeps its own)
    local header = NS.Widgets.HeaderButton
    NS.Widgets.HeaderButton = function(parent, spec)
        if spec.glyph == NS.L[">"] then return nil end
        return header(parent, spec)
    end
    local gt = m.GameTooltip
    gt.lines = {}
    rawset(gt, "SetOwner", function(self, owner) self.__owner = owner end)
    rawset(gt, "GetOwner", function(self) return self.__owner end)
    rawset(gt, "IsOwned", function(self, owner) return self.__owner == owner end)
    rawset(gt, "SetItemByID", function(self, id) self.lines = { "item " .. id } end)
    rawset(gt, "AddLine", function(self, text) self.lines[#self.lines + 1] = tostring(text) end)
    rawset(gt, "AddDoubleLine", function(self, l) self.lines[#self.lines + 1] = tostring(l) end)
    NS.RecipeTree.ShowRecipe(I.dagger)
    local view = NS.RecipeTree.View()
    local herb = rowFor(view, I.herb)
    assertTrue(herb.markTip == false, "the plain fallback mark carries no tip of its own")
    pointer(herb, false, true)
    herb.mark:__fire("OnEnter")
    assertTrue(herb.tipOn == true, "the row keeps its claim on the tooltip")
    assertTrue(gt:IsShown() and gt:GetOwner() == herb.select, "the row's item tooltip is up")
    assertEqual(NS.TreeRows.MarkState(herb), "hot", "the mark lit")
    pointer(herb, false, false)
    herb.mark:__fire("OnLeave")
    assertFalse(gt:IsShown(), "away: no tooltip")
    assertTrue(herb.tipOn == false, "and no claim left")
    NS.Widgets.HeaderButton = header
    c.done()
end)

test("tree rows: a reagent's ↗ selects it and opens its Used in tab; on the already-selected reagent it switches to Used in; the recipe root's ↗ opens the mat view of its made item", function()
    -- red under: the mark still opening the Mats tree, the tab left on Sources, or the root's mark
    -- selecting the recipe card (which has no tabs)
    local c = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    local herb = rowFor(view, I.herb)
    herb.mark:__fire("OnClick", "LeftButton")
    assertEqual(view:Selected(), herb.node.key, "the reagent selected")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "on its Used in tab")
    assertFalse(MT.IsShown(), "no Mats tree")
    NS.TreeCard.SetTab(view, "sources")
    rowFor(view, I.herb).mark:__fire("OnClick", "LeftButton")
    assertEqual(NS.TreeCard.Tab(view), "usedIn", "the selected reagent switches to Used in")
    local made = view:Node().itemID
    view:Rows()[1].mark:__fire("OnClick", "LeftButton")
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

test("tree rows: folded, a reagent's ↗ and the mat view unfold the right pane and show the Used in list", function()
    -- red under: the ↗ only moving the selection while the pane is folded away (a dead click), or the
    -- mat view coming up as one band with no card
    local c = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    RT.Fold(true)
    assertFalse(view:DetailShown(), "folded")
    rowFor(view, I.herb).mark:__fire("OnClick", "LeftButton")
    assertTrue(view:DetailShown(), "the ↗ unfolds the pane")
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
