-- tests/test_tree_reopen.lua — the Recipe tree's reopen tab (modules/TreeReopen.lua): a slim tab of ours
-- on the Professions window's right edge, shown exactly while the addon stands up, the Professions
-- window is on screen and the Recipe tree is not shown (either placement); a click opens the tree as
-- the player asked (tree.open = true, docked while tree.dock) on the window's current recipe.
--
-- The fixture is tests/tree_env.lua's: a fake ProfessionsFrame (right edge at 1040), and frames whose
-- Show / Hide fire OnShow / OnHide down the tree and whose anchors are recorded.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local function setup(opts) return Env.setup(T, opts) end
local function nextFrame(c) c.m.__now = c.m.__now + 1 end

-- Open the Professions window: the follower's OnShow docks the tree (tree.open defaults true).
local function openHost(c, P)
    P.pf:Show()
    c.m.__fireTimers()
end

local function tab(NS) return NS.TreeReopen.Tab() end
local function tabShown(NS)
    local t = tab(NS)
    return t ~= nil and t:IsShown() == true and t:IsVisible() == true
end

test("tree reopen: hidden while the tree shows, docked or floating", function()
    -- red under: a tab drawn beside the open tree (the v0.1.0 ‹ tab the v0.2.0 design removed)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    assertTrue(NS.RecipeTree.IsShown(), "precondition: the host's show docks the tree")
    assertFalse(tabShown(NS), "no tab beside the docked tree")
    NS.RecipeTree.Float()
    assertTrue(NS.RecipeTree.IsShown())
    assertFalse(tabShown(NS), "no tab while the floating tree shows")
    c.done()
end)

