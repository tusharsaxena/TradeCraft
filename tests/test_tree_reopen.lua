-- tests/test_tree_reopen.lua — the Recipe tree's side button (modules/TreeReopen.lua; a slim tab until
-- round 4): a square button of ours in the side-tab column on the Professions window's right edge, shown exactly while the addon stands up, the Professions
-- window is on screen and the Recipe tree is not shown (either placement); a click opens the tree as
-- the player asked (docked while tree.dock) on the window's current recipe.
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

test("tree reopen: built from LargeSideTabButtonTemplate as the Professions window's child, Ability_Repair filling it", function()
    -- red under: round 4's Ka0s-skinned UIParent button (round 5, the owner: "does not match the look
    -- and feel of the other tabs"), or a child ForeverCore's column walk cannot see
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    local t = tab(NS)
    assertTrue(t ~= nil, "built with the host")
    assertEqual(NS.TreeReopen.Look(), "sidetab", "the host's side-tab look")
    assertTrue(t:GetParent() == P.pf, "the Professions window's child")
    assertEqual(rawget(t, "__template"), "LargeSideTabButtonTemplate", "the strip's own template")
    assertEqual(rawget(t.Icon, "__texture"), NS.Constants.RECIPE_TREE.SIDE_ICON, "Ability_Repair")
    assertEqual(NS.Constants.RECIPE_TREE.SIDE_ICON, "Interface\\Icons\\Ability_Repair")
    assertEqual(rawget(t, "__fill"), true, "the icon fills the tab's interior")
    c.done()
end)

