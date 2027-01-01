-- tests/test_window_scale.lua — the Recipe tree's, the shopping list's and the tracker's own scale
-- (the 2026-12-30 settings review, D-1): `tree.scale`, `shop.scale` and `tracker.scale`, each 0.5 to 2
-- and 1 by default. A frame's points and box are in its own scaled units, and a saved drop is in the
-- screen's (NS.TreeChrome.ScreenPoint, PlaceAt), so a window keeps the place its player gave it while
-- its size changes. The fixture is tests/tree_env.lua's; every id is invented (990000+).
local T = _G.TC_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue
local Core = dofile("tests/datacore_env.lua")
local Env = dofile("tests/tree_env.lua")
local I = Core.IDS

local function at(f)
    local p, _, rp, x, y = f:GetPoint(1)
    return table.concat({ p, rp, x, y }, ",")
end

local function box(f, left, top)
    rawset(f, "GetLeft", function() return left end)
    rawset(f, "GetTop", function() return top end)
end

-- The three windows on screen, the tree floating: { path, frame } each.
local function windows(c)
    local NS = c.NS
    NS.SetByPath("tree.dock", false)
    NS.RecipeTree.Show()
    NS.ShoppingWindow.Show({})
    NS.Tracker:Add(I.dagger, 1)
    return {
        { path = "tree.scale", frame = NS.RecipeTree.Frame() },
        { path = "shop.scale", frame = NS.ShoppingWindow.Frame() },
        { path = "tracker.scale", frame = NS.Tracker.Frame() },
    }
end

test("window scale: three settings, 0.5 to 2 in steps of 0.05, 1 by default, each beside its window's rows", function()
    -- red under: a window whose size no setting reaches (options-ui-§25), or a default that changes one
    local c = Env.setup(T, { scale = true })
    local NS, L = c.NS, c.NS.L
    local want = { ["tree.scale"] = { "tree", L["Window"] }, ["shop.scale"] = { "shop", L["Shopping list"] },
        ["tracker.scale"] = { "shop", L["Tracker"] } }
    for path, where in pairs(want) do
        local row = NS.FindSchemaRow(path)
        assertTrue(row ~= nil, path .. " is a schema row")
        assertEqual(table.concat({ row.min, row.max, row.step, row.default }, ","), "0.5,2,0.05,1", path)
        assertEqual(row.page, where[1], path .. "'s page")
        assertEqual(row.subgroup, where[2], path .. "'s section")
        assertTrue(not NS.SetByPath(path, 3), path .. " refuses a value past its range")
    end
    for _, w in ipairs(windows(c)) do assertEqual(w.frame:GetScale(), 1, w.path .. ": drawn as before") end
    c.done()
end)

test("window scale: a change reaches the open window at once and keeps the place it was dropped at", function()
    -- red under: a scale read only when the window is built, or a drop point read in the frame's own
    -- units (at 200% the window would jump to twice the distance)
    local c = Env.setup(T, { scale = true })
    local NS = c.NS
    local drop = { "TOPLEFT", "BOTTOMLEFT", 300, 500 }
    NS.db.char.shopPoint, NS.db.char.trackerPoint = drop, drop
    NS.db.profile.tree.point = drop
    for _, w in ipairs(windows(c)) do
        assertEqual(at(w.frame), "TOPLEFT,BOTTOMLEFT,300,500", w.path .. ": placed as before at 1")
        NS.SetByPath(w.path, 2)
        assertEqual(w.frame:GetScale(), 2, w.path .. ": the open window scales")
        assertEqual(at(w.frame), "TOPLEFT,BOTTOMLEFT,150,250", w.path .. ": the same spot on the screen")
    end
    assertEqual(table.concat(drop, ","), "TOPLEFT,BOTTOMLEFT,300,500", "the saved points are not written")
    c.done()
end)

