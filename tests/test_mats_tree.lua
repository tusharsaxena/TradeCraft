-- tests/test_mats_tree.lua — the Mats tree window (modules/MatsTree.lua, v0.2.0's M4, its spec 3): a mat
-- and the recipes that use it, opened by a mats-bar slot and by cross-tree navigation, on the shared
-- chrome (title, the back · forward · swap · lock · settings · close marks, the Used in / Uses /
-- Status / Can columns, the action bar on the selected recipe row, the Footer), its drop point
-- (tree.matsPoint), the shared lock (tree.locked) and test mode's used-in sample.
--
-- The fixture is tests/tree_env.lua's over the kit's invented recipes: the herb is taken by the
-- potion (unlearned here) and the dagger. Every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local function setup(opts) return Env.setup(T, opts) end

local function recipeRow(view, recipeID)
    for _, row in ipairs(view:Rows()) do
        if row.node and row.node.recipeID == recipeID and not row.node.usedIn then return row end
    end
    return nil
end

-- Every NS.SetByPath call on `path`, recorded while the real write still happens.
local function spyWrites(NS, path)
    local seen, real = {}, NS.SetByPath
    NS.SetByPath = function(p, v, ...)
        if p == path then seen[#seen + 1] = v end
        return real(p, v, ...)
    end
    return seen, function() NS.SetByPath = real end
end

test("mats tree: a mats-bar slot opens the Mats Tree on the item, titled TradeCraft - Mats Tree, with columns Used in / Uses / Status / Can", function()
    -- red under: the slot opening the Recipe tree in used-in mode (v0.1.0's one window), or the
    -- Recipe tree's Reagent / Source / Have columns on the Mats tree
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local MT = NS.MatsTree
    c.learn(I.dagger)
    NS.MatsBar.ClickItem(I.herb)
    assertTrue(MT.IsShown(), "the Mats tree opened")
    assertFalse(NS.RecipeTree.IsShown(), "the Recipe tree did not")
    assertEqual(MT.View():Root().itemID, I.herb)
    assertTrue(MT.View():Root().usedIn == true, "in used-in mode")
    local chrome = MT.Chrome()
    assertEqual(chrome.title:GetText(), "TradeCraft - Mats Tree")
    assertEqual(rawget(MT.Frame(), "__name"), "TradeCraftMatsTree")
    assertEqual(chrome.headerTexts.name:GetText(), L["Used in"])
    assertEqual(chrome.headerTexts.uses:GetText(), L["Uses"])
    assertEqual(chrome.headerTexts.status:GetText(), L["Status"])
    assertEqual(chrome.headerTexts.can:GetText(), L["Can"])
    local rows = MT.View():Rows()
    assertEqual(#rows, 3, "the herb, then its two recipes")
    local dagger, potion = recipeRow(MT.View(), I.dagger), recipeRow(MT.View(), I.potion)
    assertEqual(dagger.cells.uses:GetText(), "1", "the dagger takes one herb a craft")
    assertEqual(potion.cells.uses:GetText(), "2")
    assertEqual(dagger.cells.status:GetText(), L["Known"])
    assertEqual(potion.cells.status:GetText(), L["Not learned"])
    assertEqual(dagger.cells.can:GetText(), tostring(NS.Craft:Possible(I.dagger) or 0))
    assertEqual(potion.cells.can:GetText(), L["-"], "an unlearned recipe")
    c.done()
end)

test("mats tree: the marks are back, forward, swap, lock, settings, close", function()
    -- red under: marks in another order, a texture path where HeaderButtons takes an art name, or
    -- art asked for whose file waits on the owner's restore (D6: the mark draws its glyph instead)
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local MT = NS.MatsTree
    MT.ShowItem(I.herb)
    local hb = MT.Chrome().hb
    assertEqual(table.concat(hb.order, ","), "back,forward,swap,lock,settings,close")
    local want = {
        { "back", "chevron-left", L["‹"] }, { "forward", "chevron-right", L["›"] },
        { "swap", "transfer", L["‹›"] }, { "lock", "unlock", L["L"] },
    }
    for _, w in ipairs(want) do
        local btn = hb.extras[w[1]]
        if NS.Constants.ICONS_PENDING[w[2]] then
            assertEqual(btn:GetArt(), nil, w[1] .. ": no art while " .. w[2] .. " waits on its file")
            assertEqual(btn.label:GetText(), w[3], w[1] .. ": its glyph")
        else
            assertEqual(btn:GetArt(), w[2], w[1] .. "'s art")
        end
    end
    assertEqual(NS.Constants.ICONS_PENDING["chevron-left"], nil, "chevron-left is restored (D6)")
    c.done()
end)

test("mats tree: lock mark present; locked blocks drag-to-float and moving", function()
    -- red under: a Mats tree that moves while the shared lock is on, a lock of its own, or a drop
    -- point written while locked
    local c = setup()
    local NS = c.NS
    local MT = NS.MatsTree
    MT.ShowItem(I.herb)
    local f, lock = MT.Frame(), MT.Chrome().hb.extras.lock
    local seen, restore = spyWrites(NS, "tree.locked")
    lock:__fire("OnClick", "LeftButton")
    assertEqual(seen[1], true, "the shared tree.locked, through the seam")
    assertEqual(lock:GetArt(), "lock", "the face flips")
    assertFalse(f:IsMovable(), "not movable while locked")
    local moves = rawget(f, "__moves") or 0
    f.titleBar:__fire("OnDragStart")
    f.titleBar:__fire("OnDragStop")
    assertEqual(rawget(f, "__moves") or 0, moves, "no move started")
    assertEqual(NS.db.profile.tree.matsPoint, nil, "no drop point written")
    lock:__fire("OnClick", "LeftButton")
    assertEqual(seen[2], false)
    assertTrue(f:IsMovable(), "movable again")
    f.titleBar:__fire("OnDragStart")
    assertEqual(rawget(f, "__moves"), moves + 1, "the drag moves it")
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", c.m.UIParent, "TOPLEFT", 40, -50)
    f.titleBar:__fire("OnDragStop")
    local p = NS.db.profile.tree.matsPoint
    assertEqual(p[1], "TOPLEFT", "and the drop is saved")
    assertEqual(p[3], 40)
    restore()
    c.done()
end)

test("mats tree: the action bar tracks or lists the selected recipe row; disabled for the item root, an unlearned recipe or no selection", function()
    -- red under: the Recipe tree's root action (a used-in root acts on nothing), or Track enabled on
    -- a recipe the player cannot craft
    local c = setup()
    local NS = c.NS
    local MT = NS.MatsTree
    c.learn(I.dagger)
    MT.ShowItem(I.herb)
    local A = MT.View():Actions()
    assertTrue(A.minus == nil and A.plus == nil, "no stepper: it acts on one craft")
    assertFalse(A.track:IsEnabled(), "no selection")
    assertFalse(A.shop:IsEnabled())
    MT.View():Rows()[1].select:__fire("OnClick", "LeftButton")
    assertFalse(A.track:IsEnabled(), "the item root")
    recipeRow(MT.View(), I.potion).select:__fire("OnClick", "LeftButton")
    assertFalse(A.track:IsEnabled(), "an unlearned recipe")
    assertFalse(A.shop:IsEnabled())
    recipeRow(MT.View(), I.dagger).select:__fire("OnClick", "LeftButton")
    assertTrue(A.track:IsEnabled(), "a known recipe row")
    assertTrue(A.shop:IsEnabled())
    A.track:__fire("OnClick")
    A.shop:__fire("OnClick")
    assertEqual(c.got.TRACK_ADD[1][1], I.dagger)
    assertEqual(c.got.TRACK_ADD[1][2], 1)
    assertEqual(c.got.SHOP_ADD[1][1], I.dagger)
    assertEqual(c.got.SHOP_ADD[1][2], 1)
    c.done()
end)

test("mats tree: the footer reads Used in N recipes · K known and v<version>", function()
    local c = setup()
    local NS, L = c.NS, c.NS.L
    local MT = NS.MatsTree
    c.learn(I.dagger)
    MT.ShowItem(I.herb)
    local foot = MT.Chrome().footer
    assertEqual(foot.left:GetText(), L["Used in %d recipes · %d known"]:format(2, 1))
    assertEqual(foot.right:GetText(), "v" .. NS.Version())
    c.done()
end)

test("mats tree: the drop point is saved under tree.matsPoint; HIGH strata; in UISpecialFrames", function()
    -- red under: the Mats tree at MEDIUM under the Professions window, sharing the Recipe tree's
    -- tree.point, or deaf to Escape
    local c = setup()
    local NS, m = c.NS, c.m
    local MT = NS.MatsTree
    assertTrue(MT.Show(), "shows with nothing opened")
    local f = MT.Frame()
    assertEqual(f:GetFrameStrata(), "HIGH")
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.WINDOW)
    assertTrue(f:IsClampedToScreen(), "clamped")
    assertEqual(f.body:GetText(), NS.L["Click a mat on the mats bar to see the recipes that use it."])
    local found = false
    for _, name in ipairs(m.UISpecialFrames) do if name == NS.Constants.MATS_TREE.NAME then found = true end end
    assertTrue(found, "in UISpecialFrames")
    NS.db.profile.tree.matsPoint = { "TOPLEFT", "BOTTOMLEFT", 100, 500 }
    MT.ApplySettings()
    local point, rel, relPoint, x, y = f:GetPoint(1)
    assertEqual(point .. ">" .. relPoint, "TOPLEFT>BOTTOMLEFT")
    assertTrue(rel == m.UIParent, "relative to UIParent")
    assertEqual(x, 100)
    assertEqual(y, 500)
    assertEqual(NS.db.profile.tree.point, nil, "the Recipe tree's point untouched")
    f:Hide()
    assertFalse(MT.IsShown(), "Escape's plain hide closes it")
    NS.SetByPath("enabled", false)
    assertFalse(MT.Show(), "refused while disabled")
    c.done()
end)

test("mats tree: test mode shows the used-in sample under the strip", function()
    -- red under: test mode leaving the Mats tree on the player's data, or no strip saying so
    local c = setup()
    local NS = c.NS
    local MT = NS.MatsTree
    MT.Show()
    NS.ToggleTestMode()
    local chrome = MT.Chrome()
    assertTrue(chrome.strip ~= nil and chrome.strip:IsShown(), "the test strip")
    local node = MT.View():Node()
    assertTrue(node ~= nil and node.usedIn == true, "a used-in sample")
    assertEqual(#MT.View():Rows(), 1 + #node.children, "its item and its recipes")
    assertTrue(#node.children >= 3, "a few recipes")
    assertEqual(chrome.footer.left:GetText(), NS.TestMode.MatsStatus(), "the sample's status line")
    assertFalse(MT.View():Actions().track:IsEnabled(), "the sample acts on nothing")
    NS.ToggleTestMode()
    assertFalse(chrome.strip:IsShown(), "off: the strip goes")
    assertEqual(MT.View():Node(), nil, "and the sample with it")
    c.done()
end)

test("mats tree: ShowItem takes a positive whole item id only; RecipeTree's ShowItem and PinRecipe too", function()
    -- red under: 0, a negative or a fractional id pushed onto the history as a root
    local c = setup()
    local NS = c.NS
    local MT, RT = NS.MatsTree, NS.RecipeTree
    for _, bad in ipairs({ 0, -5, 1.5, "word", "0" }) do
        assertFalse(MT.ShowItem(bad), "MT.ShowItem(" .. tostring(bad) .. ")")
        assertFalse(RT.PinRecipe(bad), "RT.PinRecipe(" .. tostring(bad) .. ")")
        if bad ~= "word" then assertFalse(RT.ShowItem(bad), "RT.ShowItem(" .. tostring(bad) .. ")") end
    end
    assertEqual(MT.ShownItem(), nil, "nothing shown")
    assertFalse(MT.CanBack(), "nothing pushed")
    c.done()
end)
