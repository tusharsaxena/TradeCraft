-- tests/test_recipe_tree.lua — the Recipe tree window (modules/RecipeTree.lua, v0.2.0's M2): one frame
-- with two placements, docked beside the Professions window through a follower frame of ours or
-- floating; the remembered open state (tree.open), the dock and lock marks, drag to float, the
-- RECIPE_SELECTED sender, the `Recipe tree ›` button (TREE_TOGGLE) and the v0.1.0 window's openers.
-- Review Focus 1 (the Professions window closes while docked, then opens again) is here.
--
-- The fixture is tests/tree_env.lua's: a fake ProfessionsFrame, and frames whose Show / Hide fire
-- OnShow / OnHide down the tree, whose IsVisible walks the parents and whose anchors are recorded.
-- GetTime() is the mock's `__now`: `nextFrame` moves it, since the Escape rule compares frames.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local function setup(opts) return Env.setup(T, opts) end
local function nextFrame(c) c.m.__now = c.m.__now + 1 end

-- Every NS.SetByPath call on `path`, recorded while the real write still happens.
local function spyWrites(NS, path)
    local seen, real = {}, NS.SetByPath
    NS.SetByPath = function(p, v, ...)
        if p == path then seen[#seen + 1] = v end
        return real(p, v, ...)
    end
    return seen, function() NS.SetByPath = real end
end

local function marks(RT) return RT.Frame().headerButtons.extras end

-- Open the Professions window: the follower's OnShow docks the tree (tree.open defaults true).
local function openHost(c, P)
    P.pf:Show()
    c.m.__fireTimers()
end

-- ── one frame, two placements ───────────────────────────────────────────────────────────────

test("recipe tree: one frame, a child of UIParent in both placements", function()
    -- red under: a docked panel parented to ProfessionsFrame (its pixel watch and strata follow it)
    local c, P = setup()
    local RT, m = c.NS.RecipeTree, c.m
    openHost(c, P)
    assertTrue(RT.IsShown(), "the host's show brings the tree up")
    assertEqual(RT.Placement(), "docked")
    assertTrue(RT.Frame():GetParent() == m.UIParent, "docked: a child of UIParent")
    assertEqual(rawget(RT.Frame(), "__name"), "TradeCraftRecipeTree", "its global name, given to CreateFrame")
    RT.Float()
    assertEqual(RT.Placement(), "floating")
    assertTrue(RT.Frame():GetParent() == m.UIParent, "floating: the same frame, still UIParent's")
    c.done()
end)

test("recipe tree: docked anchors past the side tabs at ProfessionsFrame's right edge; there is no edge tab", function()
    -- red under: the window drawn over ForeverCore's or WhatsTraining's tabs, or the v0.1.0 ‹ tab
    local c, P = setup()
    local RT, GAP = c.NS.RecipeTree, c.NS.Constants.RECIPE_TREE.GAP
    P.tab(30)
    openHost(c, P)
    local point, rel, relPoint, x = RT.Frame():GetPoint(1)
    assertEqual(point, "TOPLEFT")
    assertTrue(rel == P.pf, "anchored to ProfessionsFrame")
    assertEqual(relPoint, "TOPRIGHT")
    assertEqual(x, 30 + GAP, "past the 30 px side tab")
    local p2, _, rp2 = RT.Frame():GetPoint(2)
    assertEqual(p2 .. ">" .. rp2, "BOTTOMLEFT>BOTTOMRIGHT", "and the host's height")
    assertEqual(RT.Offset(), 30)
    assertTrue(RT.Tab == nil, "no edge tab")
    c.done()
end)

test("recipe tree: never writes to ProfessionsFrame", function()
    -- red under: any field set on the Blizzard frame (the window, its follower, an offset, a flag)
    local c, P = setup({ noLoad = true })
    local RT = c.NS.RecipeTree
    local before = Env.keys(P.pf)
    P.load()
    openHost(c, P)
    P.select(I.dagger)
    RT.Float()
    RT.Dock()
    nextFrame(c)
    P.pf:Hide()
    P.pf:Show()
    assertEqual(Env.keys(P.pf), before, "ProfessionsFrame's own keys are unchanged")
    c.done()
end)

test("recipe tree: strata is ProfessionsFrame's while docked and HIGH while floating", function()
    -- red under: a HIGH docked tree covering the panels pushed beside ProfessionsFrame (D10)
    local c, P = setup()
    local RT = c.NS.RecipeTree
    P.pf:SetFrameStrata("LOW")
    openHost(c, P)
    assertEqual(RT.Frame():GetFrameStrata(), "LOW", "docked: the host's strata")
    RT.Float()
    assertEqual(RT.Frame():GetFrameStrata(), "HIGH", "floating: the window strata")
    c.done()
end)

test("recipe tree: Placement reads the follower's visibility, not its shown flag", function()
    -- red under: follower:IsShown(), which stays true while ProfessionsFrame is hidden
    local c, P = setup()
    local RT = c.NS.RecipeTree
    assertTrue(RT.Follower() ~= nil, "the follower is built")
    assertTrue(RT.Follower():IsShown(), "its own shown flag is set")
    assertFalse(P.pf:IsShown(), "the host is closed")
    assertTrue(c.NS.GetSetting("tree.dock"), "tree.dock is on")
    assertEqual(RT.Placement(), "floating")
    c.done()
end)

-- ── the button and the remembered open state ────────────────────────────────────────────────

test("recipe tree: the Recipe tree button toggles it and remembers", function()
    -- red under: the open state kept for the session only, or written around the seam
    local c, P = setup()
    local NS = c.NS
    openHost(c, P)
    local writes, restore = spyWrites(NS, "tree.open")
    NS.bus:SendMessage(NS.MSG.TREE_TOGGLE, I.dagger)
    assertTrue(NS.RecipeTree.IsShown(), "shown on that recipe")
    assertEqual(NS.RecipeTree.Current(), I.dagger)
    assertEqual(NS.GetSetting("tree.open"), true)
    NS.bus:SendMessage(NS.MSG.TREE_TOGGLE, I.dagger)
    assertFalse(NS.RecipeTree.IsShown(), "the second click hides it")
    assertEqual(NS.GetSetting("tree.open"), false, "remembered closed")
    nextFrame(c)
    P.pf:Hide()
    nextFrame(c)
    openHost(c, P)
    assertFalse(NS.RecipeTree.IsShown(), "the Professions window reopens without it")
    assertEqual(writes[#writes], false, "the writes went through NS.SetByPath")
    assertTrue(#writes >= 2, "both writes seen")
    restore()
    c.done()
end)

test("recipe tree: the button shows this recipe when the tree shows another root", function()
    -- red under: the button hiding a tree pinned on an item, or one showing another recipe
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    RT.ShowItem(I.herb)
    assertFalse(RT.IsFollowing(), "pinned on the item")
    NS.bus:SendMessage(NS.MSG.TREE_TOGGLE, I.dagger)
    assertTrue(RT.IsShown(), "still shown")
    assertEqual(RT.Current(), I.dagger, "on the button's recipe")
    assertTrue(RT.IsFollowing(), "following again")
    RT.ShowRecipe(I.potion)
    NS.bus:SendMessage(NS.MSG.TREE_TOGGLE, I.dagger)
    assertTrue(RT.IsShown(), "showing another recipe: the button shows this one")
    assertEqual(RT.Current(), I.dagger)
    c.done()
end)

test("recipe tree: tree.open is a schema row, default true, drawn by no control", function()
    -- red under: a stray checkbox on the Recipe tree page, or a default written outside defaults/
    local c = setup()
    local NS = c.NS
    local row = NS.FindSchemaRow("tree.open")
    assertTrue(row ~= nil, "the row exists")
    assertEqual(row.type, "bool")
    assertEqual(row.skipRender, true)
    assertEqual(NS.defaults.profile.tree.open, true)
    assertEqual(NS.defaults.profile.tree.locked, false)
    local AceGUI = c.m.LibStub("AceGUI-3.0")
    local made, create = {}, AceGUI.Create
    AceGUI.Create = function(self, kind, ...)
        local w = create(self, kind, ...)
        made[#made + 1] = w
        return w
    end
    local ctx = NS.Helpers.__panelFor("tree")
    ctx.panel.IsShown = function() return true end
    NS.Helpers.RefreshPanel(ctx, true)
    AceGUI.Create = create
    local function drawn(text)
        for _, w in ipairs(made) do
            for _, k in ipairs({ "text", "labelText" }) do
                if type(w[k]) == "string" and w[k]:find(text, 1, true) then return true end
            end
        end
        return false
    end
    assertTrue(drawn(NS.L["Lock the tree windows"]), "the page draws its rows (tree.locked)")
    assertFalse(drawn(NS.L["Open the Recipe tree with the Professions window"]), "tree.open has no control")
    c.done()
end)

test("recipe tree: docked hides with ProfessionsFrame and returns on its next show only when left open; floating stays", function()
    -- Review Focus 1. red under: a docked tree left on screen after the Professions window closed,
    -- a quiet hide written as "closed", or a floating tree hidden by the host
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    assertTrue(RT.IsShown() and RT.Placement() == "docked", "open docked")
    nextFrame(c)
    P.pf:Hide()
    assertFalse(RT.IsShown(), "hidden with the host")
    assertEqual(NS.GetSetting("tree.open"), true, "the quiet hide writes nothing")
    nextFrame(c)
    openHost(c, P)
    assertTrue(RT.IsShown(), "back with the host")
    assertEqual(RT.Placement(), "docked")
    RT.Float()
    nextFrame(c)
    P.pf:Hide()
    assertTrue(RT.IsShown(), "a floating tree stays")
    c.done()
end)

test("recipe tree: Escape (a plain hide) remembers closed", function()
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.Show()
    assertEqual(NS.RecipeTree.Placement(), "floating")
    NS.RecipeTree.Frame():Hide()
    assertEqual(NS.GetSetting("tree.open"), false)
    c.done()
end)

test("recipe tree: Escape while docked closes both and keeps it open for next time", function()
    -- red under: either order of Blizzard's CloseWindows / CloseSpecialWindows writing "closed"
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    nextFrame(c)
    P.pf:Hide()                 -- the host first: the follower's quiet hide
    RT.Frame():Hide()           -- then the tree's own, already hidden: a no-op
    assertEqual(NS.GetSetting("tree.open"), true, "host first")
    nextFrame(c)
    openHost(c, P)
    assertTrue(RT.IsShown(), "back")
    nextFrame(c)
    RT.Frame():Hide()           -- the tree first, in the same frame
    P.pf:Hide()
    assertEqual(NS.GetSetting("tree.open"), true, "tree first, same frame")
    nextFrame(c)
    openHost(c, P)
    assertTrue(RT.IsShown(), "shown docked on the next show")
    assertEqual(RT.Placement(), "docked")
    c.done()
end)

-- ── the title bar: drag to float, the dock mark, the lock mark ─────────────────────────────

-- Give the window a readable screen spot (the kit's frames answer no geometry).
local function at(f, left, top)
    rawset(f, "GetLeft", function() return left end)
    rawset(f, "GetTop", function() return top end)
end

test("recipe tree: dragging the docked title bar floats it where it was", function()
    local c, P = setup()
    local NS, m = c.NS, c.m
    local RT = NS.RecipeTree
    openHost(c, P)
    local f = RT.Frame()
    at(f, 1050, 700)
    f.titleBar:__fire("OnDragStart")
    assertEqual(NS.GetSetting("tree.dock"), false, "tree.dock off")
    assertEqual(RT.Placement(), "floating")
    local point, rel, relPoint, x, y = f:GetPoint(1)
    assertEqual(point .. ">" .. relPoint, "TOPLEFT>BOTTOMLEFT")
    assertTrue(rel == m.UIParent, "relative to UIParent")
    assertEqual(x, 1050)
    assertEqual(y, 700)
    assertEqual(rawget(f, "__moves"), 1, "and it moves on")
    c.done()
end)

test("recipe tree: the dock mark docks and undocks", function()
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    openHost(c, P)
    local dock = marks(RT).dock
    assertEqual(dock:GetArt(), "external-link")
    assertEqual(dock.__tip, L["Undock"])
    at(RT.Frame(), 1050, 700)
    dock:__fire("OnClick", "LeftButton")
    assertEqual(RT.Placement(), "floating")
    assertEqual(NS.GetSetting("tree.dock"), false)
    local _, _, _, x, y = RT.Frame():GetPoint(1)
    assertEqual(x .. "," .. y, "1050,700", "at its current screen spot")
    assertEqual(table.concat(dock.__crop, ","), "1,0,1,0", "turned 180 degrees")
    assertEqual(dock:GetArt(), "external-link")
    assertEqual(dock.__tip, L["Dock beside the Professions window"])
    dock:__fire("OnClick", "LeftButton")
    assertEqual(NS.GetSetting("tree.dock"), true)
    assertEqual(RT.Placement(), "docked")
    assertTrue(select(2, RT.Frame():GetPoint(1)) == P.pf, "anchored to the host")
    assertTrue(dock.__crop == nil, "the whole square again")
    assertEqual(dock.__tip, L["Undock"])
    c.done()
end)

test("recipe tree: docking with the Professions window closed stays where it floats and docks on the next show", function()
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RT = NS.RecipeTree
    NS.SetByPath("tree.dock", false)
    NS.db.profile.tree.point = { "TOPLEFT", "BOTTOMLEFT", 200, 600 }
    RT.Show()
    local dock = marks(RT).dock
    dock:__fire("OnClick", "LeftButton")
    assertEqual(NS.GetSetting("tree.dock"), true)
    local _, _, _, x, y = RT.Frame():GetPoint(1)
    assertEqual(x .. "," .. y, "200,600", "the point unchanged")
    assertEqual(RT.Placement(), "floating")
    assertEqual(dock.__tip, L["Docks beside the Professions window when it opens"])
    openHost(c, P)
    assertEqual(RT.Placement(), "docked")
    assertTrue(select(2, RT.Frame():GetPoint(1)) == P.pf, "docked on the host's show")
    c.done()
end)

test("recipe tree: the binding opens it floating while the Professions window is closed, writing no tree.dock; Professions opening then docks it", function()
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    local writes, restore = spyWrites(NS, "tree.dock")
    RT.__toggleButton:__fire("OnClick", "LeftButton")
    assertTrue(RT.IsShown(), "the binding opened it")
    assertEqual(RT.Placement(), "floating")
    assertEqual(RT.Frame():GetFrameStrata(), "HIGH")
    openHost(c, P)
    assertEqual(RT.Placement(), "docked", "the host's show docks it")
    assertTrue(RT.IsShown())
    assertEqual(#writes, 0, "tree.dock was never written")
    assertEqual(NS.GetSetting("tree.dock"), true)
    restore()
    c.done()
end)

test("recipe tree: lock mark present; locked blocks drag-to-float and moving", function()
    -- red under: no lock mark (TC-06 retired), or a locked window still dragged off or moved
    local c, P = setup()
    local NS = c.NS
    local RT = NS.RecipeTree
    openHost(c, P)
    local f = RT.Frame()
    local lock = marks(RT).lock
    assertTrue(lock ~= nil, "the lock mark")
    assertEqual(lock:GetArt(), "unlock")
    local writes, restore = spyWrites(NS, "tree.locked")
    lock:__fire("OnClick", "LeftButton")
    assertEqual(writes[1], true, "written through NS.SetByPath")
    assertEqual(NS.GetSetting("tree.locked"), true)
    assertEqual(lock:GetArt(), "lock", "the face flips")
    f.titleBar:__fire("OnDragStart")
    assertEqual(RT.Placement(), "docked", "a locked docked tree does not tear off")
    assertEqual(NS.GetSetting("tree.dock"), true)
    marks(RT).dock:__fire("OnClick", "LeftButton")
    assertEqual(RT.Placement(), "floating", "the dock mark still undocks")
    local before = { f:GetPoint(1) }
    assertFalse(f:IsMovable(), "a locked window is not movable")
    f.titleBar:__fire("OnDragStart")
    assertEqual(rawget(f, "__moves"), nil, "no move starts")
    assertEqual(select(4, f:GetPoint(1)), before[4], "the point unchanged")
    marks(RT).dock:__fire("OnClick", "LeftButton")
    assertEqual(RT.Placement(), "docked", "and still docks")
    lock:__fire("OnClick", "LeftButton")
    assertEqual(lock:GetArt(), "unlock")
    assertTrue(f:IsMovable())
    f.titleBar:__fire("OnDragStart")
    assertEqual(RT.Placement(), "floating", "unlocked: the drag floats it")
    assertEqual(rawget(f, "__moves"), 1, "and moves it")
    restore()
    c.done()
end)

-- ── the selection ───────────────────────────────────────────────────────────────────────────

test("recipe tree: sends RECIPE_SELECTED on both callback shapes and follows it", function()
    -- red under: one callback shape read as the other
    local c, P = setup()
    local NS, m = c.NS, c.m
    openHost(c, P)
    P.select(I.dagger)
    assertEqual(c.got.RECIPE_SELECTED[1][1], I.dagger, "(owner, recipeInfo)")
    assertEqual(NS.RecipeTree.View():Root().recipeID, I.dagger, "the tree shows it")
    local cb
    for _, r in ipairs(m.__registrations()) do
        if r.kind == "callback" and r.event == Env.SELECTED then cb = r end
    end
    assertTrue(cb ~= nil, "one callback on the list's selection event")
    NS.RecipeTree.OnRecipeSelected({ recipeID = I.potion }, {})
    assertEqual(NS.RecipeTree.View():Root().recipeID, I.potion, "(recipeInfo, list)")
    assertEqual(c.got.RECIPE_SELECTED[2][1], I.potion)
    c.done()
end)

test("recipe tree: follows RECIPE_SELECTED; ShowItem pins it until ShowRecipe", function()
    local c, P = setup()
    local RT = c.NS.RecipeTree
    RT.Show()
    P.select(I.dagger)
    assertEqual(RT.Current(), I.dagger, "floating, it follows too")
    RT.ShowItem(I.herb)
    P.select(I.potion)
    assertEqual(RT.View():Root().itemID, I.herb, "pinned on the item")
    assertFalse(RT.IsFollowing())
    RT.ShowRecipe(I.dagger)
    P.select(I.potion)
    assertEqual(RT.Current(), I.potion, "following again")
    c.done()
end)

test("recipe tree: re-anchors past a side tab on every host show", function()
    -- red under: the edge read once, at build
    local c, P = setup()
    local RT = c.NS.RecipeTree
    openHost(c, P)
    assertEqual(RT.Offset(), 0, "no tab: flush")
    nextFrame(c)
    P.pf:Hide()
    local tab = P.tab(32)
    openHost(c, P)
    assertEqual(RT.Offset(), 32, "past a 32 px tab")
    tab:Hide()
    nextFrame(c)
    P.pf:Hide()
    openHost(c, P)
    assertEqual(RT.Offset(), 0, "a hidden tab takes no room")
    c.done()
end)

test("recipe tree: the host's show refreshes the tree, and a re-fired selection keeps its folds", function()
    -- red under: stale have/need after the Professions window reopens, or folds reset on every re-fire
    local c, P = setup()
    local NS = c.NS
    c.learn(I.smelt)
    openHost(c, P)
    P.select(I.dagger)
    local view = NS.RecipeTree.View()
    assertFalse(Env.rowFor(view, I.herb).node.satisfied, "no herb yet")
    local bar = Env.rowFor(view, I.bar).node.key
    view:Toggle(bar)
    local folded = view:IsExpanded(bar)
    P.select(I.dagger)
    assertEqual(view:IsExpanded(bar), folded, "the same recipe again keeps the fold")
    nextFrame(c)
    P.pf:Hide()
    c.bags[I.herb] = 5
    c.bump()
    nextFrame(c)
    openHost(c, P)
    assertTrue(Env.rowFor(view, I.herb).node.satisfied, "reopened: the herb is counted")
    c.done()
end)

test("recipe tree: stood down, the window hides, writes nothing and the selection callback goes", function()
    -- red under: an EventRegistry callback left registered on a disabled addon
    local c, P = setup()
    local NS, m = c.NS, c.m
    openHost(c, P)
    P.select(I.dagger)
    NS.SetByPath("enabled", false)
    assertFalse(NS.RecipeTree.IsShown(), "the window down")
    assertEqual(NS.GetSetting("tree.open"), true, "the stand-down hide writes nothing")
    for _, r in ipairs(m.__registrations()) do
        assertFalse(r.kind == "callback" and r.event == Env.SELECTED, "the callback is unregistered")
    end
    P.select(I.potion)
    assertEqual(#c.got.RECIPE_SELECTED, 1, "nothing sent while stood down")
    NS.SetByPath("enabled", true)
    assertTrue(NS.RecipeTree.IsShown(), "back docked on stand-up")
    P.select(I.potion)
    assertEqual(#c.got.RECIPE_SELECTED, 2, "back on stand-up")
    c.done()
end)

-- ── the v0.1.0 window's openers ─────────────────────────────────────────────────────────────

test("recipe tree: show, hide and toggle", function()
    local NS = T.enableAddon()
    local RT = NS.RecipeTree
    assertTrue(RT.Show())
    assertTrue(RT.IsShown())
    RT.Hide()
    assertFalse(RT.IsShown())
    assertTrue(RT.Toggle(), "toggle shows")
    assertFalse(RT.Toggle(), "toggle hides")
end)

test("recipe tree: the body says what to do outside test mode", function()
    local NS = T.enableAddon()
    NS.RecipeTree.Show()
    assertEqual(NS.RecipeTree.Frame().body:GetText(),
        NS.L["Select a recipe in the Professions window to see its mats."])
end)

test("recipe tree: `/tc tree <id>` opens the window on that item", function()
    local NS = T.enableAddon()
    NS.Slash:OnSlash("tree 2589")
    assertTrue(NS.RecipeTree.IsShown())
    assertEqual(NS.RecipeTree.ShownItem(), 2589)
end)

test("recipe tree: refused while disabled, with the disabled line", function()
    local NS, _, m = T.enableAddon()
    NS.SetByPath("enabled", false)
    local before = #m.__printed()
    assertFalse(NS.RecipeTree.Show())
    assertFalse(NS.RecipeTree.IsShown())
    assertTrue(#m.__printed() > before, "a refusal line was printed")
end)

test("recipe tree: the floating drop point is saved and read back", function()
    local c = setup()
    local NS = c.NS
    NS.RecipeTree.Show()
    local f = NS.RecipeTree.Frame()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", c.m.UIParent, "TOPLEFT", 40, -50)
    f.titleBar:__fire("OnDragStop")
    local p = NS.db.profile.tree.point
    assertEqual(p[1], "TOPLEFT")
    assertEqual(p[3], 40)
    NS.RecipeTree.ApplySettings()
    assertEqual(select(4, f:GetPoint(1)), 40, "read back")
    c.done()
end)

test("recipe tree: floating, HIGH strata from the layers table, closed by Escape", function()
    -- red under: the window at MEDIUM, under other windows the player has open (frame-layering-§1 T4)
    local NS, _, m = T.enableAddon()
    NS.RecipeTree.Show()
    local f = NS.RecipeTree.Frame()
    assertEqual(f:GetFrameStrata(), NS.Constants.LAYERS.STRATA.WINDOW)
    assertEqual(f:GetFrameStrata(), "HIGH")
    local found = false
    for _, name in ipairs(m.UISpecialFrames) do if name == NS.Constants.RECIPE_TREE.NAME then found = true end end
    assertTrue(found, "in UISpecialFrames")
end)

test("recipe tree: `/tc tree <link>` opens on the linked item; a word it cannot read prints the usage", function()
    -- red under: a shift-clicked link cleared without a word, or a bare `/tc tree` wiping the root
    local NS, _, m = T.enableAddon()
    NS.Slash:OnSlash("tree |cffffffff|Hitem:2589::::::::|h[Linen Cloth]|h|r")
    assertEqual(NS.RecipeTree.ShownItem(), 2589, "the link's item")
    local before = #m.__printed()
    NS.Slash:OnSlash("tree linen")
    assertTrue(#m.__printed() > before, "a usage line")
    assertEqual(NS.RecipeTree.ShownItem(), 2589, "the window keeps its item")
    NS.RecipeTree.Hide()
    NS.Slash:OnSlash("tree")
    assertTrue(NS.RecipeTree.IsShown(), "a bare `/tc tree` shows the window")
    assertEqual(NS.RecipeTree.ShownItem(), 2589, "on what it had")
end)

test("recipe tree: Compat.FrameStrata reads a frame's strata, MEDIUM when it cannot", function()
    -- red under: a raise or a stray value set as the docked window's strata
    local c, P = setup()
    local Compat = c.NS.Compat
    P.pf:SetFrameStrata("DIALOG")
    assertEqual(Compat.FrameStrata(P.pf), "DIALOG")
    assertEqual(Compat.FrameStrata(nil), "MEDIUM", "no frame")
    assertEqual(Compat.FrameStrata({ GetFrameStrata = function() error("forbidden") end }), "MEDIUM", "a raise")
    assertEqual(Compat.FrameStrata({ GetFrameStrata = function() return "NOPE" end }), "MEDIUM", "not a strata")
    assertEqual(Compat.FrameStrata({ GetFrameStrata = function() return T.secret("HIGH") end }), "MEDIUM", "secret")
    c.done()
end)