test("tree reopen: the close mark, Escape and `/tc hide` each bring the tab with the host open", function()
    -- red under: no way back in once the docked tree is closed (the owner's report)
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    RT.Chrome().hb.close:__fire("OnClick", "LeftButton")   -- the close mark
    assertFalse(RT.IsShown())
    assertTrue(tabShown(NS), "the close mark: the tab shows")
    tab(NS):__fire("OnClick", "LeftButton")
    assertFalse(tabShown(NS), "reopened: the tab goes")
    nextFrame(c)
    RT.Frame():Hide()                                       -- Escape (UISpecialFrames)
    assertTrue(tabShown(NS), "Escape: the tab shows")
    RT.Show()
    assertFalse(tabShown(NS))
    nextFrame(c)
    NS.Slash:OnSlash("hide")                                -- /tc hide
    assertFalse(RT.IsShown())
    assertTrue(tabShown(NS), "/tc hide: the tab shows")
    c.done()
end)

test("tree reopen: the tab hides with the host and comes back with it while the tree stays closed", function()
    -- red under: a tab left on screen where the Professions window was
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    assertTrue(tabShown(NS))
    nextFrame(c)
    P.pf:Hide()
    assertFalse(tab(NS):IsShown(), "the host's hide takes the tab down")
    nextFrame(c)
    openHost(c, P)
    assertFalse(NS.RecipeTree.IsShown(), "the tree was left closed")
    assertTrue(tabShown(NS), "the host's next show brings the tab")
    c.done()
end)

test("tree reopen: a click opens the tree docked on the current recipe and writes tree.open", function()
    -- red under: a click that opens the tree floating, or shows it without remembering it open
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    RT.Hide()
    assertEqual(NS.GetSetting("tree.open"), false, "precondition: closed by the player")
    local current = NS.ReagentBadges.Current
    NS.ReagentBadges.Current = function() return I.dagger end
    tab(NS):__fire("OnClick", "LeftButton")
    NS.ReagentBadges.Current = current
    assertTrue(RT.IsShown(), "the click shows the tree")
    assertEqual(RT.Placement(), "docked", "docked, as tree.dock asks")
    assertEqual(NS.GetSetting("tree.open"), true, "a show the player asked for")
    assertEqual(RT.Current(), I.dagger, "on the Professions window's current recipe")
    assertTrue(RT.IsFollowing(), "following the selection, as the Recipe tree button leaves it")
    c.done()
end)

test("tree reopen: with no recipe selected a click shows the tree on what it had", function()
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    tab(NS):__fire("OnClick", "LeftButton")
    assertTrue(NS.RecipeTree.IsShown())
    assertEqual(NS.GetSetting("tree.open"), true)
    c.done()
end)

test("tree reopen: the floating tree closed with the host open shows the tab too", function()
    -- red under: a tab offered only for the docked placement
    local c, P = setup()
    local NS = c.NS
    NS.SetByPath("tree.dock", false)
    openHost(c, P)
    assertFalse(NS.RecipeTree.IsShown(), "dock off: the host's show brings no tree")
    assertTrue(tabShown(NS), "the tab is the way in")
    tab(NS):__fire("OnClick", "LeftButton")
    assertTrue(NS.RecipeTree.IsShown())
    assertEqual(NS.RecipeTree.Placement(), "floating", "floating, as tree.dock asks")
    assertFalse(tabShown(NS))
    c.done()
end)

test("tree reopen: never shown while the Professions window is closed", function()
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.Show()
    NS.RecipeTree.Hide()
    assertFalse(tabShown(NS), "no host, no tab")
    c.done()
end)

test("tree reopen: on the host's right edge past other addons' side tabs, near the top, 24 x 96", function()
    -- red under: a tab drawn over ForeverCore's or WhatsTraining's side tabs
    local c, P = setup()
    local NS = c.NS
    local WIN = NS.Constants.RECIPE_TREE
    P.tab(30)
    openHost(c, P)
    NS.RecipeTree.Hide()
    local t = tab(NS)
    local point, rel, relPoint, x, y = t:GetPoint(1)
    assertEqual(point, "TOPLEFT", "its left edge on the host's right edge")
    assertTrue(rel == P.pf, "anchored to ProfessionsFrame")
    assertEqual(relPoint, "TOPRIGHT")
    assertEqual(x, 30 + WIN.GAP, "past the 30 px side tab, as the docked tree is")
    assertEqual(y, -NS.TreeChrome.TITLE_INSET, "level with the docked title bar")
    assertTrue(t:GetParent() == c.m.UIParent, "a child of UIParent, as the tree window is")
    assertEqual(t:GetFrameStrata(), NS.Compat.FrameStrata(P.pf), "at the host's strata")
    local size
    rawset(t, "SetSize", function(self, w, h) size = { w, h } return self end)
    NS.TreeReopen.Update()
    rawset(t, "SetSize", nil)
    assertEqual(size and size[1], 24, "24 px wide")
    assertEqual(size and size[2], 96, "96 px tall")
    c.done()
end)

test("tree reopen: a chevron-right mark and the tooltip `Open the Recipe Tree`", function()
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    local t = tab(NS)
    assertEqual(rawget(t.art, "__texture"), NS.Icon("chevron-right"), "the catalog's chevron-right")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(el, title, _, kind, opts) seen = { el = el, title = title, kind = kind, opts = opts } end
    t:__fire("OnEnter")
    Tip.ShowLines = real
    assertTrue(seen ~= nil and seen.el == t, "shown for the tab")
    assertEqual(seen.title, NS.L["Open the Recipe Tree"])
    assertEqual(seen.kind, "body", "beside the tab")
    assertEqual(seen.opts and seen.opts.skin, "TradeCraft", "in the skin owner's colors")
    c.done()
end)

test("tree reopen: hover lightens the mark in the skin's hover color, a skin switch repaints it", function()
    -- red under: a color applied once at build and never again
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    local t = tab(NS)
    local real = NS.Skin.Color
    NS.Skin.Color = function(name, ...)
        if name == "btn.icon" then return 0.1, 0.2, 0.3, 1 end
        if name == "btn.hover" then return 0.7, 0.8, 0.9, 1 end
        return real(name, ...)
    end
    NS.SkinRepaint()
    assertEqual(select(1, t.art:GetVertexColor()), 0.1, "the switch repainted the mark at rest")
    t:__fire("OnEnter")
    assertEqual(select(1, t.art:GetVertexColor()), 0.7, "hover: the skin's hover color")
    t:__fire("OnLeave")
    assertEqual(select(1, t.art:GetVertexColor()), 0.1, "back at rest")
    NS.Skin.Color = real
    c.done()
end)

test("tree reopen: never writes to ProfessionsFrame and polls nothing", function()
    -- red under: a field or a hook on the Blizzard frame, or an OnUpdate watching the tree
    local c, P = setup({ noLoad = true })
    local NS = c.NS
    local before = Env.keys(P.pf)
    P.load()
    openHost(c, P)
    NS.RecipeTree.Hide()
    tab(NS):__fire("OnClick", "LeftButton")
    NS.RecipeTree.Hide()
    nextFrame(c)
    P.pf:Hide()
    P.pf:Show()
    assertEqual(Env.keys(P.pf), before, "ProfessionsFrame's own keys are unchanged")
    assertEqual(tab(NS):GetScript("OnUpdate"), nil, "no OnUpdate")
    c.done()
end)

test("tree reopen: hidden while stood down, back on stand-up", function()
    -- red under: a tab still offered on a disabled addon (slash-commands-§7)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    assertTrue(tabShown(NS))
    NS.SetByPath("enabled", false)
    assertFalse(tab(NS):IsShown(), "the stand-down takes the tab down")
    nextFrame(c)
    P.pf:Hide()
    P.pf:Show()
    c.m.__fireTimers()
    assertFalse(tab(NS):IsShown(), "a host show while stood down brings no tab")
    tab(NS):__fire("OnClick", "LeftButton")
    assertFalse(NS.RecipeTree.IsShown(), "a click while stood down opens nothing")
    NS.SetByPath("enabled", true)
    assertTrue(tabShown(NS), "back on stand-up with the tree still closed")
    c.done()
end)

test("tree reopen: test mode's sample window covers it, and its end brings it back", function()
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    NS.ToggleTestMode()
    assertTrue(NS.RecipeTree.IsShown(), "the sample window is up")
    assertFalse(tabShown(NS), "no tab beside it")
    NS.ToggleTestMode()
    assertFalse(NS.RecipeTree.IsShown())
    assertTrue(tabShown(NS), "the tab is back")
    c.done()
end)

test("tree reopen: nothing is built with no Professions window", function()
    local NS = T.enableAddon()
    NS.RecipeTree.Show()
    NS.RecipeTree.Hide()
    NS.TreeReopen.Update()
    assertEqual(NS.TreeReopen.Tab(), nil, "no host, no tab")
end)