test("window scale: a drop of a scaled window saves the screen's units", function()
    -- red under: ScreenPoint saving the frame's own units, so the next open lands somewhere else
    local c = Env.setup(T, { scale = true })
    local NS = c.NS
    local list = windows(c)
    for _, w in ipairs(list) do NS.SetByPath(w.path, 2) end
    for _, w in ipairs(list) do
        w.frame:ClearAllPoints()
        w.frame:SetPoint("TOPLEFT", c.m.UIParent, "BOTTOMLEFT", 100, 200)
        w.frame.titleBar:__fire("OnDragStop")
    end
    for _, pt in ipairs({ NS.db.profile.tree.point, NS.db.char.shopPoint, NS.db.char.trackerPoint }) do
        assertEqual(table.concat(pt, ","), "TOPLEFT,BOTTOMLEFT,200,400", "twice the frame's units")
    end
    -- a window anchored to another frame is saved from its box, in its own units too
    local shop = NS.ShoppingWindow.Frame()
    shop:ClearAllPoints()
    shop:SetPoint("TOPLEFT", c.m.CreateFrame("Frame", nil, c.m.UIParent), "TOPRIGHT", 4, 0)
    box(shop, 50, 60)
    shop.titleBar:__fire("OnDragStop")
    assertEqual(table.concat(NS.db.char.shopPoint, ","), "TOPLEFT,BOTTOMLEFT,100,120", "from its box")
    c.done()
end)

test("window scale: folding the scaled tree's details keeps its corner where it stands", function()
    -- red under: the fold's re-anchor (keepTopLeft) storing the frame's own units
    local c = Env.setup(T, { scale = true })
    local NS = c.NS
    windows(c)
    NS.SetByPath("tree.scale", 0.5)
    local f = NS.RecipeTree.Frame()
    box(f, 400, 900)
    NS.RecipeTree.Fold(true)
    assertEqual(table.concat(NS.db.profile.tree.point, ","), "TOPLEFT,BOTTOMLEFT,200,450", "the screen's units")
    assertEqual(at(f), "TOPLEFT,BOTTOMLEFT,400,900", "the same corner in the frame's own")
    c.done()
end)

test("window scale: a scaled window folded to its title bar stands by the top it had expanded", function()
    -- red under: the expanded height left out of the scale (the title bar would land off the top edge)
    local c = Env.setup(T, { scale = true })
    local NS = c.NS
    local WIN = NS.Constants.RECIPE_TREE
    NS.db.profile.tree.point = { "CENTER", "CENTER", 10, 20 }
    windows(c)
    NS.SetByPath("tree.scale", 2)
    NS.SetByPath("tree.minimized", true)
    assertEqual(at(NS.RecipeTree.Frame()), "TOP,CENTER,5," .. (20 + WIN.FLOAT_H) / 2,
        "half of twice the height over the center, in the frame's own units")
    c.done()
end)

test("window scale: the docked tree keeps its gap from the Professions window at any scale", function()
    -- red under: the dock offset left in the frame's own units, so a large tree drifts off the host
    local c, P = Env.setup(T, { scale = true })
    local NS = c.NS
    P.pf:Show()
    c.m.__fireTimers()
    local f = NS.RecipeTree.Frame()
    assertEqual(NS.RecipeTree.Placement(), "docked")
    local _, _, _, x = f:GetPoint(1)
    NS.SetByPath("tree.scale", 2)
    local _, rel, _, scaled = f:GetPoint(1)
    assertTrue(rel == P.pf, "still on the host")
    assertEqual(scaled, x / 2, "the same gap on the screen")
    c.done()
end)

test("window scale: a profile switch brings each window to the new profile's scale", function()
    -- red under: a scale that stays from the old profile until the next write
    local c = Env.setup(T, { scale = true })
    local NS = c.NS
    local list = windows(c)
    for _, w in ipairs(list) do NS.SetByPath(w.path, 1.5) end
    NS.db:SetProfile("Other")
    for _, w in ipairs(list) do assertEqual(w.frame:GetScale(), 1, w.path .. ": the other profile's default") end
    NS.db:SetProfile("Default")
    for _, w in ipairs(list) do assertEqual(w.frame:GetScale(), 1.5, w.path .. ": and back") end
    c.done()
end)