test("tree reopen: the side tab's Ability_Repair is cropped 0.08 like every game icon (R10, skinning-§11)", function()
    -- red under: the template look drawing the game icon whole (anti-pattern #140; IR-R-TradeCraft review)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    local t = tab(NS)
    assertEqual(NS.TreeReopen.Look(), "sidetab", "precondition: the template look")
    local u = { t.Icon:GetTexCoord() }
    assertEqual(("%.2f,%.2f,%.2f,%.2f"):format(u[1], u[7], u[2], u[8]), "0.08,0.92,0.08,0.92", "cropped 0.08 a side")
    c.done()
end)

test("tree reopen: stays while the tree is open, checked; a click toggles the tree", function()
    -- red under: a button that goes away when the tree opens (round 5, the owner), or one whose
    -- checked state does not follow the tree
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    assertTrue(RT.IsShown(), "precondition: the host's show docks the tree")
    assertTrue(tabShown(NS), "shown beside the docked tree")
    assertTrue(tab(NS):GetChecked(), "checked while the tree shows")
    tab(NS):__fire("OnClick", "LeftButton")
    assertFalse(RT.IsShown(), "a click closes the tree")
    assertTrue(tabShown(NS), "the button stays")
    assertFalse(tab(NS):GetChecked(), "unchecked")
    nextFrame(c)
    tab(NS):__fire("OnClick", "LeftButton")
    assertTrue(RT.IsShown(), "a second click opens it")
    assertTrue(tab(NS):GetChecked(), "checked again")
    RT.Float()
    assertTrue(tabShown(NS) and tab(NS):GetChecked(), "floating: still shown and checked")
    c.done()
end)

test("tree reopen: without the template it falls back to the Ka0s look", function()
    -- red under: no button at all on a client without LargeSideTabButtonTemplate
    local c, P = setup({ noSideTemplate = true })
    local NS = c.NS
    openHost(c, P)
    local t = tab(NS)
    assertTrue(t ~= nil and tabShown(NS), "a button still")
    assertEqual(NS.TreeReopen.Look(), "ka0s")
    assertTrue(t:GetParent() == P.pf, "the window's child too")
    assertEqual(rawget(t.art, "__texture"), NS.Constants.RECIPE_TREE.SIDE_ICON, "Ability_Repair on its own art")
    c.done()
end)

test("tree reopen: a tab another addon adds where ours stands moves ours on the recheck, never under it", function()
    -- red under: a slot read once at the show, so a tab laid out later (SkillUp, ForeverCore) sits on ours
    local c, P = setup()
    local NS = c.NS
    P.tab(40, 20)
    P.pf:Show()                      -- the show places it; the recheck is still due
    local _, y0 = select(4, tab(NS):GetPoint(1))
    assertEqual(-y0, 68, "under the first tab, SIDE_GAP (one tab: no spacing to read) below it")
    P.tab(40, 70)                   -- another addon's tab, laid out after ours, over it
    c.m.__fireTimers()               -- the recheck, SIDE_RECHECK s after the show
    local _, y1 = select(4, tab(NS):GetPoint(1))
    assertEqual(-y1, 120, "moved under the new tab")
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
    assertTrue(RT.IsShown() and tabShown(NS), "reopened: the button stays")
    nextFrame(c)
    RT.Frame():Hide()                                       -- Escape (UISpecialFrames)
    assertTrue(tabShown(NS), "Escape: the tab shows")
    RT.Show()
    nextFrame(c)
    NS.Slash:OnSlash("hide")                                -- /tc hide
    assertFalse(RT.IsShown())
    assertTrue(tabShown(NS), "/tc hide: the tab shows")
    c.done()
end)

test("tree reopen: the tab hides with the host and comes back with it, the tree with it", function()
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
    assertFalse(NS.RecipeTree.IsShown(), "the player's close is remembered (round 5d)")
    assertTrue(tabShown(NS), "the host's next show brings the tab")
    c.done()
end)

test("tree reopen: a click opens the tree docked on the current recipe and writes no tree.open", function()
    -- red under: a click that opens the tree floating, or one that moves the open-with-the-host
    -- preference (round 5: only the settings page writes it)
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    RT.Hide()
    assertFalse(RT.IsShown(), "precondition: closed by the player")
    local current = NS.ReagentBadges.Current
    NS.ReagentBadges.Current = function() return I.dagger end
    tab(NS):__fire("OnClick", "LeftButton")
    NS.ReagentBadges.Current = current
    assertTrue(RT.IsShown(), "the click shows the tree")
    assertEqual(RT.Placement(), "docked", "docked, as tree.dock asks")
    assertEqual(NS.GetSetting("tree.open"), true, "untouched")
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
    assertTrue(tabShown(NS), "the button stays")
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

-- Where the button was laid: its TOPLEFT's x and y against the host's TOPRIGHT, and its size.
local function laid(P, NS)
    local t = tab(NS)
    local size
    rawset(t, "SetSize", function(self, w, h) size = { w, h } return self end)
    NS.TreeReopen.Update()
    rawset(t, "SetSize", nil)
    local point, rel, relPoint, x, y = t:GetPoint(1)
    assertEqual(point .. ">" .. relPoint, "TOPLEFT>TOPRIGHT", "on the host's right edge")
    assertTrue(rel == P.pf, "anchored to ProfessionsFrame")
    return x, -y, size and size[1], size and size[2]
end

test("tree reopen: with no side-tab column it stands where the docked tree starts, near the top, SIDE_DEFAULT square", function()
    -- red under: a button drawn over ForeverCore's or WhatsTraining's side tabs, or round 3's slim 24 x 96 tab
    local c, P = setup()
    local NS = c.NS
    local WIN = NS.Constants.RECIPE_TREE
    P.tab(30)   -- a tab with no readable top: no column, but the docked edge moves past it
    openHost(c, P)
    NS.RecipeTree.Hide()
    local t = tab(NS)
    local x, y, w, h = laid(P, NS)
    assertEqual(x, 30 + WIN.GAP, "past the 30 px side tab, as the docked tree is")
    assertEqual(y, NS.TreeChrome.TITLE_INSET, "level with the docked title bar")
    assertEqual(w, WIN.SIDE_DEFAULT, "SIDE_DEFAULT wide")
    assertEqual(h, WIN.SIDE_DEFAULT, "and square")
    assertTrue(t:GetParent() == P.pf, "the Professions window's child (round 5)")
    assertEqual(t:GetFrameStrata(), NS.Compat.FrameStrata(P.pf), "at the host's strata")
    c.done()
end)

test("tree reopen: in the side-tab column it takes the column's size and spacing, under the last tab", function()
    -- red under: the button somewhere off the column (round 4, the owner: "like the SkillUp button"), a
    -- size or spacing of its own, or a button laid over a tab
    local c, P = setup()
    local NS = c.NS
    for _, y in ipairs({ 20, 70, 120 }) do P.tab(40, y) end   -- 40 px tabs, 10 px apart
    openHost(c, P)
    NS.RecipeTree.Hide()
    local x, y, w, h = laid(P, NS)
    assertEqual(x, 0, "in the column")
    assertEqual(y, 170, "one spacing under the last tab")
    assertTrue(w == 40 and h == 40, "the column's size")
    c.done()
end)

test("tree reopen: it takes the first gap in the column that holds it, and never overlaps another addon's tab on UIParent", function()
    -- red under: a button over SkillUp's (a UIParent child hung on the column) or another addon's tab, or
    -- one pushed to the bottom past a free gap
    local c, P = setup()
    local NS = c.NS
    P.tab(40, 20)
    P.tab(40, 70)
    P.tab(40, 120, 40, c.m.UIParent)   -- SkillUp's: not the window's child
    P.tab(40, 400)                     -- a help tab low on the window
    openHost(c, P)
    NS.RecipeTree.Hide()
    local _, y = laid(P, NS)
    assertEqual(y, 170, "under the UIParent tab, in the gap above the low one")
    local x2, y2, size = NS.TreeReopen.Slot(P.pf)
    assertTrue(x2 == 0 and y2 == 170 and size == 40, "TR.Slot answers the same")
    c.done()
end)

test("tree reopen: one frame starting inside the window's edge does not pull the button under the window", function()
    -- red under: the column's leftmost x (2026-12-13 TC-36, the owner: the side button stood a little
    -- inside the frame): a small frame starting a few px inside the edge set the button's x
    local c, P = setup()
    local NS = c.NS
    P.tab(40, 20)
    P.tab(40, 70)
    local inside = P.tab(40, 120)
    rawset(inside, "GetLeft", function() return 1034 end)   -- 6 px inside the window's right edge
    rawset(inside, "GetRight", function() return 1074 end)
    openHost(c, P)
    NS.RecipeTree.Hide()
    local x, y = laid(P, NS)
    assertEqual(x, 0, "flush on the edge with the column's tabs")
    assertEqual(y, 170, "under the last tab")
    c.done()
end)

test("tree reopen: a UIParent frame on the edge's line but above or below the window is not a column tab", function()
    -- red under: the owner's 2026-12-13 report, the button "floating way above the window": another
    -- addon's small UIParent frame high on the screen in line with the window's right edge was read
    -- as the column's top tab, and the button took the big gap between it and the real tabs
    local c, P = setup()
    local NS = c.NS
    P.tab(40, -400, 40, c.m.UIParent)   -- far above the window's top
    P.tab(40, 20)
    P.tab(40, 70)
    P.tab(40, 900, 40, c.m.UIParent)    -- below the window's bottom (600 high)
    openHost(c, P)
    NS.RecipeTree.Hide()
    local x, y = laid(P, NS)
    assertEqual(x, 0, "in the column")
    assertEqual(y, 120, "under the window's own last tab, not above the window")
    c.done()
end)

test("tree reopen: with no room left in the column it stands where the docked tree starts", function()
    -- red under: a button laid past the window's bottom, or over the column's last tab
    local c, P = setup()
    local NS = c.NS
    for y = 20, 560, 50 do P.tab(40, y) end   -- the column runs to the window's bottom (600 high)
    openHost(c, P)
    NS.RecipeTree.Hide()
    assertEqual(NS.TreeReopen.Slot(P.pf), nil, "no slot")
    local x, y, w = laid(P, NS)
    assertEqual(x, NS.RecipeTree.DockX(), "past the column")
    assertEqual(y, NS.TreeChrome.TITLE_INSET)
    assertEqual(w, NS.Constants.RECIPE_TREE.SIDE_DEFAULT)
    c.done()
end)
test("tree reopen: the tooltip `Open the Recipe Tree`", function()
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    NS.RecipeTree.Hide()
    local t = tab(NS)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(el, title, _, kind, opts) seen = { el = el, title = title, kind = kind, opts = opts } end
    t:__fire("OnEnter")
    Tip.ShowLines = real
    assertTrue(seen ~= nil and seen.el == t, "shown for the button")
    assertEqual(seen.title, NS.L["Open the Recipe Tree"])
    assertEqual(seen.kind, "body", "beside the button")
    assertEqual(seen.opts and seen.opts.skin, "TradeCraft", "in the skin owner's colors")
    c.done()
end)
test("tree reopen: the Ka0s fallback's hover shows a wash in the skin's hover color, a skin switch repaints it", function()
    -- red under: no hover, or a color applied once at build and never again
    local c, P = setup({ noSideTemplate = true })
    local NS = c.NS
    openHost(c, P)
    local t = tab(NS)
    assertFalse(t.hot:IsShown(), "no wash at rest")
    local real = NS.Skin.Color
    NS.Skin.Color = function(name, ...)
        if name == "btn.hover" then return 0.7, 0.8, 0.9, 1 end
        return real(name, ...)
    end
    NS.SkinRepaint()
    assertEqual(rawget(t.hot, "__color")[1], 0.7, "the switch repainted the wash")
    t:__fire("OnEnter")
    assertTrue(t.hot:IsShown(), "hover: the wash")
    t:__fire("OnLeave")
    assertFalse(t.hot:IsShown(), "back at rest")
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
    assertTrue(tabShown(NS), "the button stays beside it")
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

-- The tooltip's title on the next hover.
local function tipTitle(c, t)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, title) seen = title end
    t:__fire("OnEnter")
    Tip.ShowLines = real
    return seen
end

test("tree reopen: the tooltip says Close while the tree shows, Open while it does not", function()
    -- red under: `Open the Recipe Tree` on a button whose click closes it (round 5 review)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    assertTrue(NS.RecipeTree.IsShown(), "precondition: docked with the host")
    assertEqual(tipTitle(c, tab(NS)), NS.L["Close the Recipe Tree"], "shown: Close")
    NS.RecipeTree.Hide()
    assertEqual(tipTitle(c, tab(NS)), NS.L["Open the Recipe Tree"], "hidden: Open")
    c.done()
end)

test("tree reopen: a click the tree refuses leaves the button unchecked", function()
    -- red under: the CheckButton's own toggle on the click left standing when the show did not happen
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    RT.Hide()
    local show, showRecipe = RT.Show, RT.ShowRecipe
    RT.Show = function() return false end
    RT.ShowRecipe = function() return false end
    local t = tab(NS)
    t:SetChecked(true)                     -- the client's CheckButton checks itself on the click
    t:__fire("OnClick", "LeftButton")
    RT.Show, RT.ShowRecipe = show, showRecipe
    assertFalse(RT.IsShown(), "precondition: refused")
    assertFalse(t:GetChecked(), "unchecked: the tree did not show")
    c.done()
end)

-- The button's box as the client reads it: its left and right from its anchor and size.
local function geometry(t)
    rawset(t, "GetLeft", function(self) return 1040 + select(4, self:GetPoint(1)) end)
    rawset(t, "GetRight", function(self)
        local w = self:GetWidth()
        return self:GetLeft() + ((w and w > 0) and w or 36)
    end)
end

local function treeX(NS) return select(4, NS.RecipeTree.Frame():GetPoint(1)) end

test("tree reopen: with no side-tab column the docked tree never starts under the button, even on the host's first frame", function()
    -- red under: the tree placed while the button was still hidden, then the button shown over it until
    -- the next frame's re-read (round 5 review)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    geometry(tab(NS))
    P.pf:Hide()
    c.m.__fireTimers()
    P.pf:Show()                            -- the host's first frame: no timer has run
    assertTrue(NS.RecipeTree.IsShown(), "precondition: docked again")
    assertTrue(treeX(NS) >= tab(NS):GetRight() - 1040 + NS.Constants.RECIPE_TREE.GAP, "past the button")
    c.done()
end)

test("tree reopen: the button moving into a column re-places the docked tree", function()
    -- red under: the docked tree left where the button's old spot pushed it, a gap beside the window
    -- until something else re-placed it (round 5 review)
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    geometry(tab(NS))
    P.pf:Hide()
    c.m.__fireTimers()
    openHost(c, P)
    local before = treeX(NS)
    P.tab(30, 20)                          -- another addon's tab: now there is a column
    NS.TreeReopen.Update()
    assertEqual(select(4, tab(NS):GetPoint(1)), 0, "the button joined the column")
    assertTrue(treeX(NS) ~= before, "the tree moved")
    assertEqual(treeX(NS), NS.RecipeTree.DockX(), "to the edge read now")
    c.done()
end)
