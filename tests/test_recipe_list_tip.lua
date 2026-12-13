-- tests/test_recipe_list_tip.lua — the recipe row's tooltip (modules/RecipeList.lua, THE ROW'S
-- TOOLTIP): its hover poll (no frame of ours takes the row's mouse), its title and reagent lines, the mini skill bar, the
-- one width, the profit lines, the bank and alts prefixes and its placement beside the Professions
-- window. The fake Professions window is tests/recipelist_env.lua's.
local T = _G.TC_TEST
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse
local Core = dofile("tests/datacore_env.lua")
local E = dofile("tests/recipelist_env.lua")
local I = Core.IDS
local setup = E.setup
local difficulty, BANDS, prices, holdings = E.difficulty, E.BANDS, E.prices, E.holdings

-- The pointer on the row (or off it), one poll tick each step (TC-37): nothing hooks the row.
local hover = E.hover

test("recipe list: the row tooltip opens however often the client re-sets the row's scripts, and nothing hooks the row", function()
    -- red under: a hook on the row's own OnEnter (2026-12-13 TC-35, the owner: the tooltip showed on
    -- some rows and not others): the client sets a reused row's scripts again on each init, and the
    -- re-hook cap left a row nine inits unhovered with no hook for the session
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb], c.bags[I.vial] = 5, 3, 0
    local row, data = P.make(I.potion)
    row.Label:SetText("Fixture Potion")
    P.init(row, data)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, shown = Tip.ShowLines, 0
    Tip.ShowLines = function() shown = shown + 1 end
    rawset(c.m.GameTooltip, "GetOwner", function() return row end)   -- ours, as ShowLines leaves it
    local client
    for _ = 1, 50 do   -- the client's initializer on each reuse, no hover between
        client = function() end
        row:SetScript("OnEnter", client)
        P.init(row, data)
    end
    assertTrue(row:GetScript("OnEnter") == client, "the row's own OnEnter is the client's, unhooked")
    hover(c, row, "OnEnter")
    assertEqual(shown, 1, "the tooltip after fifty re-inits, built once")
    P.tick()
    assertEqual(shown, 1, "the pointer resting: not built again")
    -- another addon hooking the row stacks nothing of ours
    row:HookScript("OnEnter", function() end)
    P.init(row, data)
    shown = 0
    hover(c, row, "OnEnter")
    assertEqual(shown, 1, "still once per hover")
    local probed = false
    for _, line in ipairs(NS.Probe.Lines()) do probed = probed or line:find(NS.L["Recipe row hover poll"], 1, true) ~= nil end
    assertTrue(probed, "/tc probe reports the hover poll")
    rawset(c.m.GameTooltip, "GetOwner", nil)
    Tip.ShowLines = real
    c.fake.restore()
end)

test("recipe list: the client's own OnEnter taking GameTooltip from the row gets the row tooltip back on the next tick", function()
    -- red under: a poll that shows the tooltip once, when the client's row OnEnter or its SkillUps
    -- mark opens its own GameTooltip after ours (TC-37, as TC-35's next-frame check did)
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb], c.bags[I.vial] = 5, 3, 0
    local row = P.row(I.potion)
    row.Label:SetText("Fixture Potion")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, shown = Tip.ShowLines, 0
    Tip.ShowLines = function() shown = shown + 1 end
    local tip = c.m.GameTooltip
    local owner = row
    rawset(tip, "GetOwner", function() return owner end)
    hover(c, row, "OnEnter")
    P.tick()
    P.tick()
    assertEqual(shown, 1, "ours still owns it: not shown again")
    owner = UIParent   -- the client's OnEnter took the tooltip after ours
    P.tick()
    assertEqual(shown, 2, "shown again on the next tick")
    owner = row
    P.tick()
    assertEqual(shown, 2, "ours again: left alone")
    assertEqual(select(2, NS.RecipeList.HoverState()), I.potion, "the poll knows the hovered recipe")
    rawset(tip, "GetOwner", nil)
    Tip.ShowLines = real
    c.fake.restore()
end)

