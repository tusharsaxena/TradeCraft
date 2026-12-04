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

test("tree nav: the row under the pointer alone shows the other tree's mark", function()
    -- red under: a mark drawn on every row, a mark inside the select button, or one left up on leave
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local RT, MT = NS.RecipeTree, NS.MatsTree
    RT.ShowRecipe(I.dagger)
    local rows = RT.View():Rows()
    assertTrue(#rows >= 3, "the root and its reagents")
    for _, row in ipairs(rows) do assertFalse(row.mark:IsShown(), "no mark before a hover") end
    rows[2].select:__fire("OnEnter")
    assertTrue(rows[2].mark:IsShown(), "row 2's mark")
    assertEqual(rows[2].mark.text:GetText(), L["Mats tree"])
    assertTrue(rows[2].mark:GetParent() == rows[2].frame, "a sibling of the select button, in the row frame")
    for i, row in ipairs(rows) do
        if i ~= 2 then assertFalse(row.mark:IsShown(), "row " .. i .. " has none") end
    end
    rows[2].select:__fire("OnLeave")
    assertFalse(rows[2].mark:IsShown(), "the leave hides it")
    MT.ShowItem(I.herb)
    local potion = recipeRow(MT.View(), I.potion)
    potion.select:__fire("OnEnter")
    assertEqual(potion.mark.text:GetText(), L["Recipe tree"], "the Mats tree's mark names the Recipe tree")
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

test("tree nav: no other-tree target for an enchant or an unmade item; swap and the menu row are disabled; back at the start is a no-op", function()
    -- red under: a jump to a nil item, an enabled swap with nowhere to go, or Back erroring before
    -- anything was opened
    local c = setup()
    local NS = c.NS
    local RT, MT, TN = NS.RecipeTree, NS.MatsTree, NS.TreeNav
    local menus = spyMenu(NS)
    local ok, res = pcall(MT.Back)
    assertTrue(ok and res == false, "Back before anything opened: false, no error")
    assertFalse(MT.CanBack())
    RT.ShowRecipe(I.enchant)
    assertTrue(TN.Target(RT.View():Node(), "recipe") == nil, "an enchant makes no item")
    local swap = RT.Chrome().hb.extras.swap
    assertFalse(swap:IsEnabled(), "the Recipe tree's swap is off")
    assertEqual(swap:GetTint(), "icon.dim")
    assertTrue(pcall(swap.__fire, swap, "OnClick", "LeftButton"), "a click never errors")
    assertFalse(MT.IsShown(), "and opens nothing")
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
    RT.ShowRecipe(I.dagger)
    assertTrue(swap:IsEnabled(), "a recipe that makes an item: the swap is live")
    assertEqual(swap:GetTint(), nil, "and not dimmed")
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

test("tree nav: swap from the Recipe Tree's selected reagent opens the Mats Tree on it; from the Mats Tree's selected recipe opens the Recipe Tree on it", function()
    -- red under: the swap acting on the root while a row is selected, or opening the same tree
    local c = setup()
    local NS = c.NS
    local RT, MT = NS.RecipeTree, NS.MatsTree
    RT.ShowRecipe(I.dagger)
    local swap = RT.Chrome().hb.extras.swap
    swap:__fire("OnClick", "LeftButton")
    assertEqual(MT.View():Root().itemID, I.daggerItem, "no selection: the root's made item")
    rowFor(RT.View(), I.herb).select:__fire("OnClick", "LeftButton")
    swap:__fire("OnClick", "LeftButton")
    assertTrue(MT.IsShown())
    assertEqual(MT.View():Root().itemID, I.herb, "the selected reagent's used-in")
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
    local swap = RT.Chrome().hb.extras.swap
    assertFalse(swap:IsEnabled(), "the Recipe tree's swap is off in test mode")
    assertFalse(NS.TreeNav.Swap(RT.View(), "recipe"), "and Swap refuses")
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

test("tree nav: the hover mark leaves the name its room, keeps the row's hover and routes the row's clicks", function()
    -- red under: a fixed-width mark drawn over the name, a mark that drops the row's wash, or a mark
    -- that eats a right-click or a Shift-click
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT, MT = NS.RecipeTree, NS.MatsTree
    local TREE = NS.Constants.TREE
    local menus = spyMenu(NS)
    RT.ShowRecipe(I.dagger)
    local view = RT.View()
    view:Layout(NS.Constants.RECIPE_TREE.DOCK_W)
    local row = rowFor(view, I.herb)
    row.select:__fire("OnEnter")
    assertTrue(row.mark:IsShown(), "the mark")
    assertEqual(row.mark.text:GetText(), L["Mats tree"])
    local depth = (tonumber(row.node.depth) or -1) + 1
    local avail = view.treeWidth - depth * TREE.INDENT - TREE.TOGGLE - 2 - TREE.ICON - TREE.GAP
        - row.fixedRight - TREE.GAP
    local mw = row.markW   -- the width the mark was given (the kit tells an unarmed frame 0)
    assertTrue(mw > 0 and mw <= TREE.MARK_W, "the mark is no wider than MARK_W")
    assertTrue(row.name:GetWidth() + mw <= avail, ("name %s + mark %s within %s"):format(
        tostring(row.name:GetWidth()), tostring(mw), avail))
    assertFalse(row.note:IsShown(), "the note gives way to the mark")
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
    assertFalse(row.mark:IsShown(), "off the row: the mark goes")
    assertFalse(row.hover == true, "with the hover")
    row.select:__fire("OnEnter")
    row.select:__fire("OnLeave")
    assertTrue(row.markW == nil and not row.mark:IsShown(), "the name gets its room back with the mark gone")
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
