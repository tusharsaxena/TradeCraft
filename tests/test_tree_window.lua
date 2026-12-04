-- tests/test_tree_window.lua — the Recipe tree window's scaffold (modules/TreeWindow.lua): the openers,
-- the stand-down refusal, the item opener, the remembered position and the layers.
local T = _G.TC_TEST
local test, assertTrue, assertFalse = T.test, T.assertTrue, T.assertFalse
local assertEqual = T.assertEqual

test("tree window: show, hide and toggle", function()
    local NS = T.enableAddon()
    local TW = NS.TreeWindow
    assertTrue(TW.Show())
    assertTrue(TW.IsShown())
    TW.Hide()
    assertFalse(TW.IsShown())
    assertTrue(TW.Toggle(), "toggle shows")
    assertFalse(TW.Toggle(), "toggle hides")
end)

test("tree window: the body says what to do outside test mode", function()
    local NS = T.enableAddon()
    NS.TreeWindow.Show()
    assertEqual(NS.TreeWindow.Frame().body:GetText(),
        NS.L["Select a recipe in the Professions window to see its mats."])
end)

test("tree window: `/tc tree <id>` opens the window on that item", function()
    local NS = T.enableAddon()
    NS.Slash:OnSlash("tree 2589")
    assertTrue(NS.TreeWindow.IsShown())
    assertEqual(NS.TreeWindow.ShownItem(), 2589)
end)

test("tree window: refused while disabled, with the disabled line", function()
    local NS, _, m = T.enableAddon()
    NS.SetByPath("enabled", false)
    local before = #m.__printed()
    assertFalse(NS.TreeWindow.Show())
    assertFalse(NS.TreeWindow.IsShown())
    assertTrue(#m.__printed() > before, "a refusal line was printed")
end)

test("tree window: the drop point is saved and read back", function()
    local NS = T.enableAddon()
    NS.TreeWindow.Show()
    local f = NS.TreeWindow.Frame()
    f.GetPoint = function() return "TOPLEFT", nil, "TOPLEFT", 40, -50 end
    f.titleBar:GetScript("OnDragStop")(f.titleBar)
    local p = NS.db.profile.tree.point
    assertEqual(p[1], "TOPLEFT")
    assertEqual(p[3], 40)
end)

test("tree window: strata from the layers table, closed by Escape", function()
    local NS, _, m = T.enableAddon()
    NS.TreeWindow.Show()
    local f = NS.TreeWindow.Frame()
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.WINDOW)
    local found = false
    for _, name in ipairs(m.UISpecialFrames) do if name == NS.Constants.TREE_WINDOW.NAME then found = true end end
    assertTrue(found, "in UISpecialFrames")
end)

test("tree window: HIGH strata, a window opened on demand (frame-layering-§1 T4, owner ruling 2026-12-04)", function()
    -- red under: the window at MEDIUM, under other windows the player has open
    local NS = T.enableAddon()
    NS.TreeWindow.Show()
    assertEqual(NS.TreeWindow.Frame():GetFrameStrata(), "HIGH")
end)

test("tree window: `/tc tree <link>` opens on the linked item; a word it cannot read prints the usage", function()
    -- red under: a shift-clicked link cleared without a word, or a bare `/tc tree` wiping the root
    local NS, _, m = T.enableAddon()
    NS.Slash:OnSlash("tree |cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r")
    assertEqual(NS.TreeWindow.ShownItem(), 2589, "the link's item")
    local before = #m.__printed()
    NS.Slash:OnSlash("tree linen")
    assertTrue(#m.__printed() > before, "a usage line")
    assertEqual(NS.TreeWindow.ShownItem(), 2589, "the window keeps its item")
    NS.TreeWindow.Hide()
    NS.Slash:OnSlash("tree")
    assertTrue(NS.TreeWindow.IsShown(), "a bare `/tc tree` shows the window")
    assertEqual(NS.TreeWindow.ShownItem(), 2589, "on what it had")
end)