test("recipe list: a menu or window over the row holds the mouse focus: no row tooltip, nothing taken from it", function()
    -- red under: a poll on the rect alone (TC-37 review): row:IsMouseOver() answers true under the
    -- filter menu or a window laid over the list, and every tick took GameTooltip from that frame
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local mark = c.m.CreateFrame("Frame", nil, row)   -- the client's SkillUps mark, a child of the row
    local menu = c.m.CreateFrame("Frame")              -- a menu over the list, not the row's
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, shown, hidden = Tip.ShowLines, Tip.HideFor, 0, 0
    Tip.ShowLines = function() shown = shown + 1 end
    Tip.HideFor = function() hidden = hidden + 1 end
    rawset(c.m.GameTooltip, "GetOwner", function() return row end)   -- ours, as ShowLines leaves it
    local realFoci, focus = rawget(_G, "GetMouseFoci"), menu
    rawset(_G, "GetMouseFoci", function() return { focus } end)
    P.pointer = row
    P.tick()
    P.tick()
    assertEqual(shown, 0, "the menu holds the focus: no row tooltip")
    assertEqual(select(2, NS.RecipeList.HoverState()), nil, "nothing hovered")
    focus = mark
    P.tick()
    assertEqual(shown, 1, "the row's own child holds it: the row's tooltip")
    focus = row
    P.tick()
    assertEqual(shown, 1, "the row itself: the same hover, not built again")
    focus = menu
    P.tick()
    assertEqual(hidden, 1, "a menu opening over the row: the row left")
    rawset(_G, "GetMouseFoci", function() error("no focus read") end)
    P.tick()
    assertEqual(shown, 2, "no focus read: the rect alone")
    rawset(_G, "GetMouseFoci", realFoci)
    rawset(c.m.GameTooltip, "GetOwner", nil)
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

test("recipe list: hovering anywhere on a recipe row shows `<recipe> (<pip>)` and a check or cross, the name and held/needed per reagent", function()
    -- red under: a tooltip on the pip alone (round 4, the owner: "anywhere on the recipe name row"),
    -- commentary lines, a header that is not the recipe's name, a reagent line with no mark or count
    -- or in another color than the tree's Have column, a field written onto the Blizzard row, or a
    -- tooltip on a row with no pip
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RL = NS.RecipeList
    c.bags[I.bar], c.bags[I.herb], c.bags[I.vial] = 5, 3, 0
    local dagger, potion = P.row(I.dagger), P.row(I.potion)
    potion.Label:SetText("Fixture Potion")
    dagger.Label:SetText("Fixture Dagger")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, seen, hidden = Tip.ShowLines, Tip.HideFor, nil, 0
    Tip.ShowLines = function(el, title, lines, kind) seen = { el = el, title = title, lines = lines, kind = kind } end
    Tip.HideFor = function() hidden = hidden + 1 end
    hover(c, potion, "OnEnter")
    assertTrue(seen ~= nil and seen.el == potion, "the hover shows it")
    assertEqual(seen.title, L["%s (%s)"]:format("Fixture Potion", "1/2"), "titled with the recipe and its pip")
    assertEqual(seen.kind, "body", "beside the Professions window")
    local facts = NS.RecipeFacts:Get(I.potion)
    assertEqual(#seen.lines, #facts.reagents + 2, "the header's gap, a line per reagent, then the vendor profit")
    assertEqual(seen.lines[1], " ", "the header's gap (round 5c)")
    local colors = {}
    for i, slot in ipairs(facts.reagents) do
        local line, have = seen.lines[i + 1], NS.Counts:Have(slot.item)
        local ok = have >= slot.count
        assertEqual(line.right, L["%d/%d"]:format(have, slot.count), "reagent " .. i .. ": held/needed")
        assertEqual(line.rightToken, ok and "tc.pipFull" or "tc.pipPartial", "reagent " .. i .. ": the Have color")
        assertTrue(line.left:find(ok and "ReadyCheck%-Ready" or "ReadyCheck%-NotReady") ~= nil, "reagent " .. i .. ": its mark")
        colors[#colors + 1] = line.rightToken
    end
    local joined = table.concat(colors, ",")
    assertTrue(joined:find("tc.pipFull", 1, true) and joined:find("tc.pipPartial", 1, true), "one reagent held, one short")
    hover(c, potion, "OnLeave")
    assertEqual(hidden, 1, "the leave hides it")
    seen = nil
    hover(c, dagger, "OnEnter")
    assertEqual(seen.title, L["%s (%s)"]:format("Fixture Dagger", "×2"), "a craftable recipe: its count")
    local enchant = P.row(I.enchant)
    seen = nil
    hover(c, enchant, "OnEnter")
    assertTrue(seen ~= nil and seen.title:find("0/", 1, true) ~= nil, "nothing held: the tooltip still shows, 0/N (round 5b)")
    assertEqual((RL.PipTip({ state = "none", total = 0 }, nil, "X")), "X", "no reagents: the name alone")
    local title = RL.PipTip({ state = "sub", now = 0, extra = 3, satisfied = 0, total = 2 }, I.dagger, "X")
    assertEqual(title, L["%s (%s)"]:format("X", "+3"), "sub")
    NS.SetByPath("enabled", false)
    seen = nil
    hover(c, potion, "OnEnter")
    assertEqual(seen, nil, "nothing while stood down")
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

test("recipe list: clicks reach the row: no frame of ours over the row takes the mouse, and no row script is ours", function()
    -- red under: TC-35's cover (2026-12-13 TC-37, the owner: a click on a recipe row no longer
    -- selected it): a frame of ours over the row with its mouse on, even with clicks turned off and
    -- the motion passed on, held the mouse focus on WoW Forever and the click was lost
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row, data = P.make(I.dagger)
    local client = function() end
    row:SetScript("OnEnter", client)
    row:SetScript("OnClick", client)
    local create, made = c.m.CreateFrame, {}   -- the frames the decoration makes
    c.m.CreateFrame = function(...)
        local f = create(...)
        made[#made + 1] = f
        rawset(f, "EnableMouse", function(self, v) rawset(self, "__mouse", v) end)
        rawset(f, "SetMouseMotionEnabled", function(self, v) rawset(self, "__motion", v) end)
        rawset(f, "SetMouseClickEnabled", function(self, v) rawset(self, "__click", v) end)
        rawset(f, "SetPropagateMouseMotion", function(self, v) rawset(self, "__propagate", v) end)
        return f
    end
    P.init(row, data)
    c.m.CreateFrame = create
    local d = NS.RecipeList.Deco(row)
    assertTrue(d ~= nil and d.holder:IsShown(), "the row is decorated")
    assertTrue(#made > 0, "the decoration made frames of ours")
    assertEqual(d.cover, nil, "no cover")
    for i, f in ipairs(made) do
        assertTrue(rawget(f, "__mouse") ~= true, "frame " .. i .. " of ours over the row: no mouse")
        assertTrue(rawget(f, "__motion") ~= true, "frame " .. i .. " of ours over the row: no mouse motion")
        assertEqual(rawget(f, "__propagate"), nil, "frame " .. i .. " of ours over the row: no motion passed on")
        assertEqual(f:GetScript("OnEnter"), nil, "frame " .. i .. " of ours over the row: no OnEnter")
        assertEqual(f:GetScript("OnMouseDown"), nil, "frame " .. i .. " of ours over the row: no OnMouseDown")
    end
    assertTrue(row:GetScript("OnClick") == client and row:GetScript("OnEnter") == client, "the row's scripts are the client's")
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, seen, hidden = Tip.ShowLines, Tip.HideFor, nil, 0
    Tip.ShowLines = function(el, title) seen = { el = el, title = title } end
    Tip.HideFor = function() hidden = hidden + 1 end
    hover(c, row, "OnEnter")
    assertTrue(seen ~= nil and seen.el == row, "the row's tooltip, for the row, from any point on it")
    hover(c, row, "OnLeave")
    assertEqual(hidden, 1, "hidden on leave")
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

-- The client's SkillUps mark on a row (Blizzard_ProfessionsRecipeList.xml:140): a Button child that
-- records its mouse flags; `split` false gives it EnableMouse alone (an older client).
local function skillUps(c, row, split)
    local su = c.m.CreateFrame("Button", nil, row)
    local st = { motion = true, click = true, calls = 0 }
    rawset(su, "EnableMouse", function(_, v) st.motion, st.click, st.calls = v, v, st.calls + 1 end)
    rawset(su, "IsMouseEnabled", function() return st.motion or st.click end)
    if split ~= false then
        rawset(su, "SetMouseMotionEnabled", function(_, v) st.motion, st.calls = v, st.calls + 1 end)
        rawset(su, "SetMouseClickEnabled", function(_, v) st.click = v end)
        rawset(su, "IsMouseMotionEnabled", function() return st.motion end)
        rawset(su, "IsMouseClickEnabled", function() return st.click end)
    else
        rawset(su, "SetMouseMotionEnabled", false)   -- hides the kit frame's own method
        rawset(su, "SetMouseClickEnabled", false)   -- hides the kit frame's own method
    end
    row.SkillUps = su
    return su, st
end

test("recipe list: the client's SkillUps mark takes no mouse on a decorated row, again on each re-init, and gets it back bare and on the stand-down", function()
    -- red under: the mark keeping its mouse (2026-12-13 TC-38, the owner: hovering the X/Y prefix
    -- showed the client's "High chance of gaining skill" tooltip, not TradeCraft's, and the click
    -- there went to the mark, not the row)
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row, data = P.make(I.dagger)
    local su, st = skillUps(c, row)
    P.init(row, data)
    assertTrue(st.motion == false and st.click == false, "decorated: the mark's motion and clicks off")
    assertTrue(su:GetScript("OnEnter") == nil and rawget(row, "__tc") == nil, "a flag only: no script, no field")
    st.motion, st.click = true, true   -- the client's own init on a reused row turning it on again
    P.init(row, data)
    assertTrue(st.motion == false and st.click == false, "re-init: off again")
    -- the prefix hover: the pointer falls through to the row, which holds the focus
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, seen = Tip.ShowLines, Tip.HideFor, nil
    Tip.ShowLines = function(el) seen = el end
    Tip.HideFor = function() end
    local realFoci = rawget(_G, "GetMouseFoci")
    rawset(_G, "GetMouseFoci", function() return { row } end)
    hover(c, row, "OnEnter")
    assertTrue(seen == row, "the prefix: the row's tooltip, TradeCraft's")
    rawset(_G, "GetMouseFoci", realFoci)
    hover(c, row, "OnLeave")
    -- the row going bare (pips and the filter off): the client's mouse back
    NS.SetByPath("list.pips", false)
    NS.RecipeList:Repaint()
    assertTrue(st.motion == true and st.click == true, "bare: the mark's own mouse back")
    NS.SetByPath("list.pips", true)
    NS.RecipeList:Repaint()
    assertTrue(st.motion == false and st.click == false, "decorated again: off")
    -- the stand-down gives it back, the stand-up takes it again
    NS.SetByPath("enabled", false)
    assertTrue(st.motion == true and st.click == true, "stood down: the mark's own mouse back")
    st.calls = 0
    P.init(row, data)
    assertEqual(st.calls, 0, "stood down: a re-init leaves the mark alone")
    NS.SetByPath("enabled", true)
    P.init(row, data)
    assertTrue(st.motion == false and st.click == false, "stood up: off again")
    -- RestoreNames gives it back too
    NS.RecipeList.RestoreNames()
    assertTrue(st.motion == true and st.click == true, "RestoreNames: back")
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

test("recipe list: a mark with EnableMouse alone, a mark whose mouse was off, and a row with no mark", function()
    -- red under: a call the client lacks, a mark the client left mouse-less turned on by the
    -- give-back, or an error on a row with no SkillUps child (TC-38)
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row, data = P.make(I.dagger)
    local _, st = skillUps(c, row, false)
    P.init(row, data)
    assertTrue(st.motion == false and st.click == false, "EnableMouse alone: off")
    local off, offData = P.make(I.potion)
    local _, st2 = skillUps(c, off)
    st2.motion, st2.click = false, false   -- the client left it without mouse
    P.init(off, offData)
    local bare, bareData = P.make(I.enchant)
    P.init(bare, bareData)
    assertTrue(NS.RecipeList.Deco(bare).holder:IsShown(), "no mark: decorated all the same")
    NS.SetByPath("enabled", false)
    assertTrue(st.motion == true and st.click == true, "EnableMouse alone: back on the stand-down")
    assertTrue(st2.motion == false and st2.click == false, "a mark the client left off stays off")
    c.fake.restore()
end)

test("recipe list: the hover poll follows the pointer from row to row and runs only while the list shows and the addon stands up", function()
    -- red under: a poll that keeps the old row's tooltip on a new row, misses the leave, runs while
    -- the Professions list is hidden or the addon stood down (a per-frame cost nobody sees), or
    -- shows a tooltip for a header row (TC-37)
    local c, P = setup()
    local NS = c.NS
    local RL = NS.RecipeList
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local dagger, potion = P.row(I.dagger), P.row(I.potion)
    local header = P.row(nil)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, hide, seen, hidden = Tip.ShowLines, Tip.HideFor, {}, 0
    Tip.ShowLines = function(el) seen[#seen + 1] = el end
    Tip.HideFor = function() hidden = hidden + 1 end
    assertTrue((RL.HoverState()), "armed while the list shows")
    P.elapsed = NS.Constants.RECIPE_LIST.HOVER_POLL / 2
    P.pointer = dagger
    P.tick()
    assertEqual(#seen, 0, "throttled: half a step does nothing")
    P.tick()
    assertTrue(#seen == 1 and seen[1] == dagger, "a full step: the dagger's tooltip")
    P.elapsed = nil
    P.pointer = potion
    P.tick()
    assertTrue(#seen == 2 and seen[2] == potion, "onto the potion: its tooltip")
    assertEqual(hidden, 1, "the dagger's left")
    P.pointer = header
    P.tick()
    assertEqual(#seen, 2, "a header row: nothing of ours")
    assertEqual(hidden, 2, "the potion's left")
    assertEqual(select(2, RL.HoverState()), nil, "nothing hovered")
    -- the list hides: the poll stops, with the hovered row let go
    P.pointer = dagger
    P.tick()
    assertEqual(#seen, 3)
    P.list:Hide()
    P.tick()
    assertFalse((RL.HoverState()), "the list hid: the poll stopped")
    assertEqual(hidden, 3, "the hovered row let go")
    assertFalse(P.tick(), "nothing of ours polls while the list is hidden")
    P.list:Show()
    P.list:__fire("OnShow")
    assertTrue((RL.HoverState()), "the list shows again: armed")
    -- the stand-down stops it, the stand-up arms it again
    NS.SetByPath("enabled", false)
    assertFalse((RL.HoverState()), "stood down: stopped")
    assertFalse(P.tick(), "nothing of ours polls while stood down")
    assertEqual(#seen, 3, "no tooltip while stood down")
    P.list:__fire("OnShow")
    assertFalse((RL.HoverState()), "the list showing while stood down arms nothing")
    NS.SetByPath("enabled", true)
    assertTrue((RL.HoverState()), "stood up: armed")
    Tip.ShowLines, Tip.HideFor = real, hide
    c.fake.restore()
end)

test("recipe list: the row tooltip carries a mini skill bar under the reagents, none without thresholds", function()
    -- red under: no skill bar in the tooltip (round 5b, the owner: "add a mini version of this"), a bar
    -- left over another tooltip after the leave, or room reserved with nothing in it
    local c, P = setup()
    local NS = c.NS
    local RL, LIST = NS.RecipeList, NS.Constants.RECIPE_LIST
    local diff = difficulty(c, BANDS, 233)
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = { lines = lines } end
    local create, scale = NS.TreeCardBar.Create, nil
    NS.TreeCardBar.Create = function(...)
        local b = create(...)
        rawset(b, "SetScale", function(_, v) scale = v end)
        return b
    end
    hover(c, row, "OnEnter")
    NS.TreeCardBar.Create = create
    local bar = RL.TipBar()
    local reagents = #NS.RecipeFacts:Get(I.dagger).reagents
    assertTrue(bar ~= nil and bar:IsShown(), "the bar shows")
    assertTrue(bar:GetParent() == c.m.GameTooltip, "inside the tooltip")
    assertEqual(bar.model and bar.model.skill, 233, "the recipe's bar at the player's skill")
    assertEqual(#seen.lines, reagents + LIST.TIP_BAR_LINES + 2, "the gap, room reserved under the reagents, the vendor profit after")
    assertEqual(seen.lines[reagents + 2], " ", "blank lines")
    assertEqual(scale, LIST.TIP_BAR_SCALE, "a mini version")
    hover(c, row, "OnLeave")
    assertFalse(bar:IsShown(), "gone with the tooltip")
    diff.th = nil
    hover(c, row, "OnEnter")
    assertFalse(bar:IsShown(), "no thresholds: no bar")
    assertEqual(#seen.lines, reagents + 2, "and no room for one: the vendor profit right after")
    Tip.ShowLines = real
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the row tooltip opens left of the Professions window, the docked tree in its group", function()
    -- red under: the tooltip opening right, over the docked Recipe tree (round 5b, the owner)
    local c, P = setup()
    local NS = c.NS
    c.bags[I.bar], c.bags[I.herb] = 5, 3
    local row = P.row(I.dagger)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, _, kind, opts) seen = { kind = kind, opts = opts } end
    hover(c, row, "OnEnter")
    assertEqual(seen.kind, "body")
    assertEqual(seen.opts.place and seen.opts.place.prefer, "left", "left first")
    local RT = NS.RecipeTree
    local tree = c.m.CreateFrame("Frame")
    local isShown, placement, frame = RT.IsShown, RT.Placement, RT.Frame
    RT.IsShown, RT.Placement, RT.Frame = function() return true end, function() return "docked" end, function() return tree end
    local g = type(seen.opts.group) == "function" and seen.opts.group() or seen.opts.group
    assertTrue(type(g) == "table" and g.main == NS.Compat.ProfessionsFrame(), "the Professions window first")
    assertTrue(g.panels and g.panels[1] == tree, "the docked tree with it, so the fallback stands past it")
    RT.Placement = function() return "floating" end
    g = seen.opts.group()
    assertTrue(g == NS.Compat.ProfessionsFrame(), "a floating tree is not in the group")
    -- round 5d, the owner: the right-hand fallback overlapped the side tabs on the window's right edge
    local dockX = RT.DockX
    RT.DockX = function() return 40 + NS.Constants.RECIPE_TREE.GAP end
    g = seen.opts.group()
    local col = g.panels and g.panels[1]
    assertTrue(g.main == NS.Compat.ProfessionsFrame() and col ~= nil, "the side-tab column in the group")
    local width
    rawset(col, "SetWidth", function(_, w) width = w end)
    seen.opts.group()
    assertEqual(width, 40, "as wide as the tabs reach")
    assertTrue(col:IsShown(), "shown, so the placer counts it")
    local pt, rel, rp = col:GetPoint(1)
    assertTrue(pt == "TOPLEFT" and rel == NS.Compat.ProfessionsFrame() and rp == "TOPRIGHT", "on the window's right edge")
    RT.DockX = function() return NS.Constants.RECIPE_TREE.GAP end
    g = seen.opts.group()
    assertTrue(g == NS.Compat.ProfessionsFrame(), "no side tabs: the window alone")
    assertTrue(not col:IsShown(), "the column hidden")
    RT.DockX = dockX
    RT.IsShown, RT.Placement, RT.Frame = isShown, placement, frame
    Tip.ShowLines = real
    c.fake.restore()
end)

test("recipe list: RL.Fit cuts a line to a width with an ellipsis, keeping a suffix", function()
    -- red under: a long recipe name widening the tooltip (round 5b, the owner: "truncate the first row")
    local NS = T.newAddon()
    local RL = NS.RecipeList
    local function measure(s) return #s * 6 end
    assertEqual(RL.Fit("Short", " (0/3)", 200, measure), "Short (0/3)", "fits: untouched")
    local out = RL.Fit("A Very Long Recipe Name Indeed", " (0/3)", 120, measure)
    assertTrue(measure(out) <= 120, "fits the width: " .. out)
    assertTrue(out:find(NS.L["…"], 1, true) ~= nil, "an ellipsis")
    assertTrue(out:sub(-6) == " (0/3)", "the pip kept")
end)

test("recipe list: the row tooltip is one width, the profit under the skill bar, vendor always, auction when priced", function()
    -- red under: a tooltip as wide as its name (round 5b, the owner: "make the recipe row tooltip a
    -- constant width"), or no profit in it ("add the profit loss below the skill up bar")
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local RL, LIST = NS.RecipeList, NS.Constants.RECIPE_LIST
    local diff = difficulty(c, BANDS, 233)
    local restore = prices(c, 1, 500)
    local row = P.row(I.dagger)
    local tip = c.m.GameTooltip
    local minW
    rawset(tip, "SetMinimumWidth", function(_, w) minW = w end)
    rawset(tip, "GetName", function() return "GameTooltip" end)
    local reagents = #NS.RecipeFacts:Get(I.dagger).reagents
    local blank = c.m.CreateFrame("Frame"):CreateFontString(nil, "OVERLAY")
    rawset(blank, "GetTop", function() return nil end)   -- not laid out: the bar's fixed gap
    _G["GameTooltipTextLeft" .. (reagents + 3)] = blank   -- the client's named tooltip line
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = lines end
    hover(c, row, "OnEnter")
    assertEqual(minW, RL.TipWidth(), "the one width")
    assertTrue(RL.TipWidth() >= LIST.TIP_MIN_W, "at least TIP_MIN_W")
    local n = #seen
    assertEqual(seen[n - 1].left, L["Auction profit"], "auction profit when priced")
    assertEqual(seen[n].left, L["Vendor profit"], "vendor profit always, last")
    assertEqual(seen[reagents + 2], " ", "the bar's room right after the reagents")
    local _, rel = RL.TipBar():GetPoint(1)
    assertTrue(rel == blank, "the bar laid on its first blank line, so the profit sits under it")
    hover(c, row, "OnLeave")
    tip:__fire("OnHide")
    assertEqual(minW, 0, "the width given back when the tooltip hides")
    restore()
    restore = prices(c, 1, nil)
    hover(c, row, "OnEnter")
    assertEqual(seen[#seen].left, L["Vendor profit"])
    assertTrue(seen[#seen - 1].left ~= L["Auction profit"], "no auction data: no auction line")
    restore()
    restore = prices(c, nil, nil)
    hover(c, row, "OnEnter")
    assertEqual(seen[#seen].right, L["no price"], "no vendor price: says so")
    Tip.ShowLines = real
    _G["GameTooltipTextLeft" .. (reagents + 3)] = nil
    restore()
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the row tooltip spaces its header and its bar, the bar as wide as the tooltip's text", function()
    -- red under: the reagents tight under the title, the bar tight against the reagents or the profit,
    -- or a bar narrower than the tooltip (round 5c, the owner: "span the width of the tooltip (account
    -- for LHS and RHS gutter gap)", "a small gap below the header", "above and below the skill bar")
    local c, P = setup()
    local NS = c.NS
    local RL, LIST, CARD = NS.RecipeList, NS.Constants.RECIPE_LIST, NS.Constants.CARD
    local diff = difficulty(c, BANDS, 233)
    local row = P.row(I.dagger)
    local tip = c.m.GameTooltip
    rawset(tip, "GetName", function() return "GameTooltip" end)
    rawset(tip, "GetWidth", function() return 300 end)
    local reagents = #NS.RecipeFacts:Get(I.dagger).reagents
    local first = reagents + 3                       -- the title, the header's gap, the reagents
    local after = first + LIST.TIP_BAR_LINES         -- the first profit line
    local holder = c.m.CreateFrame("Frame")
    local top = holder:CreateFontString(nil, "OVERLAY")
    local below = holder:CreateFontString(nil, "OVERLAY")
    rawset(top, "GetTop", function() return 200 end)
    rawset(below, "GetTop", function() return 140 end)
    _G["GameTooltipTextLeft" .. first], _G["GameTooltipTextLeft" .. after] = top, below
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = lines end
    hover(c, row, "OnEnter")
    local bar, width = RL.TipBar(), nil
    rawset(bar, "SetWidth", function(_, w) width = w end)
    hover(c, row, "OnEnter")
    assertEqual(seen[1], " ", "a gap under the header")
    for i = first - 1, after - 2 do assertEqual(seen[i], " ", "the bar's room, line " .. i) end
    local s = LIST.TIP_BAR_SCALE
    assertTrue(math.abs(width - (300 - 2 * LIST.TIP_INSET) / s) < 1e-6, "the tooltip's width less its gutters: " .. tostring(width))
    local pt, rel, rp, x, y = bar:GetPoint(1)
    assertTrue(pt == "TOPLEFT" and rel == top and rp == "TOPLEFT" and x == 0, "on its first line")
    local gap = (60 - CARD.BAR_LINE_H * s) / 2
    assertTrue(gap > 0, "room to spare in the fixture")
    local want = -(CARD.OUTER + CARD.TRI_H + 1 + gap / s)
    assertTrue(math.abs(y - want) < 1e-6, "centered in its room, an even gap above and below: " .. tostring(y))
    Tip.ShowLines = real
    _G["GameTooltipTextLeft" .. first], _G["GameTooltipTextLeft" .. after] = nil, nil
    diff.restore()
    c.fake.restore()
end)

test("recipe list: the row tooltip skips a forbidden GameTooltip, widens and re-places only where it can", function()
    -- red under: a refactor of rowEnter (review 2026-12-07 C05) that shows on a forbidden tooltip,
    -- skips the Show and Tip.Replace after the one width, calls them on a tooltip with no
    -- SetMinimumWidth, or stops showing the lines there
    local c, P = setup()
    local NS = c.NS
    local RL = NS.RecipeList
    local row = P.row(I.dagger)
    local tip = c.m.GameTooltip
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local realShow, realReplace = Tip.ShowLines, Tip.Replace
    local shown, replaced, shows, minW = 0, {}, 0, nil
    Tip.ShowLines = function() shown = shown + 1 end
    Tip.Replace = function(t) replaced[#replaced + 1] = t end
    local realTipShow = tip.Show
    rawset(tip, "Show", function(self, ...) shows = shows + 1 return realTipShow(self, ...) end)
    rawset(tip, "IsForbidden", function() return true end)
    hover(c, row, "OnEnter")
    assertEqual(shown, 0, "a forbidden tooltip shows nothing")
    rawset(tip, "IsForbidden", function() return false end)
    rawset(tip, "SetMinimumWidth", function(_, w) minW = w end)
    hover(c, row, "OnEnter")
    assertEqual(shown, 1, "the lines shown")
    assertEqual(minW, RL.TipWidth(), "the one width")
    assertEqual(shows, 1, "laid out again at the one width")
    assertTrue(#replaced == 1 and replaced[1] == tip, "re-placed once, the tooltip itself")
    hover(c, row, "OnLeave")
    rawset(tip, "SetMinimumWidth", false)   -- a client without it (the kit's frame carries one)
    shows, replaced = 0, {}
    hover(c, row, "OnEnter")
    assertEqual(shown, 2, "no SetMinimumWidth: the lines still shown")
    assertEqual(shows, 0, "no SetMinimumWidth: no second layout")
    assertEqual(#replaced, 0, "no SetMinimumWidth: no re-place")
    hover(c, row, "OnLeave")
    Tip.ShowLines, Tip.Replace = realShow, realReplace
    rawset(tip, "Show", nil)
    rawset(tip, "IsForbidden", nil)
    rawset(tip, "SetMinimumWidth", nil)
    c.fake.restore()
end)

test("recipe list: the row tooltip prefixes each reagent's bank and alts counts and closes on the owned crafts", function()
    -- red under: no bank or alt counts in the tooltip (TradeCraft #1, #3, the owner's option 1), the
    -- held/needed taking the bank, or the closing line with nothing owned elsewhere
    local c, P = setup()
    local NS, L = c.NS, c.NS.L
    local H = NS.Holdings
    c.bags[I.bar], c.bags[I.herb] = 2, 0
    local restore = holdings(c, { [I.herb] = { Me = { bank = 2 }, Alt = { bags = 1 } } })
    local row = P.row(I.dagger)
    local Tip = c.m.LibStub("LibKa0s-Tooltip-1.0")
    local real, seen = Tip.ShowLines, nil
    Tip.ShowLines = function(_, _, lines) seen = lines end
    hover(c, row, "OnEnter")
    local herb
    for _, ln in ipairs(seen) do
        if type(ln) == "table" and ln.item == I.herb then herb = ln end
    end
    assertTrue(herb ~= nil, "the herb's line")
    assertTrue(herb.right:find(H.Mark("bank") .. " 2", 1, true) ~= nil, "the bank's 2: " .. herb.right)
    assertTrue(herb.right:find(H.Mark("alts") .. " 1", 1, true) ~= nil, "the alt's 1: " .. herb.right)
    assertTrue(herb.right:find(L["%d/%d"]:format(0, 1), 1, true) ~= nil, "held/needed from the bags: " .. herb.right)
    -- the prefix and its trailing separator in tc.elsewhere, then held/needed (pinned through C13)
    local note = H.Mark("bank") .. " 2" .. L[" · "] .. H.Mark("alts") .. " 1" .. L[" · "]
    assertEqual(herb.right, NS.SkinEscape("tc.elsewhere", note) .. L["%d/%d"]:format(0, 1), "the whole line")
    local last = seen[#seen]
    assertTrue(last.left:find(H.Mark("bank"), 1, true) ~= nil, "the closing line names where: " .. last.left)
    assertEqual(last.right, L["×%d"]:format(1), "the owned crafts")
    restore()
    hover(c, row, "OnEnter")
    assertEqual(seen[#seen].left, L["Vendor profit"], "no Loot History: no closing line")
    Tip.ShowLines = real
    c.fake.restore()
end)
